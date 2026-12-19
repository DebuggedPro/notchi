import AVFoundation
import CoreAudio
import Foundation
import NotchCore

/// Audible EQ for the in-app preview, plus an optional Core Audio process tap.
/// The tap is off unless Settings asks for the experimental route. A failure
/// tears the tap down so other apps are not left muted.
final class EqualizerEngine {
    private let engine = AVAudioEngine()
    private let unit = AVAudioUnitEQ(numberOfBands: 5)
    private let player = AVAudioPlayerNode()
    private var previewBuffer: AVAudioPCMBuffer?
    private var routeTapID: UInt32 = 0
    private var routeAggregateID: AudioObjectID = 0
    private var routeProc: AudioDeviceIOProcID?
    private let coefficients = UnsafeMutablePointer<Float>.allocate(capacity: 25)
    private let z1 = UnsafeMutablePointer<Float>.allocate(capacity: 10)
    private let z2 = UnsafeMutablePointer<Float>.allocate(capacity: 10)
    private let energy = UnsafeMutablePointer<Float>.allocate(capacity: 1)
    private(set) var status = "Preview engine"

    init() {
        coefficients.initialize(repeating: 0, count: 25)
        z1.initialize(repeating: 0, count: 10)
        z2.initialize(repeating: 0, count: 10)
        energy.initialize(repeating: 0, count: 1)
        for index in 0..<5 {
            let band = unit.bands[index]
            band.filterType = .parametric
            band.frequency = Float(EQCurve.bandFrequencies[index])
            band.bandwidth = 1
            band.bypass = false
            band.gain = 0
        }
        engine.attach(unit)
        engine.attach(player)
        engine.connect(player, to: unit, format: nil)
        engine.connect(unit, to: engine.mainMixerNode, format: nil)
        writeCoefficients(EQCurve.flat.biquads(sampleRate: 48_000))
    }

    deinit {
        stopRoute()
        coefficients.deallocate()
        z1.deallocate()
        z2.deallocate()
        energy.deallocate()
    }

    func apply(_ curve: EQCurve) {
        let clamped = curve.clamped()
        for index in 0..<5 {
            unit.bands[index].gain = Float(clamped.gains[index])
        }
        writeCoefficients(clamped.biquads(sampleRate: 48_000))
    }

    func playPreview() {
        do {
            if !engine.isRunning { try engine.start() }
            if previewBuffer == nil { previewBuffer = Self.makePreviewBuffer() }
            guard let previewBuffer else { return }
            player.stop()
            player.scheduleBuffer(previewBuffer, at: nil, options: .loops)
            player.play()
            status = "Playing the EQ preview"
        } catch {
            status = "Preview failed: \(error.localizedDescription)"
        }
    }

    func stopPreview() {
        player.stop()
        status = routeTapID == 0 ? "Preview engine" : "Experimental route"
    }

    func currentEnergy() -> [Double] {
        let level = Double(energy[0])
        return (0..<5).map { index in min(1, level * (0.65 + Double(index) * 0.08)) }
    }

    func setExperimentalRoute(enabled: Bool, pid: pid_t?) {
        stopRoute()
        guard enabled else {
            status = "Preview engine"
            return
        }
        guard let pid, pid > 0 else {
            status = "Route idle: source app is not running"
            return
        }
        guard NotchiProcessTapSupported() == 1 else {
            status = "This macOS SDK has no process-tap API"
            return
        }
        var tapID: UInt32 = 0
        var uidBuffer = [CChar](repeating: 0, count: 128)
        let error = uidBuffer.withUnsafeMutableBufferPointer { buffer -> Int32 in
            guard let base = buffer.baseAddress else { return -10 }
            return NotchiCreateProcessTap(pid, 1, &tapID, base, Int32(buffer.count))
        }
        guard error == 0 else {
            status = "Process tap was not created (\(error))"
            return
        }
        let tapUID = String(cString: uidBuffer)
        let outputUID = AudioSystem.defaultOutputUID()
        guard let aggregate = Self.makeAggregate(tapUID: tapUID, outputUID: outputUID) else {
            NotchiDestroyProcessTap(tapID)
            status = "Aggregate device was not created. Audio was not muted."
            return
        }
        routeTapID = tapID
        routeAggregateID = aggregate
        let opaque = Unmanaged.passUnretained(self).toOpaque()
        var proc: AudioDeviceIOProcID?
        let started = AudioDeviceCreateIOProcID(aggregate, { _, _, input, _, output, _, client in
            guard let client else { return noErr }
            let engine = Unmanaged<EqualizerEngine>.fromOpaque(client).takeUnretainedValue()
            engine.render(input: input, output: output)
            return noErr
        }, opaque, &proc)
        guard started == noErr, let proc else {
            stopRoute()
            status = "The audio callback did not start. The tap was removed."
            return
        }
        routeProc = proc
        if AudioDeviceStart(aggregate, proc) != noErr {
            stopRoute()
            status = "The audio device did not start. The tap was removed."
            return
        }
        status = "Experimental route is processing app audio"
    }

    func stopRoute() {
        if let proc = routeProc, routeAggregateID != 0 {
            AudioDeviceStop(routeAggregateID, proc)
            AudioDeviceDestroyIOProcID(routeAggregateID, proc)
        }
        routeProc = nil
        if routeAggregateID != 0 {
            AudioHardwareDestroyAggregateDevice(routeAggregateID)
            routeAggregateID = 0
        }
        if routeTapID != 0 {
            NotchiDestroyProcessTap(routeTapID)
            routeTapID = 0
        }
    }

    private func render(input: UnsafePointer<AudioBufferList>, output: UnsafeMutablePointer<AudioBufferList>?) {
        let inputs = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
        let outputs = output.map { UnsafeMutableAudioBufferListPointer($0) }
        guard let source = inputs.first, let sourceData = source.mData?.assumingMemoryBound(to: Float.self) else { return }
        let frames = Int(source.mDataByteSize) / MemoryLayout<Float>.size
        var sum: Float = 0
        if let outputs, let destination = outputs.first, let destinationData = destination.mData?.assumingMemoryBound(to: Float.self) {
            let count = min(frames, Int(destination.mDataByteSize) / MemoryLayout<Float>.size)
            for frame in 0..<count {
                var sample = sourceData[frame]
                for band in 0..<5 {
                    let b0 = coefficients[band * 5]
                    let b1 = coefficients[band * 5 + 1]
                    let b2 = coefficients[band * 5 + 2]
                    let a1 = coefficients[band * 5 + 3]
                    let a2 = coefficients[band * 5 + 4]
                    let outputSample = b0 * sample + z1[band]
                    z1[band] = b1 * sample - a1 * outputSample + z2[band]
                    z2[band] = b2 * sample - a2 * outputSample
                    sample = outputSample
                }
                if sample > 1 { sample = 1 }
                if sample < -1 { sample = -1 }
                destinationData[frame] = sample
                sum += abs(sample)
            }
            for buffer in outputs.dropFirst() {
                guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
                let count = min(frames, Int(buffer.mDataByteSize) / MemoryLayout<Float>.size)
                data.update(from: destinationData, count: count)
            }
        }
        if frames > 0 {
            energy[0] = energy[0] * 0.8 + (sum / Float(frames)) * 0.2
        }
    }

    private func writeCoefficients(_ stages: [Biquad]) {
        for (index, stage) in stages.prefix(5).enumerated() {
            coefficients[index * 5] = Float(stage.b0)
            coefficients[index * 5 + 1] = Float(stage.b1)
            coefficients[index * 5 + 2] = Float(stage.b2)
            coefficients[index * 5 + 3] = Float(stage.a1)
            coefficients[index * 5 + 4] = Float(stage.a2)
        }
    }

    private static func makePreviewBuffer() -> AVAudioPCMBuffer? {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2) else { return nil }
        let frames = AVAudioFrameCount(96_000)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else { return nil }
        buffer.frameLength = frames
        guard let left = buffer.floatChannelData?[0], let right = buffer.floatChannelData?[1] else { return nil }
        let tones: [(Double, Double)] = [(60, 0.16), (250, 0.16), (1_000, 0.16), (4_000, 0.1), (12_000, 0.06)]
        for frame in 0..<Int(frames) {
            let time = Double(frame) / 48_000
            var sample = 0.0
            for tone in tones {
                sample += tone.1 * sin(2 * Double.pi * tone.0 * time)
            }
            let window = min(1, Double(frame) / 1_200) * min(1, Double(Int(frames) - frame) / 1_200)
            let value = Float(sample * window)
            left[frame] = value
            right[frame] = value
        }
        return buffer
    }

    private static func makeAggregate(tapUID: String, outputUID: String) -> AudioObjectID? {
        guard !tapUID.isEmpty, !outputUID.isEmpty else { return nil }
        let description: [String: Any] = [
            "name": "Notchi Equalizer",
            "uid": "notchi-eq-\(UUID().uuidString)",
            "master": outputUID,
            "private": 1,
            "stacked": 0,
            "tapautostart": 1,
            "subdevices": [["uid": outputUID]],
            "taps": [["uid": tapUID, "drift": 1]]
        ]
        var aggregate: AudioObjectID = 0
        let status = AudioHardwareCreateAggregateDevice(description as CFDictionary, &aggregate)
        return status == noErr ? aggregate : nil
    }
}

import AppKit
import CoreAudio
import Foundation

enum AudioSystem {
    static func outputDevices() -> [AudioDeviceItem] {
        guard let ids = deviceIDs() else { return [] }
        return ids.compactMap { device in
            guard hasOutput(device) else { return nil }
            let name = copyString(device, kAudioDevicePropertyDeviceNameCFString) ?? "Output"
            let uid = copyString(device, kAudioDevicePropertyDeviceUID) ?? ""
            let kind = transport(device, name: name)
            return AudioDeviceItem(id: device, name: name, uid: uid, transport: kind.name, symbol: kind.symbol)
        }
    }

    static func defaultOutputID() -> AudioDeviceID {
        var address = systemAddress(kAudioHardwarePropertyDefaultOutputDevice)
        var identifier: AudioDeviceID = 0
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &identifier)
        return identifier
    }

    static func defaultOutputUID() -> String {
        copyString(defaultOutputID(), kAudioDevicePropertyDeviceUID) ?? ""
    }

    static func setDefaultOutput(_ identifier: AudioDeviceID) {
        var address = systemAddress(kAudioHardwarePropertyDefaultOutputDevice)
        var value = identifier
        AudioObjectSetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            UInt32(MemoryLayout<AudioDeviceID>.size),
            &value
        )
    }

    static func readVolume() -> Float? {
        let device = defaultOutputID()
        return scalar(device, selector: kAudioDevicePropertyVolumeScalar)
    }

    static func setVolume(_ volume: Float) {
        let device = defaultOutputID()
        var value = min(1, max(0, volume))
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &value) != noErr {
            address.mElement = 1
            AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &value)
        }
    }

    static func observeVolume(_ handler: @escaping () -> Void) -> AudioListener? {
        let device = defaultOutputID()
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let block: AudioObjectPropertyListenerBlock = { _, _ in handler() }
        let status = AudioObjectAddPropertyListenerBlock(device, &address, DispatchQueue.main, block)
        guard status == noErr else { return nil }
        return AudioListener(objectID: device, address: address, block: block)
    }

    static func observeDefaultDevice(_ handler: @escaping () -> Void) -> AudioListener? {
        var address = systemAddress(kAudioHardwarePropertyDefaultOutputDevice)
        let block: AudioObjectPropertyListenerBlock = { _, _ in handler() }
        let objectID = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectAddPropertyListenerBlock(objectID, &address, DispatchQueue.main, block) == noErr else { return nil }
        return AudioListener(objectID: objectID, address: address, block: block)
    }

    static func pid(matching names: [String]) -> pid_t? {
        let lowered = names.map { $0.lowercased() }
        return NSRunningApplications().first { app in
            let blob = [
                app.localizedName ?? "",
                app.bundleIdentifier ?? "",
                app.executableURL?.lastPathComponent ?? ""
            ].joined(separator: " ").lowercased()
            return lowered.contains { blob.contains($0) }
        }?.processIdentifier
    }

    private static func NSRunningApplications() -> [NSRunningApplication] {
        NSWorkspace.shared.runningApplications
    }

    private static func deviceIDs() -> [AudioDeviceID]? {
        var address = systemAddress(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        let objectID = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(objectID, &address, 0, nil, &size) == noErr, size > 0 else { return nil }
        let count = Int(size) / MemoryLayout<AudioDeviceID>.size
        var ids = [AudioDeviceID](repeating: 0, count: count)
        guard AudioObjectGetPropertyData(objectID, &address, 0, nil, &size, &ids) == noErr else { return nil }
        return ids
    }

    private static func hasOutput(_ device: AudioDeviceID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr, size > 0 else { return false }
        let pointer = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { pointer.deallocate() }
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, pointer) == noErr else { return false }
        let buffers = UnsafeMutableAudioBufferListPointer(pointer.assumingMemoryBound(to: AudioBufferList.self))
        return buffers.contains { $0.mNumberChannels > 0 }
    }

    private static func copyString(_ device: AudioDeviceID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: CFString = "" as CFString
        var size = UInt32(MemoryLayout<CFString?>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr else { return nil }
        let text = value as String
        return text.isEmpty ? nil : text
    }

    private static func transport(_ device: AudioDeviceID, name: String) -> (name: String, symbol: String) {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyTransportType,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        _ = AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value)
        if name.localizedCaseInsensitiveContains("HomePod") {
            return ("AirPlay", "homepod.fill")
        }
        if value == fourCC("airp") { return ("AirPlay", "airplayaudio") }
        if value == fourCC("blue") { return ("Bluetooth", "headphones") }
        if name.localizedCaseInsensitiveContains("AirPods") { return ("Bluetooth", "airpodspro") }
        return ("Built-in", "speaker.wave.2.fill")
    }

    private static func scalar(_ device: AudioDeviceID, selector: AudioObjectPropertySelector) -> Float? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        if AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr { return value }
        address.mElement = 1
        if AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr { return value }
        return nil
    }

    private static func systemAddress(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    private static func fourCC(_ text: String) -> UInt32 {
        text.utf8.prefix(4).reduce(0) { ($0 << 8) | UInt32($1) }
    }
}

final class AudioListener {
    private let objectID: AudioObjectID
    private var address: AudioObjectPropertyAddress
    private let block: AudioObjectPropertyListenerBlock

    init(objectID: AudioObjectID, address: AudioObjectPropertyAddress, block: @escaping AudioObjectPropertyListenerBlock) {
        self.objectID = objectID
        self.address = address
        self.block = block
    }

    func cancel() {
        AudioObjectRemovePropertyListenerBlock(objectID, &address, DispatchQueue.main, block)
    }

    deinit { cancel() }
}

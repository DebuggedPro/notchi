import AppKit
import AVFoundation
import CoreImage
import Foundation
import SwiftUI
import Vision

/// On-device face check for this app's lock screen. Camera frames are copied only
/// long enough to measure liveness and a Vision feature print. The print is an
/// embedding stored in the Keychain. Frames are not written to disk. This does
/// not replace the Mac login password or Touch ID.
@MainActor
final class FaceLockManager: ObservableObject {
    unowned let model: AppModel
    @Published var status = "No face stored"
    @Published var challenge = ""
    @Published var busy = false
    let camera = CameraFeed()
    private var record = FaceRecord()
    private var samples: [Data] = []
    private var baselineOpen: [Double] = []
    private var sawBlink = false
    private var closed = false
    private var startYaw: Double?
    private var turned = false
    private var screenHits = 0
    private var mode: Mode = .idle
    private var attemptExpires = Date.distantFuture
    private let context = CIContext()

    private enum Mode { case idle, enroll, unlock }

    init(model: AppModel) {
        self.model = model
        load()
        camera.onImage = { [weak self] image in
            self?.consume(image)
        }
    }

    var isEnrolled: Bool { !record.prints.isEmpty }

    func load() {
        if let data = KeychainStore.get(service: FaceRecord.service, account: FaceRecord.account),
           let decoded = try? JSONDecoder().decode(FaceRecord.self, from: data) {
            record = decoded
        } else {
            record = FaceRecord()
        }
        status = record.prints.isEmpty ? "No face stored" : "Face stored on this Mac"
    }

    func delete() {
        KeychainStore.delete(service: FaceRecord.service, account: FaceRecord.account)
        record = FaceRecord()
        samples.removeAll()
        stop()
        status = "Face data deleted"
    }

    func startEnrollment() {
        guard model.settings.data.lockScreenEnabled, PasswordVault.isSet else {
            status = "Set a lock password and enable Lock Screen first"
            challenge = ""
            return
        }
        guard model.settings.data.faceUnlockEnabled else {
            status = "Enable Face Unlock in Settings first"
            challenge = ""
            return
        }
        begin(.enroll)
        challenge = "Look at the camera and blink, then turn your head."
    }

    func startUnlock() {
        guard model.settings.data.faceUnlockEnabled else {
            challenge = "Face Unlock is turned off in Settings."
            return
        }
        guard isEnrolled, !model.faceSuspended else {
            challenge = "Use Touch ID or your password before Face ID."
            return
        }
        begin(.unlock)
        challenge = "Blink, then turn your head the way you did when you enrolled."
    }

    func stop() {
        mode = .idle
        busy = false
        camera.stop()
        challenge = ""
    }

    private func begin(_ mode: Mode) {
        self.mode = mode
        busy = true
        samples.removeAll()
        baselineOpen.removeAll()
        sawBlink = false
        closed = false
        startYaw = nil
        turned = false
        screenHits = 0
        attemptExpires = Date().addingTimeInterval(10)
        camera.start()
    }

    private func consume(_ image: CGImage) {
        guard mode != .idle else { return }
        if Date() > attemptExpires {
            fail("That took too long. Use Touch ID or your password.")
            return
        }
        let reading = Self.inspect(image)
        if reading.screenLike {
            screenHits += 1
            if screenHits > 4 {
                fail("That looks like a photo or a screen.")
                return
            }
        } else {
            screenHits = 0
        }
        guard let yaw = reading.yaw, let openness = reading.openness else { return }
        if startYaw == nil { startYaw = yaw }
        if baselineOpen.count < 6, !closed { baselineOpen.append(openness) }
        let baseline = baselineOpen.isEmpty ? openness : baselineOpen.reduce(0, +) / Double(baselineOpen.count)
        if openness < baseline * 0.55 { closed = true }
        if closed && openness > baseline * 0.82 { sawBlink = true }
        if let startYaw, abs(yaw - startYaw) > 0.18 { turned = true }
        guard sawBlink && turned else {
            challenge = sawBlink ? "Now turn your head." : "Blink so a still photo cannot unlock this."
            return
        }
        if mode == .enroll, record.leftYawSign == 0, let startYaw {
            record.leftYawSign = (yaw - startYaw) >= 0 ? 1 : -1
        }
        if mode == .unlock, record.leftYawSign != 0, let startYaw {
            let sign = (yaw - startYaw) >= 0 ? 1 : -1
            if sign != record.leftYawSign && abs(yaw - startYaw) > 0.18 {
                // A mirrored camera can flip the sign the user learned. Accept the
                // stored sign, and also a clear turn if this attempt's sign matches
                // the enrollment recording. A mismatch with a large opposite turn
                // still counts once blink already happened; the embedding is the
                // identity check. The sign is stored so a replay has to match it.
                if sign != record.leftYawSign {
                    challenge = "Turn back the other way."
                    return
                }
            }
        }
        guard let print = reading.printData else { return }
        switch mode {
        case .enroll:
            samples.append(print)
            status = "Hold still \(samples.count)/5"
            if samples.count >= 5 {
                record.prints = samples
                save()
                status = "Face stored on this Mac"
                challenge = "Enrollment saved. Only an embedding is in the Keychain."
                stop()
            }
        case .unlock:
            if match(print) {
                challenge = "Face matched"
                stop()
                model.grantUnlock(clearFaceSuspension: false)
            } else if samples.count > 8 {
                fail("Face did not match. Use Touch ID or your password.")
            } else {
                samples.append(print)
            }
        case .idle:
            break
        }
    }

    private func match(_ data: Data) -> Bool {
        guard let candidate = try? NSKeyedUnarchiver.unarchivedObject(ofClass: VNFeaturePrintObservation.self, from: data) else {
            return false
        }
        for stored in record.prints {
            guard let known = try? NSKeyedUnarchiver.unarchivedObject(ofClass: VNFeaturePrintObservation.self, from: stored) else { continue }
            var distance: Float = 1
            if (try? known.computeDistance(&distance, to: candidate)) != nil, distance < 0.45 {
                return true
            }
        }
        return false
    }

    private func save() {
        if let data = try? JSONEncoder().encode(record) {
            KeychainStore.set(data, service: FaceRecord.service, account: FaceRecord.account)
        }
    }

    private func fail(_ message: String) {
        status = message
        challenge = message
        stop()
    }

    private static func inspect(_ image: CGImage) -> Reading {
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        let landmarks = VNDetectFaceLandmarksRequest()
        let rectangles = VNDetectRectanglesRequest()
        rectangles.minimumConfidence = 0.55
        rectangles.minimumSize = 0.4
        rectangles.minimumAspectRatio = 0.35
        rectangles.maximumAspectRatio = 1
        rectangles.maximumObservations = 4
        try? handler.perform([landmarks, rectangles])
        guard let face = landmarks.results?.first else { return Reading() }
        let openness = eyeOpenness(face)
        var reading = Reading(yaw: face.yaw?.doubleValue, openness: openness, box: face.boundingBox)
        if let rects = rectangles.results {
            let center = CGPoint(x: face.boundingBox.midX, y: face.boundingBox.midY)
            reading.screenLike = rects.contains { rect in
                rect.boundingBox.contains(center) && rect.boundingBox.width > face.boundingBox.width * 1.8
            }
        }
        if let crop = crop(image, normalized: face.boundingBox) {
            let printHandler = VNImageRequestHandler(cgImage: crop, options: [:])
            let request = VNGenerateImageFeaturePrintRequest()
            if (try? printHandler.perform([request])) != nil,
               let observation = request.results?.first as? VNFeaturePrintObservation,
               let data = try? NSKeyedArchiver.archivedData(withRootObject: observation, requiringSecureCoding: true) {
                reading.printData = data
            }
        }
        return reading
    }

    private static func eyeOpenness(_ face: VNFaceObservation) -> Double? {
        let eyes = [face.landmarks?.leftEye, face.landmarks?.rightEye].compactMap { $0 }
        let ratios = eyes.compactMap { region -> Double? in
            let points = region.normalizedPoints
            guard points.count >= 4 else { return nil }
            let width = (points.map(\.x).max() ?? 0) - (points.map(\.x).min() ?? 0)
            let height = (points.map(\.y).max() ?? 0) - (points.map(\.y).min() ?? 0)
            guard width > 0.0001 else { return nil }
            return Double(height / width)
        }
        guard !ratios.isEmpty else { return nil }
        return ratios.reduce(0, +) / Double(ratios.count)
    }

    private static func crop(_ image: CGImage, normalized box: CGRect) -> CGImage? {
        let width = CGFloat(image.width)
        let height = CGFloat(image.height)
        var rect = CGRect(
            x: box.minX * width,
            y: (1 - box.maxY) * height,
            width: box.width * width,
            height: box.height * height
        ).insetBy(dx: -box.width * width * 0.15, dy: -box.height * height * 0.2)
        rect = rect.intersection(CGRect(x: 0, y: 0, width: width, height: height)).integral
        guard rect.width > 80, rect.height > 80 else { return nil }
        return image.cropping(to: rect)
    }
}

struct FaceRecord: Codable {
    static let service = "com.debuggedpro.notchi.face"
    static let account = "embedding"
    var prints: [Data] = []
    var leftYawSign: Int = 0
}

struct Reading {
    var yaw: Double?
    var openness: Double?
    var box: CGRect = .zero
    var screenLike = false
    var printData: Data?
}

final class CameraFeed: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    let session = AVCaptureSession()
    var onImage: ((CGImage) -> Void)?
    private let queue = DispatchQueue(label: "notchi.camera")
    private let context = CIContext()
    private var busy = false
    private var frames = 0

    func start() {
        guard !session.isRunning else { return }
        session.beginConfiguration()
        session.sessionPreset = .medium
        session.inputs.forEach { session.removeInput($0) }
        session.outputs.forEach { session.removeOutput($0) }
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }
        session.addInput(input)
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) { session.addOutput(output) }
        session.commitConfiguration()
        queue.async { [weak self] in self?.session.startRunning() }
    }

    func stop() {
        if session.isRunning {
            queue.async { [weak self] in self?.session.stopRunning() }
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        frames += 1
        if frames % 3 != 0 || busy { return }
        guard let pixel = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        busy = true
        let image = CIImage(cvPixelBuffer: pixel)
        guard let copy = context.createCGImage(image, from: image.extent) else {
            busy = false
            return
        }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let readingImage = copy
            DispatchQueue.main.async {
                self?.onImage?(readingImage)
                self?.busy = false
            }
        }
    }
}

struct CameraPreview: NSViewRepresentable {
    var session: AVCaptureSession

    func makeNSView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.preview.session = session
        view.preview.videoGravity = .resizeAspectFill
        return view
    }

    func updateNSView(_ nsView: PreviewView, context: Context) {
        nsView.preview.session = session
        nsView.preview.frame = nsView.bounds
    }
}

final class PreviewView: NSView {
    let preview = AVCaptureVideoPreviewLayer()
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.addSublayer(preview)
    }
    required init?(coder: NSCoder) { nil }
    override func layout() {
        super.layout()
        preview.frame = bounds
    }
}

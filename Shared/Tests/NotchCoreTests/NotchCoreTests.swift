import XCTest
@testable import NotchCore

final class NotchCoreTests: XCTestCase {
    func testFlatPeakingFilterIsBypass() {
        let stage = Biquad.peaking(sampleRate: 48_000, frequency: 1_000, q: 0.9, gainDB: 0)
        var z1 = 0.0
        var z2 = 0.0
        var peak = 0.0
        for step in 0..<2_000 {
            let input = sin(2 * Double.pi * 1_000 * Double(step) / 48_000)
            let output = stage.process(input, z1: &z1, z2: &z2)
            peak = max(peak, abs(output - input))
        }
        XCTAssertLessThan(peak, 0.02)
        XCTAssertEqual(EQCurve.flat.magnitudeDB(at: 1_000), 0, accuracy: 0.05)
        XCTAssertEqual(EQCurve.flat.magnitudeDB(at: 80), 0, accuracy: 0.05)
    }

    func testMidBoostRaisesCenterFrequency() {
        let curve = EQCurve(mid: 6)
        let center = curve.magnitudeDB(at: 1_000)
        let far = curve.magnitudeDB(at: 80)
        XCTAssertEqual(center, 6, accuracy: 0.8)
        XCTAssertLessThan(abs(far), 1.5)
        var processor = EQProcessor(curve: curve, sampleRate: 48_000)
        var inPeak = 0.0
        var outPeak = 0.0
        for step in 0..<4_000 {
            let input = sin(2 * Double.pi * 1_000 * Double(step) / 48_000)
            let output = processor.process(input)
            if step > 1_000 {
                inPeak = max(inPeak, abs(input))
                outPeak = max(outPeak, abs(output))
            }
        }
        XCTAssertGreaterThan(outPeak, inPeak * 1.5)
    }

    func testResponsePointCount() {
        XCTAssertEqual(EQCurve.flat.response().count, 48)
    }

    func testLRCLineAndWordTiming() {
        let raw = """
        [00:01.00]Intro
        [00:05.00]<00:05.00>Leave <00:05.40>the <00:05.70>door
        [00:09.50]Open
        """
        let lines = LRCParser.parse(raw, trackDuration: 12)
        XCTAssertEqual(lines.map(\.text), ["Intro", "Leave the door", "Open"])
        XCTAssertEqual(lines[0].start, 1, accuracy: 0.001)
        XCTAssertEqual(lines[0].end, 5, accuracy: 0.001)
        XCTAssertEqual(lines[1].words.map(\.text), ["Leave", "the", "door"])
        XCTAssertEqual(lines[1].words[1].start, 5.4, accuracy: 0.001)
        XCTAssertFalse(lines[1].words[0].interpolated)
        let displayed = LRCParser.linesForDisplay(lines, syllableTiming: true)
        XCTAssertEqual(displayed[0].words.map(\.text), ["Intro"])
        XCTAssertTrue(displayed[0].words[0].interpolated)
        let hidden = LRCParser.linesForDisplay(lines, syllableTiming: false)
        XCTAssertTrue(hidden[1].words.isEmpty)
        XCTAssertEqual(LRCParser.lineIndex(at: 5.5, in: lines), 1)
        XCTAssertNil(LRCParser.lineIndex(at: 0.2, in: lines))
    }

    func testMultipleTimestampsAndMetadataSkipped() {
        let raw = "[ar:Someone]\n[00:01.00][00:03.00]Again\n"
        let lines = LRCParser.parse(raw, trackDuration: 8)
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(lines[0].start, 1, accuracy: 0.001)
        XCTAssertEqual(lines[1].start, 3, accuracy: 0.001)
    }

    func testPlaybackClockPauses() {
        let start = Date(timeIntervalSince1970: 1_000)
        var clock = PlaybackClock(anchorTime: 10, anchorDate: start, playing: true, duration: 30)
        XCTAssertEqual(clock.position(at: start.addingTimeInterval(2)), 12, accuracy: 0.001)
        clock.playing = false
        clock.anchorTime = 12
        clock.anchorDate = start.addingTimeInterval(2)
        XCTAssertEqual(clock.position(at: start.addingTimeInterval(8)), 12, accuracy: 0.001)
    }

    func testPortalFramesRoundTripAndSplit() throws {
        let header = PortalHeader(kind: PortalKind.fileChunk, fields: ["id": "abc", "offset": "128"])
        let payload = Data([1, 2, 3, 9, 8])
        let encoded = try PortalCodec.encode(header: header, payload: payload)
        var buffer = Data()
        XCTAssertTrue(try PortalCodec.drain(&buffer).isEmpty)
        buffer.append(encoded.prefix(3))
        XCTAssertTrue(try PortalCodec.drain(&buffer).isEmpty)
        buffer.append(encoded.dropFirst(3))
        let second = try PortalCodec.encode(header: PortalHeader(kind: PortalKind.ping), payload: Data())
        buffer.append(second)
        let frames = try PortalCodec.drain(&buffer)
        XCTAssertEqual(frames.count, 2)
        XCTAssertEqual(frames[0].0.kind, PortalKind.fileChunk)
        XCTAssertEqual(frames[0].0.field("id"), "abc")
        XCTAssertEqual(frames[0].0.payloadLength, 5)
        XCTAssertEqual(frames[0].1, payload)
        XCTAssertEqual(frames[1].0.kind, PortalKind.ping)
        XCTAssertTrue(buffer.isEmpty)
    }

    func testPortalRejectsBadMagic() throws {
        var buffer = Data("XXXX".utf8) + Data([0, 0, 0, 1, 0x7b])
        XCTAssertThrowsError(try PortalCodec.drain(&buffer)) { error in
            XCTAssertEqual(error as? PortalCodec.Failure, .badMagic)
        }
    }

    func testPairingCodeRoundTrip() {
        let code = PairingCode.make(deviceID: "dev 1", name: "MacBook Pro", secret: "s3cret")
        let parsed = PairingCode.parse(code)
        XCTAssertEqual(parsed?.deviceID, "dev 1")
        XCTAssertEqual(parsed?.name, "MacBook Pro")
        XCTAssertEqual(parsed?.secret, "s3cret")
        XCTAssertNil(PairingCode.parse("https://example.com"))
        XCTAssertNil(PairingCode.parse("notchi://pair?id=only"))
    }

    func testSpringReachesTarget() {
        var spring = SpringSolver.Spring1D(value: 40, target: 380, stiffness: 220, damping: 26)
        for _ in 0..<240 {
            spring.step(dt: 1.0 / 120.0)
        }
        XCTAssertEqual(spring.value, 380, accuracy: 1)
        XCTAssertTrue(spring.settled)
    }

    func testSafeFileNameRejectsTraversal() {
        XCTAssertEqual(SafeFileName.sanitize("../secret.txt"), "secret.txt")
        XCTAssertEqual(SafeFileName.sanitize(".."), "Transfer")
        XCTAssertEqual(SafeFileName.sanitize("holiday photo.png"), "holiday photo.png")
    }
}

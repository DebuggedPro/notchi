import Foundation

/// Five-band peaking equalizer math. Coefficients follow the Audio EQ Cookbook
/// peaking filter so a 0 dB gain is a true bypass and a boost at the center
/// frequency raises that frequency by about the requested amount.
public struct Biquad: Equatable, Sendable {
    public var b0: Double
    public var b1: Double
    public var b2: Double
    public var a1: Double
    public var a2: Double

    public init(b0: Double, b1: Double, b2: Double, a1: Double, a2: Double) {
        self.b0 = b0
        self.b1 = b1
        self.b2 = b2
        self.a1 = a1
        self.a2 = a2
    }

    public static let unity = Biquad(b0: 1, b1: 0, b2: 0, a1: 0, a2: 0)

    public static func peaking(sampleRate: Double, frequency: Double, q: Double, gainDB: Double) -> Biquad {
        let fs = max(sampleRate, 8_000)
        let freq = min(max(frequency, 10), fs * 0.45)
        let A = pow(10.0, gainDB / 40.0)
        let w0 = 2.0 * Double.pi * freq / fs
        let alpha = sin(w0) / (2.0 * max(q, 0.05))
        let cosw = cos(w0)
        let b0 = 1 + alpha * A
        let b1 = -2 * cosw
        let b2 = 1 - alpha * A
        let a0 = 1 + alpha / A
        let a1 = -2 * cosw
        let a2 = 1 - alpha / A
        return Biquad(
            b0: b0 / a0,
            b1: b1 / a0,
            b2: b2 / a0,
            a1: a1 / a0,
            a2: a2 / a0
        )
    }

    public func process(_ input: Double, z1: inout Double, z2: inout Double) -> Double {
        let output = b0 * input + z1
        z1 = b1 * input - a1 * output + z2
        z2 = b2 * input - a2 * output
        return output
    }

    /// Magnitude of this stage at `frequency`, as a linear amplitude ratio.
    public func magnitude(frequency: Double, sampleRate: Double) -> Double {
        let w = 2.0 * Double.pi * min(max(frequency, 1), sampleRate * 0.49) / sampleRate
        let c1 = cos(w)
        let s1 = sin(w)
        let c2 = cos(2 * w)
        let s2 = sin(2 * w)
        let numRe = b0 + b1 * c1 + b2 * c2
        let numIm = -b1 * s1 - b2 * s2
        let denRe = 1 + a1 * c1 + a2 * c2
        let denIm = -a1 * s1 - a2 * s2
        let den = sqrt(denRe * denRe + denIm * denIm)
        if den < 1e-12 { return 0 }
        return sqrt(numRe * numRe + numIm * numIm) / den
    }
}

public struct EQCurve: Codable, Equatable, Sendable {
    public var sub: Double
    public var low: Double
    public var mid: Double
    public var presence: Double
    public var air: Double

    public init(sub: Double = 0, low: Double = 0, mid: Double = 0, presence: Double = 0, air: Double = 0) {
        self.sub = sub
        self.low = low
        self.mid = mid
        self.presence = presence
        self.air = air
    }

    public static let flat = EQCurve()
    public static let bandNames = ["Sub", "Low", "Mid", "Pres", "Air"]
    public static let bandFrequencies: [Double] = [60, 250, 1_000, 4_000, 12_000]
    public static let range: ClosedRange<Double> = -12...12

    public var gains: [Double] {
        [sub, low, mid, presence, air]
    }

    public func clamped() -> EQCurve {
        func clip(_ value: Double) -> Double { min(12, max(-12, value)) }
        return EQCurve(sub: clip(sub), low: clip(low), mid: clip(mid), presence: clip(presence), air: clip(air))
    }

    public func biquads(sampleRate: Double, q: Double = 0.9) -> [Biquad] {
        let curve = clamped()
        return zip(Self.bandFrequencies, curve.gains).map { frequency, gain in
            Biquad.peaking(sampleRate: sampleRate, frequency: frequency, q: q, gainDB: gain)
        }
    }

    public func magnitudeDB(at frequency: Double, sampleRate: Double = 48_000) -> Double {
        let linear = biquads(sampleRate: sampleRate).reduce(1.0) { partial, stage in
            partial * stage.magnitude(frequency: frequency, sampleRate: sampleRate)
        }
        if linear <= 1e-9 { return -80 }
        return 20.0 * log10(linear)
    }

    public func response(sampleRate: Double = 48_000, points: Int = 48) -> [(frequency: Double, db: Double)] {
        let count = max(points, 8)
        let start = log10(30.0)
        let end = log10(16_000.0)
        return (0..<count).map { index in
            let t = Double(index) / Double(count - 1)
            let frequency = pow(10, start + (end - start) * t)
            return (frequency, magnitudeDB(at: frequency, sampleRate: sampleRate))
        }
    }
}

public struct EQProcessor: Sendable {
    public var stages: [Biquad]
    public var z1: [Double]
    public var z2: [Double]

    public init(curve: EQCurve, sampleRate: Double) {
        stages = curve.biquads(sampleRate: sampleRate)
        z1 = Array(repeating: 0, count: stages.count)
        z2 = Array(repeating: 0, count: stages.count)
    }

    public mutating func process(_ input: Double) -> Double {
        var sample = input
        for index in stages.indices {
            sample = stages[index].process(sample, z1: &z1[index], z2: &z2[index])
        }
        return sample
    }
}

// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

import Testing
@testable import DDSketch

/// Deterministic LCG (no Foundation) producing samples from common
/// distributions. Each test uses a fixed seed.
struct LCG {
    var state: UInt64
    init(seed: UInt64) { self.state = seed }
    mutating func nextU64() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
    /// Uniform in [0, 1).
    mutating func nextUnit() -> Double {
        let v: UInt64 = nextU64() & ((1 << 53) - 1)
        return Double(v) / Double(1 << 53)
    }
    /// Standard normal via Box-Muller.
    mutating func nextNormal() -> Double {
        let u1: Double = max(nextUnit(), 1e-300)
        let u2: Double = nextUnit()
        let r: Double = sqrt(-2.0 * log(u1))
        let theta: Double = 2.0 * .pi * u2
        return r * cos(theta)
    }
}

func trueQuantileAtRank(_ samples: [Double], _ q: Double) -> Double {
    // The sketch returns the value at rank q*count (the q*count-th sample
    // in sorted order, 1-indexed). Match that for direct comparison.
    let sorted = samples.sorted()
    if sorted.isEmpty { return .nan }
    let n: Int = sorted.count
    if q <= 0 { return sorted.first! }
    if q >= 1 { return sorted.last! }
    let rank: Int = max(0, min(n - 1, Int(q * Double(n))))
    return sorted[rank]
}

@Suite("DDSketch property tests")
struct DDSketchPropertyTests {
    static let alpha = 0.01
    static let nSamples = 50_000
    static let quantiles: [Double] = [0.5, 0.75, 0.9, 0.95, 0.99]

    private func runDistribution(name: String, samples: [Double]) throws {
        var sketch = DDSketch()
        for v in samples { sketch.add(v) }
        for q in Self.quantiles {
            let estimated = try sketch.quantile(q)!
            let trueValue = trueQuantileAtRank(samples, q)
            if abs(trueValue) > 1e-6 {
                let relErr: Double = abs(estimated - trueValue) / abs(trueValue)
                #expect(relErr <= Self.alpha,
                        "\(name) q=\(q) true=\(trueValue) est=\(estimated) relErr=\(relErr)")
            }
        }
    }

    @Test("uniform distribution over [1, 1000): all quantiles within α")
    func uniform() throws {
        var lcg = LCG(seed: 0x9E37_79B9_7F4A_7C15)
        var samples: [Double] = []
        samples.reserveCapacity(Self.nSamples)
        for _ in 0..<Self.nSamples {
            samples.append(1.0 + lcg.nextUnit() * 999.0)
        }
        try runDistribution(name: "uniform", samples: samples)
    }

    @Test("exponential distribution (rate=1): all quantiles within α")
    func exponential() throws {
        var lcg = LCG(seed: 0xDEAD_BEEF_CAFE_BABE)
        var samples: [Double] = []
        samples.reserveCapacity(Self.nSamples)
        for _ in 0..<Self.nSamples {
            let u: Double = max(lcg.nextUnit(), 1e-12)
            samples.append(-log(u))
        }
        try runDistribution(name: "exponential", samples: samples)
    }

    @Test("lognormal distribution: all quantiles within α")
    func lognormal() throws {
        var lcg = LCG(seed: 0x1234_5678_90AB_CDEF)
        var samples: [Double] = []
        samples.reserveCapacity(Self.nSamples)
        for _ in 0..<Self.nSamples {
            samples.append(exp(lcg.nextNormal()))
        }
        try runDistribution(name: "lognormal", samples: samples)
    }

    @Test("pareto distribution (xm=1, α=2): all quantiles within α=0.01")
    func pareto() throws {
        var lcg = LCG(seed: 0xFEED_FACE_F00D_BABE)
        var samples: [Double] = []
        samples.reserveCapacity(Self.nSamples)
        for _ in 0..<Self.nSamples {
            let u: Double = max(lcg.nextUnit(), 1e-12)
            samples.append(1.0 / sqrt(u))
        }
        try runDistribution(name: "pareto", samples: samples)
    }

    @Test("collapsing-lowest store maintains accuracy at high quantiles")
    func collapsingHighQuantiles() throws {
        var lcg = LCG(seed: 0xCAFEF00D)
        var samples: [Double] = []
        samples.reserveCapacity(Self.nSamples)
        for _ in 0..<Self.nSamples {
            samples.append(1.0 + lcg.nextUnit() * 9999.0)
        }
        var sketch = try DDSketch(relativeAccuracy: 0.01, maxNumBins: 256)
        for v in samples { sketch.add(v) }
        for q in [0.9, 0.95, 0.99] {
            let estimated = try sketch.quantile(q)!
            let trueValue = trueQuantileAtRank(samples, q)
            let relErr: Double = abs(estimated - trueValue) / abs(trueValue)
            #expect(relErr <= 0.01, "q=\(q) true=\(trueValue) est=\(estimated) relErr=\(relErr)")
        }
    }
}

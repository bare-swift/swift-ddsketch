// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import DDSketch

/// Golden cross-implementation parity test.
///
/// Inputs and expected quantile values come from Datadog's Python `ddsketch`
/// package (v3.0.1) — see plan Task 14 for the generator. The test re-runs
/// the same input through our Swift implementation and asserts that
/// quantiles agree within α.
@Suite("DDSketch golden parity")
struct DDSketchGoldenTests {
    /// Same LCG used in `DDSketchPropertyTests` and the Python generator.
    static func lcgSamples(seed: UInt64, count: Int, scale: Double = 99.0, offset: Double = 1.0) -> [Double] {
        var state: UInt64 = seed
        var out: [Double] = []
        out.reserveCapacity(count)
        let mask: UInt64 = (1 << 53) - 1
        for _ in 0..<count {
            state ^= state << 13
            state ^= state >> 7
            state ^= state << 17
            let v: UInt64 = state & mask
            out.append(offset + Double(v) / Double(1 << 53) * scale)
        }
        return out
    }

    /// Python ddsketch 3.0.1 reference values for LCG-1000 samples,
    /// seed=0x9E3779B97F4A7C15, scale=99, offset=1, alpha=0.01.
    static let goldenQuantiles: [(Double, Double)] = [
        (0.5,  50.91110157430113),
        (0.75, 75.95145145269865),
        (0.9,  89.13032933636099),
        (0.95, 94.64203039020144),
        (0.99, 98.5045762687935),
    ]

    static let goldenCount: Double = 1000.0
    static let goldenSum: Double = 50880.01755110136
    static let goldenMin: Double = 1.0157444498686927
    static let goldenMax: Double = 99.98823856880553

    @Test("Swift DDSketch agrees with Python ddsketch reference (count, min, max, sum)")
    func summaryStatsParity() {
        let samples = Self.lcgSamples(seed: 0x9E37_79B9_7F4A_7C15, count: 1000)
        var sketch = DDSketch()
        for v in samples { sketch.add(v) }
        #expect(abs(sketch.count - Self.goldenCount) < 1e-6, "count")
        #expect(abs(sketch.sum - Self.goldenSum) / Self.goldenSum < 1e-12, "sum")
        #expect(abs(sketch.min - Self.goldenMin) / Self.goldenMin < 1e-12, "min")
        #expect(abs(sketch.max - Self.goldenMax) / Self.goldenMax < 1e-12, "max")
    }

    @Test("Swift DDSketch quantiles agree with Python ddsketch reference within α")
    func quantileParity() throws {
        let samples = Self.lcgSamples(seed: 0x9E37_79B9_7F4A_7C15, count: 1000)
        var sketch = DDSketch()
        for v in samples { sketch.add(v) }
        for (q, expected) in Self.goldenQuantiles {
            let got = try sketch.quantile(q)!
            let relErr = abs(got - expected) / abs(expected)
            #expect(relErr <= 0.01, "q=\(q) expected=\(expected) got=\(got) relErr=\(relErr)")
        }
    }
}

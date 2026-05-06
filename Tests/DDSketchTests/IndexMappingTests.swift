// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Foundation
import Testing
@testable import DDSketch

@Suite("LogarithmicMapping")
struct IndexMappingTests {
    @Test("alpha 0.01: gamma ~= 1.020202")
    func gammaForOnePercent() {
        let m = LogarithmicMapping(relativeAccuracy: 0.01)
        #expect(abs(m.gamma - 1.020202020202020) < 1e-12)
    }

    @Test("index(1.0) == 0 for any alpha")
    func indexAtOne() {
        let m = LogarithmicMapping(relativeAccuracy: 0.01)
        #expect(m.index(1.0) == 0)
    }

    @Test("index is monotone non-decreasing")
    func indexMonotone() {
        let m = LogarithmicMapping(relativeAccuracy: 0.01)
        var last: Int = .min
        for v in stride(from: 0.001, through: 1000.0, by: 0.5) {
            let i = m.index(v)
            #expect(i >= last, "v=\(v) i=\(i) last=\(last)")
            last = i
        }
    }

    @Test("value(index(v)) round-trips within relative accuracy α for α=0.01")
    func roundTripBoundOnePercent() {
        let alpha = 0.01
        let m = LogarithmicMapping(relativeAccuracy: alpha)
        let testValues: [Double] = [
            0.001, 0.01, 0.1, 0.5, 1.0, 1.5, 2.0, 10.0,
            100.0, 1234.5, 10_000.0, 1_000_000.0,
        ]
        for v in testValues {
            let i = m.index(v)
            let recovered = m.value(i)
            let relErr = abs(recovered - v) / v
            #expect(relErr <= alpha, "v=\(v) recovered=\(recovered) relErr=\(relErr)")
        }
    }

    @Test("value(index(v)) round-trips within α=0.001 for tighter mapping")
    func roundTripBoundTight() {
        let alpha = 0.001
        let m = LogarithmicMapping(relativeAccuracy: alpha)
        let testValues: [Double] = [0.5, 1.0, 1.234, 10.0, 12345.6, 1_000_000.0]
        for v in testValues {
            let i = m.index(v)
            let recovered = m.value(i)
            let relErr = abs(recovered - v) / v
            #expect(relErr <= alpha, "v=\(v) recovered=\(recovered) relErr=\(relErr)")
        }
    }

    @Test("bin lower/upper bounds bracket the indexed value")
    func bucketBracket() {
        let m = LogarithmicMapping(relativeAccuracy: 0.01)
        let v = 1234.5
        let i = m.index(v)
        let lo = m.lowerBound(i)
        let hi = m.upperBound(i)
        #expect(lo <= v && v < hi, "v=\(v) lo=\(lo) hi=\(hi)")
    }
}

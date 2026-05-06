// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import DDSketch

@Suite("DDSketch.quantile")
struct DDSketchQuantileTests {
    @Test("empty sketch returns nil for any q")
    func empty() throws {
        let s = DDSketch()
        #expect(try s.quantile(0.5) == nil)
        #expect(try s.quantile(0.0) == nil)
        #expect(try s.quantile(1.0) == nil)
    }

    @Test("invalid q throws")
    func invalidQ() {
        var s = DDSketch()
        s.add(1.0)
        #expect(throws: DDSketchError.invalidQuantile) { try s.quantile(-0.1) }
        #expect(throws: DDSketchError.invalidQuantile) { try s.quantile(1.5) }
    }

    @Test("single value: any quantile returns that value within α")
    func singleValue() throws {
        var s = DDSketch()
        s.add(42.0)
        for q in [0.0, 0.25, 0.5, 0.75, 1.0] {
            let r = try s.quantile(q)!
            let relErr = abs(r - 42.0) / 42.0
            #expect(relErr <= 0.01, "q=\(q) result=\(r)")
        }
    }

    @Test("uniform 1...100: quantiles within α=0.01 of the value at rank q*N")
    func uniformInts() throws {
        var s = DDSketch()
        for v in 1...100 {
            s.add(Double(v))
        }
        // The sketch returns the bucket midpoint of the *value at rank q*count*,
        // not of the linearly-interpolated quantile. For uniform 1..100, the
        // value at rank q*100 is simply q*100 (the q*100-th sample).
        let cases: [(Double, Double)] = [
            (0.5, 50.0), (0.9, 90.0), (0.95, 95.0), (0.99, 99.0),
        ]
        for (q, trueValue) in cases {
            let r = try s.quantile(q)!
            let relErr = abs(r - trueValue) / trueValue
            #expect(relErr <= 0.01, "q=\(q) true=\(trueValue) got=\(r) relErr=\(relErr)")
        }
    }

    @Test("median of values straddling zero is approximately zero")
    func medianAroundZero() throws {
        var s = DDSketch()
        for v in stride(from: -100, through: 100, by: 1) {
            s.add(Double(v))
        }
        let median = try s.quantile(0.5)!
        #expect(abs(median) < 1.0, "median=\(median)")
    }

    @Test("q=0 returns approximately the minimum; q=1 approximately the maximum")
    func extremesQuantile() throws {
        var s = DDSketch()
        for v in stride(from: 1, through: 1000, by: 1) {
            s.add(Double(v))
        }
        let qLow = try s.quantile(0.0)!
        let qHigh = try s.quantile(1.0)!
        #expect(abs(qLow - 1.0) / 1.0 <= 0.01, "qLow=\(qLow)")
        #expect(abs(qHigh - 1000.0) / 1000.0 <= 0.01, "qHigh=\(qHigh)")
    }
}

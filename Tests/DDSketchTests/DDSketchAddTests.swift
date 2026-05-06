// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import DDSketch

@Suite("DDSketch.add")
struct DDSketchAddTests {
    @Test("default init: relativeAccuracy 0.01, isEmpty, count 0, sum 0")
    func defaultInit() {
        let s = DDSketch()
        #expect(s.relativeAccuracy == 0.01)
        #expect(s.isEmpty)
        #expect(s.count == 0)
        #expect(s.sum == 0)
        #expect(s.min.isNaN)
        #expect(s.max.isNaN)
        #expect(s.average.isNaN)
    }

    @Test("custom relativeAccuracy: 0.001 succeeds")
    func customAccuracy() throws {
        let s = try DDSketch(relativeAccuracy: 0.001)
        #expect(abs(s.relativeAccuracy - 0.001) < 1e-12)
    }

    @Test("invalid relativeAccuracy throws")
    func invalidAccuracy() {
        #expect(throws: DDSketchError.invalidRelativeAccuracy) { try DDSketch(relativeAccuracy: 0.0) }
        #expect(throws: DDSketchError.invalidRelativeAccuracy) { try DDSketch(relativeAccuracy: -0.1) }
        #expect(throws: DDSketchError.invalidRelativeAccuracy) { try DDSketch(relativeAccuracy: 1.0) }
        #expect(throws: DDSketchError.invalidRelativeAccuracy) { try DDSketch(relativeAccuracy: 2.0) }
    }

    @Test("bounded init: invalid maxNumBins throws")
    func invalidMaxNumBins() {
        #expect(throws: DDSketchError.invalidMaxNumBins) {
            try DDSketch(relativeAccuracy: 0.01, maxNumBins: 0)
        }
        #expect(throws: DDSketchError.invalidMaxNumBins) {
            try DDSketch(relativeAccuracy: 0.01, maxNumBins: -5)
        }
    }

    @Test("add positive sample updates count, min, max, sum")
    func addPositive() {
        var s = DDSketch()
        s.add(1.0)
        s.add(2.0)
        s.add(3.0)
        #expect(s.count == 3)
        #expect(s.sum == 6.0)
        #expect(s.min == 1.0)
        #expect(s.max == 3.0)
        #expect(abs(s.average - 2.0) < 1e-12)
    }

    @Test("add negative sample updates min/max/sum across zero")
    func addNegative() {
        var s = DDSketch()
        s.add(-5.0)
        s.add(2.0)
        s.add(-1.0)
        #expect(s.count == 3)
        #expect(s.sum == -4.0)
        #expect(s.min == -5.0)
        #expect(s.max == 2.0)
    }

    @Test("add zero increments count and updates min/max if applicable")
    func addZero() {
        var s = DDSketch()
        s.add(0.0)
        s.add(0.0)
        #expect(s.count == 2)
        #expect(s.sum == 0)
        #expect(s.min == 0)
        #expect(s.max == 0)
    }

    @Test("add with weight scales count and sum")
    func addWeighted() {
        var s = DDSketch()
        s.add(2.0, weight: 5.0)
        s.add(4.0, weight: 1.5)
        #expect(abs(s.count - 6.5) < 1e-12)
        #expect(abs(s.sum - (2.0 * 5.0 + 4.0 * 1.5)) < 1e-12)
    }

    @Test("very-small positive value below minIndexableValue is treated as zero")
    func verySmall() {
        var s = DDSketch()
        s.add(1e-12)
        #expect(s.count == 1)
        #expect(s.min == 1e-12)
    }
}

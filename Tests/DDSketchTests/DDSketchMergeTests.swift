// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import DDSketch

@Suite("DDSketch.merge")
struct DDSketchMergeTests {
    @Test("merging an empty sketch is a no-op")
    func mergeEmpty() throws {
        var a = DDSketch()
        a.add(1.0); a.add(2.0); a.add(3.0)
        let b = DDSketch()
        try a.merge(b)
        #expect(a.count == 3)
        #expect(a.sum == 6.0)
    }

    @Test("merging into empty adopts the other sketch's contents")
    func emptyMergeNonEmpty() throws {
        var a = DDSketch()
        var b = DDSketch()
        b.add(1.0); b.add(2.0); b.add(3.0)
        try a.merge(b)
        #expect(a.count == 3)
        #expect(a.sum == 6.0)
        #expect(a.min == 1.0)
        #expect(a.max == 3.0)
    }

    @Test("merge sums counts/sums and unions min/max")
    func basicMerge() throws {
        var a = DDSketch()
        a.add(1.0); a.add(2.0)
        var b = DDSketch()
        b.add(10.0); b.add(20.0)
        try a.merge(b)
        #expect(a.count == 4)
        #expect(a.sum == 33.0)
        #expect(a.min == 1.0)
        #expect(a.max == 20.0)
    }

    @Test("merge is symmetric (a.merge(b) == b.merge(a) by bucket counts)")
    func symmetric() throws {
        var a1 = DDSketch(); a1.add(1.0); a1.add(5.0)
        var b1 = DDSketch(); b1.add(2.0); b1.add(8.0)
        try a1.merge(b1)

        var a2 = DDSketch(); a2.add(2.0); a2.add(8.0)
        var b2 = DDSketch(); b2.add(1.0); b2.add(5.0)
        try a2.merge(b2)

        #expect(a1.count == a2.count)
        #expect(a1.sum == a2.sum)
        #expect(a1.bucketCounts() == a2.bucketCounts())
    }

    @Test("merge with mismatched relativeAccuracy throws")
    func mismatchedAccuracy() throws {
        var a = DDSketch()
        var b = try DDSketch(relativeAccuracy: 0.005)
        a.add(1.0); b.add(2.0)
        #expect(throws: DDSketchError.mergeIncompatible) {
            try a.merge(b)
        }
    }

    @Test("merge with mismatched store kind (unbounded vs collapsing) throws")
    func mismatchedStoreKind() throws {
        var a = DDSketch()
        var b = try DDSketch(relativeAccuracy: 0.01, maxNumBins: 100)
        a.add(1.0); b.add(2.0)
        #expect(throws: DDSketchError.mergeIncompatible) {
            try a.merge(b)
        }
    }

    @Test("bucketCounts ordering: negatives descending, zero, positives ascending")
    func bucketOrder() {
        var s = DDSketch()
        s.add(-10.0); s.add(0.0); s.add(5.0); s.add(-1.0); s.add(2.0)
        let buckets = s.bucketCounts()
        var lastMid: Double = -.infinity
        for b in buckets {
            let mid: Double = (b.lowerBound + b.upperBound) / 2.0
            #expect(mid >= lastMid, "midpoint \(mid) < previous \(lastMid)")
            lastMid = mid
        }
    }
}

// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import DDSketch

@Suite("CollapsingLowestDenseStore")
struct CollapsingStoreTests {
    @Test("under-cap behavior matches Unbounded")
    func underCap() {
        var s = CollapsingLowestDenseStore(maxNumBins: 100)
        s.add(index: 1, count: 1.0)
        s.add(index: 5, count: 2.0)
        s.add(index: 10, count: 3.0)
        #expect(s.totalCount == 6.0)
        #expect(s.minIndex == 1)
        #expect(s.maxIndex == 10)
    }

    @Test("overflowing past cap collapses lowest bin into next-lowest")
    func collapseOnOverflow() {
        var s = CollapsingLowestDenseStore(maxNumBins: 4)
        s.add(index: 1, count: 1.0)
        s.add(index: 2, count: 2.0)
        s.add(index: 3, count: 3.0)
        s.add(index: 4, count: 4.0)
        #expect(s.minIndex == 1)
        #expect(s.maxIndex == 4)
        #expect(s.totalCount == 10.0)

        s.add(index: 5, count: 5.0)
        #expect(s.totalCount == 15.0)
        #expect(s.minIndex == 2)
        #expect(s.maxIndex == 5)
        var collected: [(Int, Double)] = []
        s.iterateBuckets(ascending: true) { idx, count in
            collected.append((idx, count))
        }
        #expect(collected.count == 4)
        #expect(collected[0].0 == 2 && collected[0].1 == 3.0)
        #expect(collected[1].0 == 3 && collected[1].1 == 3.0)
        #expect(collected[2].0 == 4 && collected[2].1 == 4.0)
        #expect(collected[3].0 == 5 && collected[3].1 == 5.0)
    }

    @Test("repeated overflow keeps span ≤ maxNumBins; total count preserved")
    func repeatedCollapse() {
        var s = CollapsingLowestDenseStore(maxNumBins: 3)
        for i in 1...6 {
            s.add(index: i, count: Double(i))
        }
        #expect(s.totalCount == 21.0)
        let span: Int = s.maxIndex - s.minIndex + 1
        #expect(span <= 3)
        #expect(s.maxIndex == 6)
    }

    @Test("merge respects cap: merging with another collapsing store of same cap")
    func mergeCollapsing() {
        var a = CollapsingLowestDenseStore(maxNumBins: 3)
        a.add(index: 5, count: 1.0)
        a.add(index: 6, count: 2.0)
        a.add(index: 7, count: 3.0)
        var b = CollapsingLowestDenseStore(maxNumBins: 3)
        b.add(index: 8, count: 4.0)
        b.add(index: 9, count: 5.0)
        a.merge(b)
        #expect(a.totalCount == 15.0)
        #expect(a.maxIndex == 9)
        let span: Int = a.maxIndex - a.minIndex + 1
        #expect(span <= 3)
    }

    @Test("kind reflects maxNumBins parameter")
    func kind() {
        let s = CollapsingLowestDenseStore(maxNumBins: 1024)
        #expect(s.kind == .collapsingLowest(maxNumBins: 1024))
    }
}

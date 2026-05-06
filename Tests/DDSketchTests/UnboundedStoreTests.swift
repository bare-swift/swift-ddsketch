// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import DDSketch

@Suite("UnboundedDenseStore")
struct UnboundedStoreTests {
    @Test("empty store has totalCount 0 and is empty")
    func empty() {
        let s = UnboundedDenseStore()
        #expect(s.totalCount == 0)
        #expect(s.isEmpty)
    }

    @Test("single add records minIndex == maxIndex and totalCount == count")
    func singleAdd() {
        var s = UnboundedDenseStore()
        s.add(index: 5, count: 3.0)
        #expect(s.totalCount == 3.0)
        #expect(s.minIndex == 5)
        #expect(s.maxIndex == 5)
    }

    @Test("adds at sparse indices grow array bidirectionally")
    func sparseAdds() {
        var s = UnboundedDenseStore()
        s.add(index: 5, count: 1.0)
        s.add(index: -3, count: 2.0)
        s.add(index: 10, count: 4.0)
        #expect(s.totalCount == 7.0)
        #expect(s.minIndex == -3)
        #expect(s.maxIndex == 10)
    }

    @Test("repeated add at same index accumulates")
    func repeatedAdd() {
        var s = UnboundedDenseStore()
        s.add(index: 5, count: 1.0)
        s.add(index: 5, count: 2.5)
        s.add(index: 5, count: 0.5)
        #expect(s.totalCount == 4.0)
        #expect(s.minIndex == 5)
        #expect(s.maxIndex == 5)
    }

    @Test("merge sums bucket counts and unions index range")
    func merge() {
        var a = UnboundedDenseStore()
        a.add(index: 1, count: 2.0)
        a.add(index: 3, count: 1.0)
        var b = UnboundedDenseStore()
        b.add(index: 3, count: 4.0)
        b.add(index: 5, count: 1.0)
        a.merge(b)
        #expect(a.totalCount == 8.0)
        #expect(a.minIndex == 1)
        #expect(a.maxIndex == 5)
        var collected: [(Int, Double)] = []
        a.iterateBuckets(ascending: true) { idx, count in
            collected.append((idx, count))
        }
        #expect(collected.count == 3)
        #expect(collected[0].0 == 1 && collected[0].1 == 2.0)
        #expect(collected[1].0 == 3 && collected[1].1 == 5.0)
        #expect(collected[2].0 == 5 && collected[2].1 == 1.0)
    }

    @Test("iterateBuckets ascending vs descending yields reversed orders")
    func iterationOrder() {
        var s = UnboundedDenseStore()
        s.add(index: 1, count: 1.0)
        s.add(index: 2, count: 2.0)
        s.add(index: 3, count: 3.0)
        var asc: [Int] = []
        s.iterateBuckets(ascending: true) { idx, _ in asc.append(idx) }
        var desc: [Int] = []
        s.iterateBuckets(ascending: false) { idx, _ in desc.append(idx) }
        #expect(asc == [1, 2, 3])
        #expect(desc == [3, 2, 1])
    }
}

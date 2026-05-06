// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// Internal tag for store kind. Used at merge time to reject mismatched stores.
enum StoreKind: Equatable, Sendable {
    case unbounded
    case collapsingLowest(maxNumBins: Int)
}

/// Internal protocol for bucket-count storage.
protocol Store: Sendable {
    var totalCount: Double { get }
    var minIndex: Int { get }
    var maxIndex: Int { get }
    var isEmpty: Bool { get }
    var kind: StoreKind { get }

    mutating func add(index: Int, count: Double)
    mutating func merge(_ other: Self)
    func iterateBuckets(ascending: Bool, _ body: (Int, Double) -> Void)
}

/// Bucket counts in a contiguous `[Double]` plus an `offset` indicating which
/// bucket index lives at array slot 0. Grows in either direction on demand.
struct UnboundedDenseStore: Store {
    @usableFromInline var counts: [Double] = []
    @usableFromInline var offset: Int = 0
    @usableFromInline var _totalCount: Double = 0

    var totalCount: Double { _totalCount }
    var isEmpty: Bool { _totalCount == 0 }
    var kind: StoreKind { .unbounded }

    var minIndex: Int {
        if isEmpty { return Int.max }
        for i in 0..<counts.count where counts[i] > 0 {
            return offset + i
        }
        return Int.max
    }

    var maxIndex: Int {
        if isEmpty { return Int.min }
        var i = counts.count - 1
        while i >= 0 {
            if counts[i] > 0 { return offset + i }
            i -= 1
        }
        return Int.min
    }

    mutating func add(index: Int, count: Double) {
        if count == 0 { return }
        if counts.isEmpty {
            counts = [count]
            offset = index
            _totalCount = count
            return
        }
        if index < offset {
            let prependCount: Int = offset - index
            counts = Array(repeating: 0.0, count: prependCount) + counts
            offset = index
        } else if index >= offset + counts.count {
            let appendCount: Int = index - (offset + counts.count) + 1
            counts.append(contentsOf: Array(repeating: 0.0, count: appendCount))
        }
        let slot: Int = index - offset
        counts[slot] += count
        _totalCount += count
    }

    mutating func merge(_ other: UnboundedDenseStore) {
        guard !other.isEmpty else { return }
        for i in 0..<other.counts.count where other.counts[i] > 0 {
            self.add(index: other.offset + i, count: other.counts[i])
        }
    }

    func iterateBuckets(ascending: Bool, _ body: (Int, Double) -> Void) {
        if ascending {
            for i in 0..<counts.count where counts[i] > 0 {
                body(offset + i, counts[i])
            }
        } else {
            var i = counts.count - 1
            while i >= 0 {
                if counts[i] > 0 { body(offset + i, counts[i]) }
                i -= 1
            }
        }
    }
}

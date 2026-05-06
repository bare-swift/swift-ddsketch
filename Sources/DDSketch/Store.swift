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

/// Bucket counts capped at `maxNumBins`. When an insertion would push the
/// active bucket span past the cap, the lowest bucket's count is folded into
/// the next-lowest, and the array shifts. Preserves high-quantile accuracy
/// at the cost of low-tail resolution.
struct CollapsingLowestDenseStore: Store {
    @usableFromInline var counts: [Double] = []
    @usableFromInline var offset: Int = 0
    @usableFromInline var _totalCount: Double = 0
    @usableFromInline let maxNumBins: Int

    init(maxNumBins: Int) {
        precondition(maxNumBins > 0, "maxNumBins must be > 0")
        self.maxNumBins = maxNumBins
    }

    var totalCount: Double { _totalCount }
    var isEmpty: Bool { _totalCount == 0 }
    var kind: StoreKind { .collapsingLowest(maxNumBins: maxNumBins) }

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
            // New low end. Either prepend zeros (if span permits) or merge into existing low bucket.
            let neededSlots: Int = (offset + counts.count) - index
            if neededSlots <= maxNumBins {
                let prependCount: Int = offset - index
                counts = Array(repeating: 0.0, count: prependCount) + counts
                offset = index
                let slot: Int = index - offset
                counts[slot] += count
                _totalCount += count
                return
            } else {
                // Cannot expand low; the new low bucket is collapsed into the
                // current lowest array slot.
                counts[0] += count
                _totalCount += count
                return
            }
        }
        if index >= offset + counts.count {
            // New high end. May force collapsing on the low side.
            let neededTopSlot: Int = index - offset
            if neededTopSlot < maxNumBins {
                let appendCount: Int = neededTopSlot - counts.count + 1
                counts.append(contentsOf: Array(repeating: 0.0, count: appendCount))
                let slot: Int = index - offset
                counts[slot] += count
                _totalCount += count
                return
            } else {
                // Need to shift the window: collapse the lowest k buckets so that
                // the new top fits.
                let shift: Int = neededTopSlot - maxNumBins + 1
                collapseLowest(by: shift)
                if index >= offset + counts.count {
                    let appendCount: Int = (index - offset) - counts.count + 1
                    counts.append(contentsOf: Array(repeating: 0.0, count: appendCount))
                }
                let slot: Int = index - offset
                counts[slot] += count
                _totalCount += count
                return
            }
        }
        // Index within current span.
        let slot: Int = index - offset
        counts[slot] += count
        _totalCount += count
    }

    /// Collapse the lowest `shift` buckets: their counts roll into the next
    /// available bucket; `offset` advances by `shift`; array shrinks at the front.
    @usableFromInline
    mutating func collapseLowest(by shift: Int) {
        guard shift > 0 else { return }
        let s: Int = min(shift, counts.count)
        var collapsed: Double = 0
        for i in 0..<s {
            collapsed += counts[i]
        }
        if s < counts.count {
            counts.removeFirst(s)
            counts[0] += collapsed
        } else {
            counts = [collapsed]
        }
        offset += s
    }

    mutating func merge(_ other: CollapsingLowestDenseStore) {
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

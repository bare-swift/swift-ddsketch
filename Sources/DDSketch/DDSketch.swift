// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

/// Sendable, Foundation-free DDSketch — a streaming quantile sketch with
/// relative-error guarantees.
///
/// For any input distribution, ``quantile(_:)`` returns a value within
/// `(1 ± α)` of the true `q`-th quantile of the inserted samples.
public struct DDSketch: Sendable {
    enum Storage: Sendable {
        case unbounded(positive: UnboundedDenseStore, negative: UnboundedDenseStore)
        case collapsing(positive: CollapsingLowestDenseStore, negative: CollapsingLowestDenseStore)
    }

    let mapping: LogarithmicMapping
    var storage: Storage
    var zeroCount: Double = 0
    var _min: Double = .nan
    var _max: Double = .nan
    var _sum: Double = 0
    var _count: Double = 0

    public init() {
        self.mapping = LogarithmicMapping(relativeAccuracy: 0.01)
        self.storage = .unbounded(positive: UnboundedDenseStore(),
                                  negative: UnboundedDenseStore())
    }

    public init(relativeAccuracy: Double) throws(DDSketchError) {
        guard relativeAccuracy > 0, relativeAccuracy < 1 else {
            throw .invalidRelativeAccuracy
        }
        self.mapping = LogarithmicMapping(relativeAccuracy: relativeAccuracy)
        self.storage = .unbounded(positive: UnboundedDenseStore(),
                                  negative: UnboundedDenseStore())
    }

    public init(relativeAccuracy: Double, maxNumBins: Int) throws(DDSketchError) {
        guard relativeAccuracy > 0, relativeAccuracy < 1 else {
            throw .invalidRelativeAccuracy
        }
        guard maxNumBins > 0 else {
            throw .invalidMaxNumBins
        }
        self.mapping = LogarithmicMapping(relativeAccuracy: relativeAccuracy)
        self.storage = .collapsing(positive: CollapsingLowestDenseStore(maxNumBins: maxNumBins),
                                   negative: CollapsingLowestDenseStore(maxNumBins: maxNumBins))
    }

    // MARK: - Public properties

    public var relativeAccuracy: Double { mapping.relativeAccuracy }
    public var count: Double { _count }
    public var sum: Double { _sum }
    public var min: Double { _min }
    public var max: Double { _max }
    public var isEmpty: Bool { _count == 0 }
    public var average: Double {
        if _count == 0 { return .nan }
        return _sum / _count
    }

    // MARK: - Insertion

    public mutating func add(_ value: Double) {
        add(value, weight: 1.0)
    }

    public mutating func add(_ value: Double, weight: Double) {
        if weight <= 0 { return }
        if _count == 0 {
            _min = value
            _max = value
        } else {
            if value < _min { _min = value }
            if value > _max { _max = value }
        }
        let delta: Double = value * weight
        _sum += delta
        _count += weight

        if value > mapping.minIndexableValue {
            let idx: Int = mapping.index(value)
            switch storage {
            case .unbounded(var p, let n):
                p.add(index: idx, count: weight)
                storage = .unbounded(positive: p, negative: n)
            case .collapsing(var p, let n):
                p.add(index: idx, count: weight)
                storage = .collapsing(positive: p, negative: n)
            }
        } else if value < -mapping.minIndexableValue {
            let absV: Double = -value
            let idx: Int = mapping.index(absV)
            switch storage {
            case .unbounded(let p, var n):
                n.add(index: idx, count: weight)
                storage = .unbounded(positive: p, negative: n)
            case .collapsing(let p, var n):
                n.add(index: idx, count: weight)
                storage = .collapsing(positive: p, negative: n)
            }
        } else {
            zeroCount += weight
        }
    }

    // MARK: - Queries

    /// Returns the value at the q-th quantile, or `nil` if the sketch is empty.
    ///
    /// The returned value satisfies `|result - trueQuantile| / |trueQuantile| ≤ α`
    /// (relative-error guarantee), except at exactly zero where the absolute
    /// error is bounded by the bucket width near zero.
    public func quantile(_ q: Double) throws(DDSketchError) -> Double? {
        guard q >= 0.0, q <= 1.0 else { throw .invalidQuantile }
        if _count == 0 { return nil }
        // Edge cases: q=0 → minimum, q=1 → maximum. Avoids subtle off-by-one
        // in the cumulative walk when zeroCount is zero.
        if q == 0.0 { return _min }
        if q == 1.0 { return _max }
        let rank: Double = q * _count
        var cumulative: Double = 0
        var found: Double? = nil

        switch storage {
        case .unbounded(let p, let n):
            n.iterateBuckets(ascending: false) { idx, count in
                if found != nil { return }
                cumulative += count
                if cumulative >= rank {
                    found = -mapping.value(idx)
                }
            }
            if found != nil { return found }
            cumulative += zeroCount
            if cumulative >= rank {
                return 0.0
            }
            p.iterateBuckets(ascending: true) { idx, count in
                if found != nil { return }
                cumulative += count
                if cumulative >= rank {
                    found = mapping.value(idx)
                }
            }
        case .collapsing(let p, let n):
            n.iterateBuckets(ascending: false) { idx, count in
                if found != nil { return }
                cumulative += count
                if cumulative >= rank {
                    found = -mapping.value(idx)
                }
            }
            if found != nil { return found }
            cumulative += zeroCount
            if cumulative >= rank {
                return 0.0
            }
            p.iterateBuckets(ascending: true) { idx, count in
                if found != nil { return }
                cumulative += count
                if cumulative >= rank {
                    found = mapping.value(idx)
                }
            }
        }
        return found ?? _max
    }

    /// Merge `other` into `self`. Both sketches must share `relativeAccuracy`
    /// (within 1e-12) and use the same store kind.
    public mutating func merge(_ other: DDSketch) throws(DDSketchError) {
        let alphaDelta: Double = abs(self.mapping.relativeAccuracy - other.mapping.relativeAccuracy)
        guard alphaDelta < 1e-12 else { throw .mergeIncompatible }
        switch (self.storage, other.storage) {
        case (.unbounded(var sp, var sn), .unbounded(let op, let on)):
            sp.merge(op)
            sn.merge(on)
            self.storage = .unbounded(positive: sp, negative: sn)
        case (.collapsing(var sp, var sn), .collapsing(let op, let on)):
            guard sp.kind == op.kind else { throw .mergeIncompatible }
            sp.merge(op)
            sn.merge(on)
            self.storage = .collapsing(positive: sp, negative: sn)
        default:
            throw .mergeIncompatible
        }
        self.zeroCount += other.zeroCount
        if other._count > 0 {
            if self._count == 0 {
                self._min = other._min
                self._max = other._max
            } else {
                if other._min < self._min { self._min = other._min }
                if other._max > self._max { self._max = other._max }
            }
            self._sum += other._sum
            self._count += other._count
        }
    }

    /// Iterate buckets in value-ascending order: negatives by magnitude
    /// descending, then zero (if non-empty), then positives ascending.
    public func bucketCounts() -> [Bucket] {
        var out: [Bucket] = []
        switch storage {
        case .unbounded(let p, let n):
            n.iterateBuckets(ascending: false) { idx, count in
                let lo: Double = -mapping.upperBound(idx)
                let hi: Double = -mapping.lowerBound(idx)
                out.append(Bucket(lowerBound: lo, upperBound: hi, count: count))
            }
            if zeroCount > 0 {
                out.append(Bucket(lowerBound: 0, upperBound: 0, count: zeroCount))
            }
            p.iterateBuckets(ascending: true) { idx, count in
                let lo: Double = mapping.lowerBound(idx)
                let hi: Double = mapping.upperBound(idx)
                out.append(Bucket(lowerBound: lo, upperBound: hi, count: count))
            }
        case .collapsing(let p, let n):
            n.iterateBuckets(ascending: false) { idx, count in
                let lo: Double = -mapping.upperBound(idx)
                let hi: Double = -mapping.lowerBound(idx)
                out.append(Bucket(lowerBound: lo, upperBound: hi, count: count))
            }
            if zeroCount > 0 {
                out.append(Bucket(lowerBound: 0, upperBound: 0, count: zeroCount))
            }
            p.iterateBuckets(ascending: true) { idx, count in
                let lo: Double = mapping.lowerBound(idx)
                let hi: Double = mapping.upperBound(idx)
                out.append(Bucket(lowerBound: lo, upperBound: hi, count: count))
            }
        }
        return out
    }
}

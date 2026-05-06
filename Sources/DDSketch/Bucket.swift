// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

extension DDSketch {
    /// One bucket of a ``DDSketch``: closed-open range [lowerBound, upperBound)
    /// and the (possibly weighted) count of samples that fell in it.
    public struct Bucket: Sendable, Hashable {
        public let lowerBound: Double
        public let upperBound: Double
        public let count: Double

        public init(lowerBound: Double, upperBound: Double, count: Double) {
            self.lowerBound = lowerBound
            self.upperBound = upperBound
            self.count = count
        }
    }
}

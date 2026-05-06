// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import DDSketch

@Suite("DDSketch.Bucket")
struct BucketTests {
    @Test("Bucket stores three Doubles")
    func fields() {
        let b = DDSketch.Bucket(lowerBound: 1.0, upperBound: 1.02, count: 5.0)
        #expect(b.lowerBound == 1.0)
        #expect(b.upperBound == 1.02)
        #expect(b.count == 5.0)
    }

    @Test("Bucket is Sendable + Hashable + Equatable")
    func conformances() {
        let a = DDSketch.Bucket(lowerBound: 1.0, upperBound: 2.0, count: 1.0)
        let b = DDSketch.Bucket(lowerBound: 1.0, upperBound: 2.0, count: 1.0)
        let c = DDSketch.Bucket(lowerBound: 1.0, upperBound: 2.0, count: 2.0)
        #expect(a == b)
        #expect(a != c)
        var set: Set<DDSketch.Bucket> = []
        set.insert(a)
        #expect(set.contains(b))
        let _: any Sendable = a
    }
}

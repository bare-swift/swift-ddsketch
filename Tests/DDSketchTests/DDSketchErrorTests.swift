// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

import Testing
@testable import DDSketch

@Suite("DDSketchError")
struct DDSketchErrorTests {
    @Test("DDSketchError is Sendable, Equatable, Error")
    func conformances() {
        let a: DDSketchError = .invalidQuantile
        let b: DDSketchError = .invalidQuantile
        let c: DDSketchError = .invalidRelativeAccuracy
        #expect(a == b)
        #expect(a != c)
        let _: any Error = a
        let _: any Sendable = a
    }

    @Test("All four cases are distinguishable")
    func cases() {
        let xs: [DDSketchError] = [
            .invalidRelativeAccuracy,
            .invalidQuantile,
            .mergeIncompatible,
            .invalidMaxNumBins,
        ]
        for i in 0..<xs.count {
            for j in 0..<xs.count where i != j {
                #expect(xs[i] != xs[j])
            }
        }
    }
}

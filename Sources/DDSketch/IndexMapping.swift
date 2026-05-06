// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

/// Internal: maps positive `Double` values to `Int` bucket indices and back.
///
/// Logarithmic formulation per Masson/Rim/Lee 2019:
///
///     gamma  = (1 + α) / (1 - α)
///     index(v) = ⌈log_γ(v)⌉           // equivalently: ⌈log(v) * (1/log(γ))⌉
///     value(i) = γ^(i - 0.5)            // bucket midpoint, used for quantile estimation
///     lowerBound(i) = γ^(i - 1)
///     upperBound(i) = γ^i
///
/// Bound: `|value(index(v)) - v| / v ≤ α`.
struct LogarithmicMapping: Sendable, Equatable {
    let relativeAccuracy: Double
    let gamma: Double
    let multiplier: Double           // 1 / log(gamma); precomputed
    /// Values at or below `minIndexableValue` are treated as zero.
    let minIndexableValue: Double

    init(relativeAccuracy: Double) {
        let alpha: Double = relativeAccuracy
        self.relativeAccuracy = alpha
        let g: Double = (1.0 + alpha) / (1.0 - alpha)
        self.gamma = g
        let logG: Double = log(g)
        self.multiplier = 1.0 / logG
        self.minIndexableValue = 1e-9
    }

    /// Bucket index for a strictly positive `value`. Caller's responsibility
    /// to ensure `value > 0`.
    func index(_ value: Double) -> Int {
        let logV: Double = log(value)
        let scaled: Double = logV * multiplier
        let ceiled: Double = scaled.rounded(.up)
        return Int(ceiled)
    }

    /// Bucket midpoint (for quantile estimation): γ^(i - 0.5).
    func value(_ index: Int) -> Double {
        let exponent: Double = Double(index) - 0.5
        return pow(gamma, exponent)
    }

    /// Bucket inclusive lower bound: γ^(i - 1).
    func lowerBound(_ index: Int) -> Double {
        let exponent: Double = Double(index) - 1.0
        return pow(gamma, exponent)
    }

    /// Bucket exclusive upper bound: γ^i.
    func upperBound(_ index: Int) -> Double {
        let exponent: Double = Double(index)
        return pow(gamma, exponent)
    }
}

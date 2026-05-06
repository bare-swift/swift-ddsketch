// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// Errors thrown by ``DDSketch`` initializers and methods.
public enum DDSketchError: Error, Equatable, Sendable {
    /// `relativeAccuracy` is not in the open interval (0, 1).
    case invalidRelativeAccuracy

    /// `quantile(_:)` argument is not in [0, 1].
    case invalidQuantile

    /// `merge(_:)` was called with a sketch using a different
    /// relative accuracy or store kind.
    case mergeIncompatible

    /// `maxNumBins` is ≤ 0.
    case invalidMaxNumBins
}

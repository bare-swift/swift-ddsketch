// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Copyright (c) 2026 The bare-swift Project Authors.

/// Sendable, Foundation-free DDSketch — a streaming quantile sketch with
/// relative-error guarantees.
///
/// For any input distribution, ``quantile(_:)`` returns a value within
/// `(1 ± α)` of the true `q`-th quantile of the inserted samples.
public struct DDSketch: Sendable {
    public init() {
        fatalError("not implemented yet — Task 10")
    }
}

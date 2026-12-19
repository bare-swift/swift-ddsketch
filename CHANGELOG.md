# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0] - 2026-12-19

First stable release under the bare-swift stability policy (docs/stability.md). The public API is unchanged from 0.1.0.

### Changed
- `DDSketchError` is documented as non-frozen: later minor releases may add cases, so `switch` statements over it should include a `default:` case.
- CI now checks API stability against the latest tag on every pull request.
- Minimum toolchain raised to Swift 6.4 (`swift-tools-version: 6.4`), per [RFC-0044](https://github.com/bare-swift/bare-swift/blob/main/rfcs/0044-swift-6.4-toolchain-floor.md). CI now builds and tests on Swift 6.4 on macOS and Linux. No source or API changes.

## [0.1.0] - 2026-05-06

### Added
- `DDSketch` value type — Sendable, Foundation-free streaming quantile sketch with relative-error guarantees.
- Construction: `DDSketch()` (default α=0.01, unbounded), `DDSketch(relativeAccuracy:)`, `DDSketch(relativeAccuracy:maxNumBins:)` (memory-bounded via collapsing-lowest).
- Insertion: `add(_:)` and `add(_:weight:)` for unweighted / weighted samples; supports positive, negative, and zero values.
- Merging: `merge(_:)` — exact, fully mergeable; throws `mergeIncompatible` on α or store-kind mismatch.
- Queries: `quantile(_:)` (returns nil for empty), `count`, `sum`, `min`, `max`, `average`, `isEmpty`, `relativeAccuracy`, `bucketCounts()`.
- `DDSketch.Bucket` struct exposing bucket boundaries + counts for tooling/serialization.
- `DDSketchError` typed error enum (`invalidRelativeAccuracy`, `invalidQuantile`, `mergeIncompatible`, `invalidMaxNumBins`).
- Internal logarithmic index mapping per Masson/Rim/Lee 2019 (relative-error bound = α exactly).
- Internal `UnboundedDenseStore` and `CollapsingLowestDenseStore`.
- DocC documentation, full README example, NOTICE crediting upstream `sketches-ddsketch` Rust crate, `sketches-java`, and the original VLDB paper.

### Limitations (out of scope for v0.1)
- Cubically-interpolated index mapping (Datadog's prod fast path; ~5× faster on insertion, slightly looser bound).
- `CollapsingHighestDenseStore`. Mirror of lowest-collapsing; rarely useful in observability.
- Sparse / paginated stores.
- Protobuf serialization (Datadog Agent wire format). Composes naturally with swift-varint when added.
- t-digest. Different algorithm; would be a separate package if shipped at all.
- Public `IndexMapping` / `Store` protocol surface.

# swift-ddsketch

Sendable, Foundation-free DDSketch — a streaming quantile sketch with **relative-error guarantees**. For any input distribution, `quantile(q)` returns a value within `(1 ± α)` of the true `q`-th quantile.

Translated from Datadog's [`sketches-ddsketch`](https://crates.io/crates/sketches-ddsketch) Rust crate. Algorithm: Masson/Rim/Lee, [VLDB 2019](https://www.vldb.org/pvldb/vol12/p2195-masson.pdf).

Part of the [bare-swift](https://github.com/bare-swift) ecosystem.

## Install

```swift
.package(url: "https://github.com/bare-swift/swift-ddsketch.git", from: "0.1.0")
```

```swift
.product(name: "DDSketch", package: "swift-ddsketch")
```

## Usage

```swift
import DDSketch

// Default: 1% relative error, unbounded memory.
var sketch = DDSketch()
for sample in latencies {                  // [Double]
    sketch.add(sample)
}

let p50 = try sketch.quantile(0.5)!        // ±1% relative error
let p99 = try sketch.quantile(0.99)!       // ±1% relative error too — the killer feature

// Tighter accuracy, bounded memory:
var bounded = try DDSketch(relativeAccuracy: 0.005, maxNumBins: 2048)

// Merging across processes / shards:
try sketch.merge(otherSketch)
```

DDSketch is the right tool when:
- You care about **multiple quantiles** (p50 *and* p99) and don't want bucket-tuning headaches.
- You **merge** quantile estimates across shards/hosts.
- Your distribution is **heavy-tailed** (latency, payload size, GC pause times).

## Documentation

Full DocC documentation: <https://bare-swift.github.io/swift-ddsketch/>

## Source

Translated from the Rust crate [`sketches-ddsketch`](https://crates.io/crates/sketches-ddsketch). Algorithm from [Masson, Rim, Lee. VLDB 2019](https://www.vldb.org/pvldb/vol12/p2195-masson.pdf).

## License

Apache 2.0 with LLVM exception. See [LICENSE](./LICENSE) and [NOTICE](./NOTICE).

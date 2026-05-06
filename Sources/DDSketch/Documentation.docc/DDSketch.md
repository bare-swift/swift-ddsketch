# ``DDSketch``

A streaming quantile sketch with **relative-error guarantees**.

## Overview

For any input distribution, `quantile(q)` returns a value within `(1 ± α)` of
the true `q`-th quantile, regardless of the data. Unlike fixed-bucket
histograms, you don't need to know the value range up front.

```swift
import DDSketch

var sketch = DDSketch()
for sample in samples {
    sketch.add(sample)
}

let p99 = try sketch.quantile(0.99)!   // ±1% relative error
```

DDSketch is **fully mergeable**: sketches from different shards / hosts can
be combined exactly. Use ``DDSketch/merge(_:)`` to combine sketches that
share the same ``DDSketch/relativeAccuracy``.

## Topics

### Construction

- ``DDSketch/init()``
- ``DDSketch/init(relativeAccuracy:)``
- ``DDSketch/init(relativeAccuracy:maxNumBins:)``

### Adding samples

- ``DDSketch/add(_:)``
- ``DDSketch/add(_:weight:)``

### Merging

- ``DDSketch/merge(_:)``

### Queries

- ``DDSketch/quantile(_:)``
- ``DDSketch/count``
- ``DDSketch/sum``
- ``DDSketch/min``
- ``DDSketch/max``
- ``DDSketch/average``
- ``DDSketch/isEmpty``
- ``DDSketch/relativeAccuracy``
- ``DDSketch/bucketCounts()``
- ``DDSketch/Bucket``

### Errors

- ``DDSketchError``

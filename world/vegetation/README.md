# GPU Grass Clipmap

`DenseGroundCoverStreamer` retains its scene/API name but now owns a player-centered GPU clipmap. `GroundFloraStreamer` still supplies flowers, reeds, ferns and shrubs without a second grass layer.

Three permanent levels use 2, 4 and 8 m spacing, each split into four quadrants for frustum culling. The 12 MultiMeshes allocate 1,860 clump slots once (previously 100 tiles and 25,600 slots). Identity transforms are uploaded with `MultiMesh.buffer`; the vertex shader derives positions from `INSTANCE_ID` and an absolute world-cell origin. Walking, grid snaps, teleports, road updates and floating-origin changes never allocate or rewrite instance buffers.

The near/middle transition blends across 16–24 m and the middle/far transition across 32–44 m using complementary, fixed screen-space dither coverage. Overlapping levels gradually exchange pixels instead of switching entire clumps; coarse levels retain a subset of the same roots, rotation, colour and jitter. Geometry reduces from 12 to 6 to 3 blades, then shortens between 55 and 70 m. Existing terrain shading supplies distant grass colour and detail. The opaque default submits at most 43,992 triangles before quadrant culling and shader masking. Hidden slots still have vertex cost; transition bands rasterize both levels, so unchanged instance and triangle counts do not imply unchanged GPU time. These counts are not a GPU performance measurement.

The 27 × 27 floating-point terrain texture preserves the existing 8 m terrain-triangle interpolation and shoreline, slope, altitude, biome, road, camp, settlement, graveyard and wayshrine masks. A 192 m footprint plus an 8 m border on each side covers the 70 m grass radius with a 32 m map recenter step. Overlapping height/water samples and unchanged mask pixels are reused. The shared 3 ms cooperative scheduler still controls map preparation; region creation and texture uploads use its engine-operation admission. Indivisible engine operations may exceed that soft budget.

Grid origins follow the player independently of texture preparation. Only the newest requested map is retained; obsolete yielded work is cancelled. A complete texture, origin, sample cache and height bounds publish together. The shader hides roots outside the committed map's safe interior instead of extending clamped heights after rapid travel. Grass is hidden until the first map arrives. Tall-grass stealth queries continue to use the committed coverage map.

All APIs are Godot 4.7-compatible, using ordinary per-region material uniforms in Compatibility and Forward+ rendering. See Godot's [MultiMesh guidance](https://docs.godotengine.org/en/latest/tutorials/performance/using_multimesh.html) for shader placement, texture inputs and batch culling.

## Compare on target hardware

The console accepts `grass blades`, `grass tufts` and `grass status`. Tufts use 3/2/1 curved cards and a lazily created mipmapped atlas; both styles share masks and placement. Alpha scissor may cost more than opaque geometry on some GPUs.

```sh
godot --path . res://world/vegetation/benchmarks/grass_comparison.tscn
```

The roughly 72-second comparison measures a grass-free baseline, blades and tufts from standing, grazing and moving viewpoints. Each phase warms up before collecting whole-viewport render CPU and supported GPU timings, then prints `GRASS_COMPARISON` JSON. Repeat on the same renderer, resolution and hardware. GPU timing remains null when unavailable; headless mode does not publish performance results.

`grass status` reports enabled regions, submitted clumps and triangles before frustum/coverage rejection, plus whole-viewport timing when available. The profiler reports permanent region counts under grass.

## Regression checks

```sh
godot --headless --path . --script world/vegetation/tests/check_grass_clumps.gd
godot --headless --path . --script world/vegetation/tests/check_rolling_grass.gd
godot --headless --path . --script world/vegetation/tests/check_grass_map_parity.gd
godot --headless --path . --script world/vegetation/tests/check_retained_road_updates.gd
godot --headless --path . --script application/streaming/tests/check_world_streaming.gd
godot --headless --path . --script actors/player/stealth/tests/check_stealth.gd
# A rendered display is required for the pixel assertions:
godot --path . --rendering-method gl_compatibility --script world/vegetation/tests/check_grass_clipmap_render.gd
godot --path . --rendering-method forward_plus --script world/vegetation/tests/check_grass_clipmap_render.gd
```

The rendered regression checks visible geometry, pixel-stable roots across positive/negative grid snaps and rebasing, terrain heights, both styles, empty masks, stale-map rejection and teleport recovery. These checks do not replace performance measurements on the target GPU.

# GPU Grass Clipmap

`DenseGroundCoverStreamer` retains its scene/API name but now owns a player-centered GPU clipmap. `GroundFloraStreamer` still supplies flowers, reeds, ferns and shrubs without a second grass layer.

Three permanent levels use 2, 4 and 8 m spacing, each split into four quadrants for frustum culling. The 12 MultiMeshes allocate 1,860 clump slots once (previously 100 tiles and 25,600 slots). Identity transforms are uploaded with `MultiMesh.buffer`; the vertex shader derives positions from `INSTANCE_ID` and an absolute world-cell origin. Walking, grid snaps, teleports, road updates and floating-origin changes never allocate or rewrite instance buffers.

The near/middle transition blends across 16–24 m and the middle/far transition across 32–44 m using complementary, fixed screen-space dither coverage. Overlapping levels gradually exchange pixels instead of switching entire clumps; coarse levels retain a subset of the same roots, rotation, colour and jitter. Geometry reduces from 12 to 6 to 3 blades, then shortens between 55 and 70 m. Existing terrain shading supplies distant grass colour and detail. The opaque default submits at most 43,992 triangles before quadrant culling and shader masking. Hidden slots still have vertex cost; transition bands rasterize both levels, so unchanged instance and triangle counts do not imply unchanged GPU time. These counts are not a GPU performance measurement.

The 27 × 27 floating-point terrain texture preserves the existing 8 m terrain-triangle interpolation and shoreline, slope, altitude, biome, road, camp, settlement, graveyard and wayshrine masks. A 192 m footprint plus an 8 m border on each side covers the 70 m grass radius with a 32 m map recenter step. Overlapping height/water samples and unchanged mask pixels are reused. The shared 3 ms cooperative scheduler still controls map preparation; region creation and texture uploads use its engine-operation admission. Indivisible engine operations may exceed that soft budget.

Grid origins follow the player independently of texture preparation. Only the newest requested map is retained; obsolete yielded work is cancelled. A complete texture, origin, sample cache and height bounds publish together. The shader hides roots outside the committed map's safe interior instead of extending clamped heights after rapid travel. Grass is hidden until the first map arrives. Tall-grass stealth queries continue to use the committed coverage map.

All APIs are Godot 4.7-compatible, using ordinary per-region material uniforms in Compatibility and Forward+ rendering. See Godot's [MultiMesh guidance](https://docs.godotengine.org/en/latest/tutorials/performance/using_multimesh.html) for shader placement, texture inputs and batch culling.

## Avoiding Repeated Work

Normal frame processing skips unchanged player uniforms, terrain-map bindings, readiness and region visibility. Region positioning returns early until the finest world-grid cell or floating origin changes. Horizontal movement still updates distance fades every frame, and material/texture replacement, map publication, rebasing and readiness changes invalidate the appropriate state. Explicit `_update_clipmap()` calls retain a forced synchronization; the production frame loop and rendered benchmark opt into reuse with `_update_clipmap(false)`.

Incremental map generation keeps scheduler checkpoints at each row and before every new procedural height/water or coverage query. Retained samples and pixels no longer request individual admission. In the isolated unchanged-map fixture this reduces checkpoint calls from 1,512 to 54 while retaining byte-identical height/coverage pixels, pause handling and stale-request cancellation. The scheduler's soft budget and expensive-work admission are unchanged.

The vertex shader rejects invalid map regions and fully faded clipmap levels before fetching terrain. Accepted vertices fetch only the three corners of their terrain triangle. Current blade and tuft vertices need either projected root-edge height or fixed blade-root height, so the unused second grounding lookup is skipped. Intermediate root weights retain the original two-sample blend for future geometry. Geometry, spacing, density, variation, wind, masks, distance bands and tall-grass behavior are unchanged.

Local Godot 4.7.2 measurements of the stationary CPU update (seven batches of 20,000 calls) decreased from a median 6.42 microseconds to 1.39 microseconds. This measures only grass synchronization, not total frame time. Sixteen Compatibility-rendered comparisons against the original shader produced identical pixels, covering both styles, flat/nonplanar terrain, signed world cells, frozen wind phases, near/middle/far views, partial/empty masks, rebasing and stale-map rejection.

Validation used an isolated copy of the downloaded source. Large binary assets were unavailable through the connector; unrelated arm visuals, music, Steam extension loading and the settings-autoload dependency were disabled in that copy only. Production grass, terrain generation, road filtering, scheduler and stealth code remained under test. Eight headless regressions and the existing rendered clipmap regression passed. Whole-viewport software-rendered timings were collected in both orders and with interleaved original/optimized shaders, but host variance prevents a reliable hardware speedup claim. This does not validate full-game asset loading, Forward+ or target-hardware FPS.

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
godot --headless --path . --script world/vegetation/tests/check_grass_render_updates.gd
godot --headless --path . --script world/vegetation/tests/check_retained_road_updates.gd
godot --headless --path . --script application/streaming/tests/check_world_streaming.gd
godot --headless --path . --script actors/player/stealth/tests/check_stealth.gd
# A rendered display is required for the pixel assertions:
godot --path . --rendering-method gl_compatibility --script world/vegetation/tests/check_grass_clipmap_render.gd
godot --path . --rendering-method forward_plus --script world/vegetation/tests/check_grass_clipmap_render.gd
```

The rendered regression checks visible geometry, pixel-stable roots across positive/negative grid snaps and rebasing, terrain heights, both styles, empty masks, stale-map rejection and teleport recovery. These checks do not replace performance measurements on the target GPU.

For an independent before/after shader comparison, extract the unchanged reference from Git and render both shader versions on the same current production geometry:

```sh
git show f1f05f21a3157e16ca6c2058bc5e1b354b150a91:world/vegetation/dense_ground_cover.gdshader > /tmp/wyrdlands_reference_grass.gdshader
godot --path . --rendering-method gl_compatibility --script world/vegetation/tests/check_grass_shader_parity.gd -- --reference-shader=/tmp/wyrdlands_reference_grass.gdshader
```

The parity test requires a rendered display and an existing reference file. It freezes the shader time identically, checks that expected grass is actually visible, and compares every rendered pixel. The test permits less than one unit of summed RGB rounding error over the entire viewport; the recorded run had zero error in every case.

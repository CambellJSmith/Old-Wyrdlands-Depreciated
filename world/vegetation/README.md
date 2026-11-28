# GPU Grass Clipmap

`DenseGroundCoverStreamer` retains its scene/API name but now owns a player-centered GPU clipmap. `GroundFloraStreamer` still supplies flowers, reeds, ferns and shrubs without a second grass layer.

Three permanent levels use 2, 4 and 8 m spacing. Each level holds only the cells whose jittered roots can fall inside its distance band (a disc to 18 m, a ring 12–38 m, a ring 28–60 m) rather than a square grid, and splits them into eight angular sectors for frustum culling, giving 24 MultiMeshes and 823 clump slots (previously 12 square quadrants and 1,860 slots, about 45% of which could never draw). Each instance carries a static cell offset in `INSTANCE_CUSTOM`; the vertex shader adds it to the level's origin cell, the cell containing the player. Instances are stored nearest-first and near levels use a higher `render_priority`, so the Compatibility renderer (no depth prepass) draws front-to-back where it can. Walking, grid snaps, teleports, road updates and floating-origin changes never allocate or rewrite instance buffers.

Clumps are tufts of blades sharing a small cross-shaped base of four vertices (`GrassClumpGeometry.blades`). A straight blade costs one extra vertex; the tallest 15% of near blades get two more for a curved profile. Measured on an Iris Xe iGPU, grass cost tracks vertex invocations almost exactly (a shader that does nothing still costs about 2 ns per vertex), so shared bases buy density rather than invisible detail. Near clumps hold 14 tufts × 4 blades, middle 10 × 4 wider blades, far 7 × 3 still wider blades.

Each blade has a stable rank. A level keeps blades whose rank lies inside its detail interval and grows or shrinks them from the root over a soft window, so levels exchange individual blades across 12–18 m and 28–38 m, and far blades shrink away between 48 and 60 m, where terrain shading continues the meadow. There is no screen-space dither and no `discard` in the blade shader, so early depth testing stays enabled. Hidden blades fold onto their tuft root as zero-area triangles; whole clumps outside a level's band, an invalid map or full fade collapse before any terrain fetch. Each vertex makes one terrain lookup at its tuft root, giving both grounding height and the road, shore and clearing mask, so masks thin the meadow tuft by tuft and blade by blade, and grass at mask edges is shorter.

Shading is computed per vertex: sky-facing normals with a slight sideways crease light blades like the ground beneath them (Burley diffuse, matching the terrain). Roots are darker and tips paler, with per-blade variation and broad dry or lush patches. Wind is a rolling gust that travels along `wind_direction`, bending and brightening the field, plus per-blade flutter. Blades part within `interaction_radius` of the player. The terrain shader darkens soil under near grass toward the grass-root tone, so gaps read as depth in the sward, and shares the grass palette further out.

The 27 × 27 floating-point terrain texture preserves the existing 8 m terrain-triangle interpolation and shoreline, slope, altitude, biome, road, camp, settlement, graveyard and wayshrine masks. A 192 m footprint plus an 8 m border on each side covers the 70 m grass radius with a 32 m map recenter step. Overlapping height/water samples and unchanged mask pixels are reused. The shared 3 ms cooperative scheduler still controls map preparation; region creation and texture uploads use its engine-operation admission. Indivisible engine operations may exceed that soft budget.

Grid origins follow the player independently of texture preparation. Only the newest requested map is retained; obsolete yielded work is cancelled. A complete texture, origin, sample cache and height bounds publish together. The shader hides roots outside the committed map's safe interior instead of extending clamped heights after rapid travel. Grass is hidden until the first map arrives. Tall-grass stealth queries continue to use the committed coverage map.

All APIs are Godot 4.7-compatible, using ordinary per-region material uniforms in Compatibility and Forward+ rendering. See Godot's [MultiMesh guidance](https://docs.godotengine.org/en/latest/tutorials/performance/using_multimesh.html) for shader placement, texture inputs and batch culling.

## Measured cost

Interleaved grass-on/off GPU timings (1920×1080, Compatibility, Mesa Iris Xe, real terrain shader under the grass) put the original and current grass within about 0.1–0.15 ms of each other per frame (≈0.3–0.4 ms vs ≈0.35–0.5 ms). The current grass processes fewer vertices (vertex-only cost at ×4 copies: 0.62 ms vs 0.74 ms), draws roughly twice the blades and covers far more of the screen; the remaining difference is fragment work on those extra visible pixels. Shadow receiving accounts for about a quarter of grass fragment cost. Timings on this hardware vary by ±0.1 ms between runs, so repeat comparisons on target hardware.

## Avoiding Repeated Work

Normal frame processing skips unchanged player uniforms, terrain-map bindings, readiness and region visibility. Region positioning returns early until the finest world-grid cell or floating origin changes. Horizontal movement still updates distance fades every frame, and material/texture replacement, map publication, rebasing and readiness changes invalidate the appropriate state. Explicit `_update_clipmap()` calls retain a forced synchronization; the production frame loop and rendered benchmark opt into reuse with `_update_clipmap(false)`.

Incremental map generation keeps scheduler checkpoints at each row and before every new procedural height/water or coverage query. Retained samples and pixels no longer request individual admission. In the isolated unchanged-map fixture this reduces checkpoint calls from 1,512 to 54 while retaining byte-identical height/coverage pixels, pause handling and stale-request cancellation. The scheduler's soft budget and expensive-work admission are unchanged.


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

The rendered regression sets `wind_strength` and `interaction_strength` to zero and checks visible geometry, pixel-stable roots across positive/negative grid snaps and rebasing, terrain heights, both styles, empty masks, stale-map rejection and teleport recovery. These checks do not replace performance measurements on the target GPU. On Mesa Iris Xe the snap and rebase pixel comparisons exceed their <1.0 summed-RGB tolerance for both the original grass (2 and 81) and the current grass (about 1,000 and 490): blade roots stay in place and only edge pixels flip with rasterization rounding, which thin tapered tips expose more often.

For an independent before/after shader comparison, extract the unchanged reference from Git and render both shader versions on the same current production geometry:

```sh
git show f1f05f21a3157e16ca6c2058bc5e1b354b150a91:world/vegetation/dense_ground_cover.gdshader > /tmp/wyrdlands_reference_grass.gdshader
godot --path . --rendering-method gl_compatibility --script world/vegetation/tests/check_grass_shader_parity.gd -- --reference-shader=/tmp/wyrdlands_reference_grass.gdshader
```

The parity test only applies to changes meant to preserve visuals; the current look intentionally differs from earlier references. It requires a rendered display and an existing reference file. It freezes the shader time identically, checks that expected grass is actually visible, and compares every rendered pixel. The test permits less than one unit of summed RGB rounding error over the entire viewport; the recorded run had zero error in every case.

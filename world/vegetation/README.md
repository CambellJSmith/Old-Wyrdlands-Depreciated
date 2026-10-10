# Tiled Grass

DenseGroundCoverStreamer owns the grass layer. GroundFloraStreamer retains flowers, reeds, ferns and shrubs without generating a second grass layer.

Grass uses shared clump meshes and a retained rolling terrain height/coverage map. Wind, variation, root grounding and distance fading run in the vertex shader. Absolute roots come from instance transforms plus the floating world origin, avoiding Compatibility renderer custom-data precision loss.

The default is opaque `blades`. The developer console also accepts `grass tufts` and `grass status`. Both styles share placement, density, terrain masks and LOD distances. Tufts use a generated mipmapped silhouette atlas and alpha scissor; fewer triangles do not guarantee faster rendering because overlapping cards increase fragment work.

Each 32 m tile contains up to 256 instances. Distance bands at 25, 45 and 70 m reduce instances to 256, 128, 64 and zero, with hysteresis. Blade geometry reduces from 12 to 6 to 3 blades; tuft geometry reduces from 3 to 2 to 1 curved cards. Terrain shading supplies distant grass colour/detail beyond the geometry fade.

## Compare On Target Hardware

Run from the repository root with a rendered display:

```sh
godot --path . res://world/vegetation/benchmarks/grass_comparison.tscn
```

The roughly 72-second comparison measures a grass-free baseline, blades and tufts from standing, grazing and moving viewpoints. Each phase warms up before collecting whole-viewport render CPU and supported GPU timings, then prints a `GRASS_COMPARISON` JSON result. Repeat runs on the same renderer, resolution and hardware. GPU timing remains null when unavailable. Headless mode exits without publishing performance results.

In-game `grass status` reports distance-enabled tiles, submitted clumps and triangle counts before frustum/coverage rejection, plus whole-viewport render timings when available. Wait after switching styles before comparing timings; first-use shader compilation and the rest of the game affect these numbers.

## Regression Checks

```sh
godot --headless --path . --script world/vegetation/tests/check_grass_clumps.gd
godot --headless --path . --script world/vegetation/tests/check_rolling_grass.gd
godot --headless --path . --script world/vegetation/tests/check_grass_map_parity.gd
godot --headless --path . --script world/vegetation/tests/check_retained_road_updates.gd
godot --headless --path . --script application/streaming/tests/check_world_streaming.gd
```

These validate geometry, shared placement, LOD, terrain-map retention, rebasing, movement, road clearing and world streaming. They do not replace rendered visual inspection or GPU measurements.

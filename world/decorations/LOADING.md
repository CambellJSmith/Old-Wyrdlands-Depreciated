# Tree loading

Runtime decoration libraries load `assets/decoration_meshes.res` instead of rebuilding 48 tree meshes and nine boulder meshes before placing the first chunk. The compressed asset is approximately 392 KiB and contains the same procedural surfaces and materials at all three detail levels. Runtime primitive collision construction is unchanged. The incremental path loads the asset through ResourceLoader's threaded API; missing or invalid assets retain the procedural fallback.

Regenerate the asset whenever TreeGeometry or boulder geometry/material generation changes:

```sh
godot --headless --path . --script world/decorations/authoring/bake_decoration_meshes.gd
```

`tests/check_baked_meshes.gd` compares every surface array, stored material property, all detail levels, and tree collision shapes with independently generated sources. A local headless comparison measured library construction at 11 ms for the baked asset versus 106 ms for procedural rebuilding. Cooperative scheduling previously stretched that construction work into seconds during world startup.

Nearby decoration chunks and initial mesh-library setup use priority zero alongside nearby terrain. Distant decorations retain priority two; existing scheduler aging and frame budgets continue to prevent starvation.

Tree exclusion no longer resolves a whole Cambell temple province when none of its seeded candidate positions can touch the requested scenery area. The spatial prefilter uses a conservative superset of every possible accepted site, with extra scenery padding. Actual candidate order, suitability, RNG consumption, accepted sites, and clearing distances are unchanged. Concurrent consumers also share in-flight wayshrine, graveyard and temple planning instead of duplicating identical searches. Completed results remain in their existing bounded caches.

Checks:

```sh
godot --headless --path . --script world/decorations/tests/check_baked_meshes.gd
godot --headless --path . --script world/cambell_temples/tests/check_reservation_planning.gd
godot --headless --path . --script world/decorations/tests/check_lod_reuse.gd
godot --headless --path . --script application/streaming/tests/check_world_streaming.gd
```

In the local 60 FPS headless startup capture, the previous implementation produced no tree chunks within 16 seconds. After these changes, the first chunk contained 85 trees at approximately 8.5 seconds, with 273 trees across four chunks by 16 seconds. Timing captures are headless CPU/loading measurements, not rendered gameplay or GPU benchmarks.

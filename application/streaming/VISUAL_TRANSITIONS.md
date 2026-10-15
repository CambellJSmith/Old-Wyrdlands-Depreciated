# World visual transitions

The game owns one `WorldVisualTransition` service. It observes new MeshInstance3D and MultiMeshInstance3D children beneath the game and reveals them over 0.65 seconds using pixel dithering. This covers streamed terrain, water, buildings, paths, scenery, and NPC meshes. Grass retains its own distance transitions; player meshes and UI/subviewport content are excluded.

Standard/ORM materials use temporary copies with Godot's built-in pixel dither. A broad distance band shifts during the reveal to provide essentially uniform coverage throughout the visible world while preserving authored material features. Custom fragment shaders receive a cached variant with a reveal discard. Original materials and shared meshes are restored when the reveal completes. MultiMesh reveals do not rewrite instance buffers. Freed nodes are tracked through weak references.

Tree and rock LOD changes retain one outgoing set of draw resources, without collisions. The replacement reveals first, then the outgoing visuals fade over another 0.65 seconds, preventing holes where both materials use the same dither pattern. A subsequent change removes previous outgoing visuals, bounding retained alternatives. These transitions temporarily allocate outgoing instance buffers and submit additional draws; target-hardware GPU performance still needs measurement.

Small plants fade across their existing 90 m distance margin. Their batch culling bounds include the chunk's half diagonal, so a still-visible near corner is not removed abruptly when the batch centre crosses the cutoff. Standard-material shrubs and shader-based flowers, reeds and ferns both use per-pixel distance fades.

Streaming radii, generation budgets, collision activation, and unload timing are unchanged. Visual reveals soften arrival after generation finishes; they do not load missing chunks earlier. Ground LOD mesh regeneration on an existing render node is separate from arrival and is not geomorphed by this service.

Validation:

```sh
godot --headless --path . --script application/streaming/tests/check_visual_transitions.gd
godot --headless --path . --script world/decorations/tests/check_lod_reuse.gd
godot --headless --path . --script world/vegetation/tests/check_retained_road_updates.gd
godot --path . --rendering-method gl_compatibility --script application/streaming/tests/check_visual_transition_render.gd
godot --path . --rendering-method forward_plus --script application/streaming/tests/check_visual_transition_render.gd
```

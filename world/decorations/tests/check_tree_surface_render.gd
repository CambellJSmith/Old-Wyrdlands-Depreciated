extends SceneTree
const Reference = preload("res://world/decorations/tests/check_tree_surface_batching.gd")
func _initialize(): run.call_deferred()
func draw() -> Image:
    for i: int in range(3):
        await process_frame
        await RenderingServer.frame_post_draw
    return root.get_texture().get_image()
func run() -> void:
    if DisplayServer.get_name() == "headless": quit(1); return
    root.size = Vector2i(256, 256)
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.position = Vector3(19, 14, 24)
    camera.look_at(Vector3(0, 6, 0))
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-40, -30, 0)
    root.add_child(sun)
    var visual := MeshInstance3D.new()
    root.add_child(visual)
    var original := Reference.TwoSurfaceReference.new()
    var updated := TreeGeometry.new()
    # Freeze wind so captures taken at different times compare exactly.
    original._wood.set_shader_parameter("wind_strength", 0.0)
    updated._wood.set_shader_parameter("wind_strength", 0.0)
    var original_draws := 0
    var merged_draws := 0
    for variant: int in range(TreeGeometry.VARIANT_COUNT):
        for lod: int in range(3):
            visual.mesh = original.build(variant, lod)
            var before := await draw()
            original_draws += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
            visual.mesh = updated.build(variant, lod)
            var after := await draw()
            merged_draws += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
            assert(before.get_data() == after.get_data(), "Tree surface batching changed rendered pixels for variant %s LOD %s" % [variant, lod])
    assert(merged_draws < original_draws, "Merging tree surfaces did not reduce rendered draw calls")
    print("PASS pixel-identical merged tree rendering for all 48 variants/LODs; draw calls ", original_draws, " -> ", merged_draws)
    quit()

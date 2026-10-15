extends SceneTree
func _initialize(): run.call_deferred()

func compare_mesh(a: ArrayMesh, b: ArrayMesh) -> void:
    assert(a.resource_name == b.resource_name)
    assert(a.get_surface_count() == b.get_surface_count())
    for surface: int in range(a.get_surface_count()):
        assert(a.surface_get_arrays(surface) == b.surface_get_arrays(surface), "Baked geometry differs from procedural source; regenerate the asset")
        var actual: BaseMaterial3D = a.surface_get_material(surface)
        var expected: BaseMaterial3D = b.surface_get_material(surface)
        for property: Dictionary in expected.get_property_list():
            if property.usage & PROPERTY_USAGE_STORAGE and not property.name in ["resource_path", "resource_name", "resource_local_to_scene"]:
                assert(actual.get(property.name) == expected.get(property.name), "Baked material differs from procedural source")

func run() -> void:
    var started: int = Time.get_ticks_usec()
    var cached := WorldDecorationMeshLibrary.new()
    var cached_ms: float = (Time.get_ticks_usec() - started) / 1000.0
    started = Time.get_ticks_usec()
    var generated := WorldDecorationMeshLibrary.new(false, false)
    var generated_ms: float = (Time.get_ticks_usec() - started) / 1000.0
    for level: int in range(WorldDecorationMeshLibrary.LOD_COUNT):
        for variant: int in range(TreeGeometry.VARIANT_COUNT): compare_mesh(cached.get_tree_mesh(level, variant), generated.get_tree_mesh(level, variant))
        for variant: int in range(WorldDecorationMeshLibrary.BOULDER_VARIANT_COUNT): compare_mesh(cached.get_boulder_mesh(variant, level), generated.get_boulder_mesh(variant, level))
    for variant: int in range(TreeGeometry.VARIANT_COUNT):
        var actual: Array = cached.get_tree_collision_parts(variant)
        var expected: Array = generated.get_tree_collision_parts(variant)
        assert(actual.size() == expected.size())
        for index: int in range(actual.size()):
            assert(actual[index].transform == expected[index].transform)
            assert(actual[index].shape.radius == expected[index].shape.radius)
            assert(actual[index].shape.height == expected[index].shape.height)
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    var incremental := WorldDecorationMeshLibrary.new(true)
    await incremental.initialize_incremental(scheduler)
    assert(incremental.get_tree_variant_count() == TreeGeometry.VARIANT_COUNT)
    compare_mesh(incremental.get_tree_mesh(0), generated.get_tree_mesh(0))
    scheduler.queue_free()
    await process_frame
    print("PASS baked/procedural geometry, materials, all LODs, collision parity and threaded initialization; cached_ms=", cached_ms, " generated_ms=", generated_ms)
    quit()

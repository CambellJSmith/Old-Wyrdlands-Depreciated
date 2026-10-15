extends SceneTree

func _initialize() -> void: run.call_deferred()

func run() -> void:
    var scope := Node3D.new()
    root.add_child(scope)
    var transitions := WorldVisualTransition.new()
    scope.add_child(transitions)
    transitions.initialize(scope)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.2, 0.5, 0.8)
    var mesh := BoxMesh.new()
    mesh.material = material
    var node := MeshInstance3D.new()
    node.mesh = mesh
    scope.add_child(node)
    await process_frame
    assert(transitions._active.size() == 1)
    var temporary: BaseMaterial3D = node.get_surface_override_material(0)
    assert(temporary != material)
    assert(temporary.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER)
    assert(material.albedo_color.a == 1.0, "Shared source material was changed")
    transitions._process(1.0)
    assert(node.get_surface_override_material(0) == null)
    assert(transitions._active.is_empty())
    var data := MultiMesh.new()
    data.transform_format = MultiMesh.TRANSFORM_3D
    data.mesh = mesh
    data.instance_count = 1
    data.set_instance_transform(0, Transform3D.IDENTITY)
    var batch := MultiMeshInstance3D.new()
    batch.multimesh = data
    var buffer: PackedFloat32Array = data.buffer
    scope.add_child(batch)
    await process_frame
    assert(data.buffer == buffer, "Reveal rewrote an instance buffer")
    assert(mesh.material == material)
    transitions._process(1.0)
    assert(data.mesh == mesh, "Reveal failed to restore the shared mesh")
    transitions.retain_lod_visuals(scope)
    assert(transitions._active.size() == 1)
    transitions.reveal_lod_visuals(scope)
    assert(transitions._active.size() == 2)
    transitions._process(2.0)
    await process_frame
    assert(scope.get_child_count() == 3, "Outgoing LOD visual was retained")
    transitions.reveal(weakref(batch))
    batch.queue_free()
    node.queue_free()
    await process_frame
    transitions._process(0.1)
    assert(transitions._active.is_empty())
    scope.queue_free()
    await process_frame
    assert(WorldVisualTransition.instance == null)
    print("PASS shared material isolation, reveal restoration, unchanged buffers, LOD cleanup and teardown")
    quit()

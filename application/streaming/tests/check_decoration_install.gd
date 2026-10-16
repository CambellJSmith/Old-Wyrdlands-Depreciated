extends SceneTree
func _initialize() -> void: run.call_deferred()
func wait_for(check: Callable) -> void:
    var deadline: int = Time.get_ticks_msec() + 5000
    while not check.call() and Time.get_ticks_msec() < deadline: await process_frame
    assert(check.call(), "Decoration installation timed out")
func run() -> void:
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    var terrain := InfiniteTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    var stream := WorldDecorationStreamer.new()
    root.add_child(stream)
    stream.set_process(false)
    stream._terrain = terrain
    stream._mesh_library = WorldDecorationMeshLibrary.new()
    stream._current_chunk_coordinate = Vector2i.ZERO
    var rows: Array = [{"kind": 0, "variant": 0, "transform": Transform3D(Basis.IDENTITY, Vector3(20, 0, 20))}]
    for i: int in range(29): rows.append({"kind": 0, "variant": 0, "transform": Transform3D(Basis.IDENTITY, Vector3(30 + i * 10, 0, 20))})
    var near := Vector2i(1, 0)
    stream._desired_chunks[near] = true
    stream._building[near] = true
    stream._install_worker_decorations(near, rows, scheduler)
    await wait_for(func(): return stream._chunks.has(near))
    assert(not stream._chunks[near]._collision_active and stream._collision_pending.has(near), "Neighbour visuals and collision ran in one operation")
    stream._apply_pending_collisions()
    await wait_for(func(): return stream._chunks[near]._collision_active)
    assert(not stream._chunks[near]._collision_shape_owners.is_empty())
    var first_frame: int = Engine.get_process_frames()
    assert(not stream._chunks[near]._collision_ready, "Neighbour collision was installed all at once")
    await wait_for(func(): return stream._chunks[near]._collision_ready)
    assert(Engine.get_process_frames() - first_frame >= 2)
    stream._current_chunk_coordinate = Vector2i(5, 5)
    stream._refresh_collision_states()
    stream._apply_pending_collisions()
    await wait_for(func(): return not stream._chunks[near]._collision_active)
    stream._current_chunk_coordinate = near
    stream._refresh_collision_states()
    assert(stream._chunks[near]._collision_active, "Entering a rendered chunk did not activate physics immediately")
    # A completed worker result must not install after travel removed its demand.
    var stale := Vector2i(9, 9)
    stream._desired_chunks[stale] = true
    stream._building[stale] = true
    stream._install_worker_decorations(stale, rows, scheduler)
    stream._desired_chunks.erase(stale)
    await wait_for(func(): return not stream._building.has(stale))
    assert(not stream._chunks.has(stale))
    stream.queue_free()
    terrain.queue_free()
    scheduler.queue_free()
    await process_frame
    print("PASS separate visual/collision operations, real tree physics, immediate entry activation and stale worker cancellation")
    quit()

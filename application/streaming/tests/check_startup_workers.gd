extends SceneTree
class WorkerTerrain extends SeamlessInfiniteTerrain:
    var synchronous_builds: int = 0
    func _profile__build_chunk(_cell: Vector2i) -> void: synchronous_builds += 1
func _initialize(): run.call_deferred()
func initialise(terrain: InfiniteTerrain, player: Node3D, output: Array):
    await terrain.initialize_incremental(player, player)
    output.append(true)
func run() -> void:
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    var terrain := WorkerTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    var player := Node3D.new()
    root.add_child(player)
    player.set_physics_process(false)
    scheduler.set_loading(terrain, true)
    var complete: Array = []
    initialise(terrain, player, complete)
    assert(complete.is_empty(), "Startup blocked synchronously")
    var deadline := Time.get_ticks_msec() + 10000
    while complete.is_empty() and Time.get_ticks_msec() < deadline:
        assert(not player.is_physics_processing())
        await process_frame
    assert(not complete.is_empty() and terrain._chunks.size() == 9 and terrain.synchronous_builds == 0)
    assert(not terrain._initializing_collision)
    for chunk: TerrainChunk in terrain._chunks.values(): assert(chunk._collision_active and chunk._collision_shape.shape != null)
    terrain.queue_free()
    player.queue_free()
    scheduler.queue_free()
    await process_frame
    print("PASS asynchronous startup, all nine exact collision chunks before return, player hold and no synchronous terrain builds")
    quit()

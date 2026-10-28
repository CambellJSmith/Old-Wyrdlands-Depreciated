extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    await process_frame
    var music := root.get_node("Music")
    # Use a fresh unsaved session and disable automatic writes for this smoke test.
    MenuSettings.autosave_enabled = false
    SaveSystem.requested_new_game = true
    SaveSystem.requested_folder = "user://music-smoke-test"
    var game: Node = load("res://application/game/game.tscn").instantiate()
    root.add_child(game)
    current_scene = game
    var player: Node = game.get_node("DynamicEntities/Player")
    var deadline: int = Time.get_ticks_msec() + 60000
    while not player.is_physics_processing() and Time.get_ticks_msec() < deadline:
        await process_frame
    await create_timer(4.0).timeout
    var snapshot: Dictionary = music._snapshot()
    if not snapshot.get("playing", false) or snapshot.get("landmark", "") != "graveyard" or music.current_track != "graveyard":
        push_error("Starting graveyard music mismatch: %s / %s" % [snapshot, music.current_track])
        quit(1)
        return
    var original_position: Vector3 = player.global_position
    var terrain: Node = game.get_node("World/Terrain")
    player.set_physics_process(false)
    for cell: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1)]:
        var definition: Dictionary = BiomeProfile.region(cell)
        var centre: Vector2 = definition.centre
        player.global_position = terrain.world_to_local_position(Vector3(centre.x, 400.0, centre.y))
        var area: Dictionary = music._snapshot()
        var expected: String = ["wilderness", "ice", "river", "volcanic"][int(definition.kind)]
        if area.get("biome", "") != expected:
            push_error("Live biome mismatch: %s / %s" % [area, expected])
            quit(1)
            return
    player.global_position = original_position
    player.set_physics_process(true)
    player.get_health_state().apply_damage(1.0)
    await create_timer(0.8).timeout
    if music.current_track != "combat":
        push_error("Live player damage did not select combat music")
        quit(1)
        return
    player.get_health_state().set_health(0.0)
    await create_timer(0.8).timeout
    if music.current_track != "death":
        push_error("Live player death did not select death music")
        quit(1)
        return
    print("MUSIC_WORLD_PASSED: starting graveyard, three biomes, damage -> combat -> death")
    music.set_process(false)
    game.queue_free()
    await process_frame
    await process_frame
    quit()

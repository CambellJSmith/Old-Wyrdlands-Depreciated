extends SceneTree
const Fixtures = preload("res://actors/npcs/encounters/tests/check_radiant_events.gd")

func _initialize() -> void: run.call_deferred()

func run() -> void:
    assert(load("res://application/game/game.tscn") != null)
    LootSession.records.clear()
    var game := Node3D.new()
    root.add_child(game)
    var world := Node3D.new()
    world.name = "World"
    game.add_child(world)
    var terrain := Fixtures.FlatTerrain.new()
    terrain.name = "Terrain"
    world.add_child(terrain)
    terrain.set_process(false)
    terrain.set_physics_process(false)
    var floor_body := StaticBody3D.new()
    var floor_collision := CollisionShape3D.new()
    var floor_shape := BoxShape3D.new()
    floor_shape.size = Vector3(1024,1,1024)
    floor_collision.shape = floor_shape
    floor_body.position = Vector3(128,-0.5,128)
    floor_body.add_child(floor_collision)
    game.add_child(floor_body)
    var dynamic := Node3D.new()
    dynamic.name = "DynamicEntities"
    game.add_child(dynamic)
    var player: FirstPersonPlayer = load("res://actors/player/first_person_player.tscn").instantiate()
    player.name = "Player"
    dynamic.add_child(player)
    player.initialize_environment(terrain)
    var dialogue: DialogueInteraction = load("res://application/ui/dialogue/dialogue_interaction.tscn").instantiate()
    dialogue.set_script(Fixtures.HeadlessDialogue)
    game.add_child(dialogue)
    var story := LocketStory.new()
    story.name = "LocketStory"
    game.add_child(story)
    var temple := Node3D.new()
    temple.position = Vector3(128,0,128)
    temple.rotation.y = 0.37
    world.add_child(temple)
    var definition := {"id":"cambell_temple:test","position":Vector2(128,128),"yaw":0.37,"seed":42}
    var watch := CambellTempleGuardWatch.new()
    watch.configure(terrain,player,story,dialogue,definition)
    temple.add_child(watch)
    var approach := watch.world_point(Vector2(0,54))
    player.global_position = Vector3(approach.x,0.1,approach.y)
    var deadline := Time.get_ticks_msec()+15000
    while not dialogue.is_dialogue_open() and Time.get_ticks_msec()<deadline: await physics_frame
    assert(watch.guards.size() == 2,"Each temple needs two shadow ninjas")
    assert(dialogue.is_dialogue_open(),"Nearby guards did not approach and speak automatically")
    var speaker := dialogue.get_speaker() as TempleShadowNinja
    assert(speaker != null and speaker.model_index == 12 and speaker.get_dialogue_title() == "Shadow Ninja")
    assert(dialogue._opening_line == TempleShadowNinja.WARNING and dialogue._opening_line.contains("not allowed"))
    assert(speaker.global_position.distance_to(player.global_position) <= CambellTempleGuardWatch.TALK_RADIUS+0.1)
    assert(watch.on_guard_ground(Vector2(speaker.world_position.x,speaker.world_position.z)))
    assert(not speaker.can_adventure_with_player(player),"Temple guard could abandon its post as a companion")
    assert(speaker.health != null and not speaker.is_in_combat(),"Warning unexpectedly started combat")
    assert(watch.global_position.is_zero_approx(),"Temple rotation/translation was applied twice to guard coordinates")
    var identities: Array[String] = []
    for guard in watch.guards: identities.append(guard.get_social_record().npc_id)
    assert(identities[0] != identities[1])
    dialogue.close_dialogue()
    for i in range(30): await physics_frame
    assert(not dialogue.is_dialogue_open(),"Guard repeated the warning during the same visit")
    # Reset after leaving the grounds; another menu must retain input ownership.
    var away := watch.world_point(Vector2(0,100))
    player.global_position = Vector3(away.x,0.1,away.y)
    watch._tick()
    assert(not watch._warned)
    player.set_gameplay_input_enabled(false)
    player.global_position = speaker.global_position+Vector3(0,0,2.0)
    watch._tick()
    assert(not dialogue.is_dialogue_open(),"Guard interrupted another input owner")
    player.set_gameplay_input_enabled(true)
    watch.set_process(false)
    var wall := StaticBody3D.new()
    var wall_collision := CollisionShape3D.new()
    var wall_shape := BoxShape3D.new()
    wall_shape.size = Vector3(8,4,0.5)
    wall_collision.shape = wall_shape
    wall.add_child(wall_collision)
    wall.position = speaker.global_position+Vector3(0,1,1)
    game.add_child(wall)
    await physics_frame
    await physics_frame
    watch._tick()
    assert(not dialogue.is_dialogue_open(),"Guard spoke through an occluding wall")
    wall.queue_free()
    await physics_frame
    # Permission changes the warning, releases an active warning, and retires pursuit.
    assert(dialogue.open_dialogue(speaker))
    story.progress.royal.stage = RoyalPermissionState.Stage.PERMITTED
    story.temple_permission_changed.emit(true)
    assert(not dialogue.is_dialogue_open() and watch.has_permission())
    assert(dialogue.open_dialogue(speaker))
    assert(dialogue._opening_line == TempleShadowNinja.WELCOME)
    dialogue.close_dialogue()
    watch._tick()
    assert(not dialogue.is_dialogue_open(),"Permitted player was stopped again")
    player.set_physics_process(false)
    watch._tick()
    for guard in watch.guards: assert(not guard.is_physics_processing(),"Guard remained active during interior/loading ownership")
    player.set_physics_process(true)
    watch._tick()
    # Death and unloading retain ordinary NPC persistence and release conversation.
    var dead_slot: int = watch.guards.find(speaker)
    speaker.health.apply_damage(100000.0)
    assert(speaker.health.is_dead() and not speaker.can_talk())
    var other := watch.guards[0] if watch.guards[1] == speaker else watch.guards[1]
    player.global_position = other.global_position+Vector3(0,0,2.0)
    assert(dialogue.open_dialogue(other))
    temple.queue_free()
    await process_frame
    dialogue._process(0.2)
    assert(not dialogue.is_dialogue_open() and player._gameplay_input_enabled)
    var reloaded := Node3D.new()
    world.add_child(reloaded)
    var restored := CambellTempleGuardWatch.new()
    restored.configure(terrain,player,story,dialogue,definition)
    reloaded.add_child(restored)
    restored.set_process(false)
    restored._tick()
    restored._tick()
    assert(restored.guards.size() == 2)
    for i in range(2):
        assert(restored.guards[i].get_social_record().npc_id == identities[i],"Guard identity changed on reload")
    assert(restored.guards[dead_slot].health.is_dead(),"Dead guard respawned alive")
    game.queue_free()
    await process_frame
    print("PASS two persistent shadow ninjas, physical approach, automatic warning, modal ownership, no warning spam, permission, non-recruitment, death and unload/reload")
    quit()

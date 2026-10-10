extends SceneTree # Exercise exploration boundaries through the model and actual game composition.
const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve integrated gameplay dependencies before tests.
var _folder: String = "user://map-test-" + str(Time.get_ticks_usec()) # Isolate persistent fixture state from real saves.

func _initialize() -> void: # Start the asynchronous regression after the tree exists.
    run.call_deferred() # Permit game ready callbacks and physics synchronization.

func run() -> void: # Verify unknown terrain stays unknown across hints, jumps, rebases and persistence.
    var record: ExplorationRecord = ExplorationRecord.new() # Exercise sparse observations independently from procedural terrain.
    var origin: Vector2 = Vector2(-0.1, -128.1) # Cross negative pixel and tile boundaries deliberately.
    var destination: Vector2 = Vector2(800.0, 900.0) # Supply remote destination knowledge independently.
    assert(record.add_marker("quest", "Lost Tower", destination)) # Accept external hints without requiring terrain.
    assert(record.snapshot().tiles.is_empty() and not record.has_visited(destination)) # Require markers to reveal no geography at all.
    assert(record.record_visit(origin, Color(0.4, 0.5, 0.6))) # Record the actual occupied negative footprint.
    assert(record.has_visited(origin) and not record.has_visited(origin + Vector2(4.0, 0.0))) # Reject radius-based discovery of adjacent ground.
    assert(ExplorationRecord.tile_at(ExplorationRecord.cell_at(origin)) == Vector2i(-1, -2)) # Preserve floor semantics in negative tiles.
    record.record_visit(destination, Color(0.3, 0.4, 0.5)) # Simulate an instantaneous jump by observing endpoints only.
    assert(not record.has_visited(origin.lerp(destination, 0.5))) # Never draw an explored corridor between teleport endpoints.
    var frozen: Dictionary = record.snapshot() # Detach the state before mutation and serialization.
    record.remove_marker("quest") # Mutate live destination knowledge after freezing.
    assert(frozen.markers.has("quest")) # Ensure background saves do not share live marker containers.
    var roundtrip: Variant = SaveCodec.decode(JSON.parse_string(JSON.stringify(SaveCodec.encode(frozen)))) # Exercise the actual numeric JSON representation.
    assert(ExplorationRecord.valid_snapshot(roundtrip)) # Accept lossless JSON colour and pixel indices.
    var restored: ExplorationRecord = ExplorationRecord.new() # Build a new session from stored observations.
    restored.restore(roundtrip) # Restore without querying or expanding terrain.
    assert(restored.has_visited(origin) and restored.has_visited(destination)) # Preserve observations across all quadrants.
    assert(not restored.has_visited(origin.lerp(destination, 0.5))) # Preserve unexplored gaps after loading.
    assert(restored.get_markers().has("quest")) # Retain independently supplied destination icons.
    var malformed: Dictionary = frozen.duplicate(true) # Corrupt a detached exploration payload.
    malformed.tiles[Vector2i.ZERO] = {-1: 4294967295} # Introduce an out-of-tile observation index.
    assert(not ExplorationRecord.valid_snapshot(malformed)) # Reject invalid map state before save installation.
    restored.restore({}) # Simulate a legacy save with no exploration component.
    assert(restored.snapshot().tiles.is_empty() and restored.get_markers().is_empty()) # Never infer historical visits from unrelated saved facts.
    var game: Node3D = GAME.instantiate() # Verify the actual game-owned tracker and native screen.
    var saves: SaveSystem = game.get_node("SaveSystem") # Resolve persistence before the game enters its ready pass.
    saves.folder = _folder # Keep production save logic in an isolated folder.
    root.add_child(game) # Execute the real composed startup.
    while not saves.ready_to_save: await physics_frame # Wait until safe exterior observation is authorized.
    await physics_frame # Allow the tracker to observe the actual initial footprint.
    var tracker: ExplorationTracker = game.get_node("ExplorationMap") # Resolve the production map service.
    var player: FirstPersonPlayer = game.get_node("DynamicEntities/Player") # Resolve the actual positioned player.
    var terrain: InfiniteTerrain = game.get_node("World/Terrain") # Resolve actual floating-origin conversion and samples.
    tracker._physics_process(1.0) # Complete a bounded production observation pass.
    var point: Vector2 = tracker.player_point # Retain the legitimate initial exterior coordinate.
    assert(tracker.record.has_visited(point)) # Require real startup to record only after spawn placement.
    var inventory: PlayerInventory = player.get_node("PlayerInventory") # Verify the preceding starting-inventory requirement remains intact.
    assert(inventory.get_stack_count() == 1 and inventory.get_stack_at(0).get_item_id() == &"mysterious_locket") # Preserve the locket-only new-game inventory.
    var hint: Vector2 = point + Vector2(5000, 5000) # Choose a destination beyond streamed nearby terrain.
    var before: Dictionary = tracker.record.snapshot().tiles # Freeze visits before adding a remote marker.
    tracker.add_marker("radiant:test", "Distant Ruin", hint, "hint") # Exercise the public hint integration API.
    assert(tracker.record.snapshot().tiles == before and not tracker.record.has_visited(hint)) # Require public markers to have no reveal side effects.
    var offset: Vector2 = terrain._world_origin_offset # Preserve the actual origin state.
    terrain._world_origin_offset += Vector2(256, -256) # Simulate a production-scale origin rebase.
    player.global_position -= Vector3(256, 0, -256) # Preserve the player's physical absolute world location.
    tracker._physics_process(1.0) # Observe through the real coordinate conversion after rebasing.
    assert(tracker.player_point.distance_to(point) < 0.01 and tracker.record.snapshot().tiles == before) # Reject phantom movement or reveals during origin rebasing.
    terrain._world_origin_offset = offset # Restore terrain coordinates before continuing world tests.
    player.global_position += Vector3(256, 0, -256) # Restore the matching local player coordinate.
    var room: Node3D = Node3D.new() # Represent an isolated building interior.
    game.add_child(room) # Keep the temporary room's instance valid during the guard test.
    game.get_node("BuildingInteriors").set("_active_room", room) # Exercise the production interior coordinate guard.
    var exterior_position: Vector3 = player.global_position # Preserve the player's legitimate exterior transform.
    player.global_position = Vector3(0, 1000, 0) # Represent the actual independent building-space origin.
    tracker._physics_process(1.0) # Attempt observation while the production interior guard is active.
    assert(not tracker.exterior_active and tracker.record.snapshot().tiles == before) # Reject interior geography mapped onto exterior coordinates.
    game.get_node("BuildingInteriors").set("_active_room", null) # Return to exterior scope.
    room.free() # Release the temporary isolated-space fixture.
    player.global_position = exterior_position # Restore the actual exterior player transform.
    tracker._physics_process(1.0) # Resume exterior observation after leaving the room.
    var cities: CityTravel = game.get_node("CityTravel") # Exercise the independent city-space guard.
    var city: CitySpace = CitySpace.new() # Keep an isolated city fixture without triggering geometry generation.
    cities.active = city # Represent the actual active-city discriminator.
    tracker._physics_process(1.0) # Attempt observation in city-local coordinate scope.
    assert(not tracker.exterior_active and tracker.record.snapshot().tiles == before) # Reject city geometry projected onto the exterior map.
    cities.active = null # Restore exterior coordinate scope.
    city.free() # Release the isolated city fixture.
    var dungeon: ProceduralDungeonWorld = ProceduralDungeonWorld.new() # Represent an isolated cave coordinate space.
    game.get_node("DungeonSystem").set("_active_dungeon", dungeon) # Exercise the production cave discriminator.
    tracker._physics_process(1.0) # Attempt observation while cave coordinates are active.
    assert(not tracker.exterior_active and tracker.record.snapshot().tiles == before) # Reject cave geography on the exterior map.
    game.get_node("DungeonSystem").set("_active_dungeon", null) # Restore exterior coordinate scope.
    dungeon.free() # Release the detached cave fixture.
    tracker._physics_process(1.0) # Resume actual exterior tracking.
    player.global_position = exterior_position + Vector3(1000, 0, 0) # Simulate an actual instantaneous exterior travel arrival.
    tracker._physics_process(1.0) # Record the actual arrival footprint through production tracking.
    assert(tracker.record.has_visited(point + Vector2(1000, 0)) and not tracker.record.has_visited(point + Vector2(500, 0))) # Reject explored route interpolation in the live tracker.
    player.global_position = exterior_position # Return to the original exterior footprint.
    tracker._physics_process(1.0) # Restore the real exterior arrow before UI and persistence checks.
    var screen: ExplorationMapScreen = game.get_node("MapScreen") # Resolve the scene-authored native overlay.
    screen.set_open(true) # Exercise map input ownership through its public API.
    await process_frame # Allow container layout and retained drawing commands to execute.
    assert(screen.visible and screen.is_open() and not player._gameplay_input_enabled) # Require map visibility and exclusive player input suspension.
    var canvas: ExplorationMapCanvas = screen.get_node("Panel/Margin/Layout/MapCanvas") # Resolve the authored map viewport.
    assert(canvas.size.x > 0 and canvas.size.y > 0) # Require a correctly laid-out usable native map view.
    var visits: Dictionary = tracker.record.snapshot().tiles # Freeze knowledge before view-only navigation.
    canvas.change_zoom(0.8) # Exercise view scaling independently from observation.
    canvas.pan(Vector2.ONE, 1.0) # Exercise distant view navigation.
    assert(tracker.record.snapshot().tiles == visits) # Require map navigation to reveal no additional geography.
    var close_action: InputEventAction = InputEventAction.new() # Exercise the authored map action without headless mouse-capture support.
    close_action.action = "Button_Select" # Use the real controller and keyboard map action.
    close_action.pressed = true # Represent an explicit fresh close press.
    screen._unhandled_input(close_action) # Exercise production input routing while the map owns interaction.
    assert(player._gameplay_input_enabled and not screen.is_open()) # Restore gameplay controls after closing.
    assert(saves.save_slot()) # Serialize map knowledge through the full validated save worker path.
    var saved: Dictionary = saves.read_slot("current") # Decode and semantically verify installed game state.
    assert(saved.exploration.markers.has("radiant:test")) # Persist external destination knowledge.
    assert(ExplorationRecord.valid_snapshot(saved.exploration)) # Require valid observations in the full save envelope.
    var expected: Dictionary = tracker.snapshot() # Retain exact saved knowledge for a new game instance.
    game.free() # Tear down the preceding gameplay session.
    game = GAME.instantiate() # Construct a real new scene from the installed save.
    saves = game.get_node("SaveSystem") # Resolve the new session's save reader.
    saves.folder = _folder # Load the isolated persisted game.
    root.add_child(game) # Execute the real save restoration lifecycle.
    while not saves.ready_to_save: await physics_frame # Wait for restored scene initialization.
    tracker = game.get_node("ExplorationMap") # Resolve the fresh session's map service.
    assert(tracker.snapshot() == expected) # Restore exactly the saved map before any new movement.
    assert(not tracker.record.has_visited(hint)) # Keep the hinted destination unexplored after reloading.
    game.free() # Release all integrated fixture nodes and workers.
    print("PASS visited footprints, negative tiles, independent hints, teleport gaps, JSON persistence, rebasing, interior guards, native map layout and full save restoration") # Report the verified exploration boundaries.
    quit() # Finish the headless regression successfully.

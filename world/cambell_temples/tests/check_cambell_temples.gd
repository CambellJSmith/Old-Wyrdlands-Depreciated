extends SceneTree # Verifies Cambell temple POIs through the production game, terrain, story and exploration services.

func _initialize() -> void: # Starts verification after the scene tree becomes available.
    _run.call_deferred() # Runs asynchronous checks outside initialization.

func _run() -> void: # Exercises deterministic placement, monument composition and main-quest discovery in the real scene.
    var scene: PackedScene = load("res://application/game/game.tscn") # Loads the production game composition including the temple streamer.
    assert(scene != null, "Game scene must load") # Rejects broken scene or script integration.
    var game: Node3D = scene.instantiate() # Creates a fresh production game fixture.
    root.add_child(game) # Starts normal terrain, save and player initialization.
    var player: FirstPersonPlayer = game.get_node("DynamicEntities/Player") # Resolves the production player capsule.
    var terrain: InfiniteTerrain = game.get_node("World/Terrain") # Resolves authoritative world terrain and origin conversion.
    var streamer: CambellTempleStreamer = game.get_node("World/CambellTemples") # Resolves the composed temple streaming service.
    var story: LocketStory = game.get_node("LocketStory") # Resolves the existing main-quest service receiving temple discovery.
    var exploration: ExplorationTracker = game.get_node("ExplorationMap") # Resolves persistent map-marker storage.
    var deadline: int = Time.get_ticks_msec() + 20000 # Bounds actual production startup.
    while not game.get_node("SaveSystem").ready_to_save and Time.get_ticks_msec() < deadline: await physics_frame # Waits for collision-safe startup to complete.
    assert(game.get_node("SaveSystem").ready_to_save, "New-game startup must complete") # Rejects stalled production composition.
    player.set_physics_process(false) # Holds the player still while deterministic world checks run.
    streamer.set_process(false) # Prevents ordinary streaming from mutating the focused test collection.
    var sampler: CambellTempleSampler = CambellTempleSampler.for_terrain(terrain) # Reads the same shared temple plans used by clearing systems.
    var accepted_cell: Vector2i = Vector2i.ZERO # Retains one real accepted temple province for parity checks.
    var definition: Dictionary = {} # Retains its complete deterministic temple plan.
    for z: int in range(-3, 4): # Searches a bounded nearby set of broad temple provinces.
        for x: int in range(-3, 4): # Visits each deterministic province in the search window.
            var cell: Vector2i = Vector2i(x, z) # Resolves one absolute temple ownership cell.
            var sample: Dictionary = sampler.sample_cell(cell) # Reads its accepted or empty deterministic result.
            assert(sample == CambellTempleSampler.new(terrain).sample_cell(cell), "Independent temple samplers must agree") # Verifies regeneration after private-cache loss.
            if not sample.is_empty(): # Retains the first usable real temple site.
                accepted_cell = cell # Preserves its stable ownership identity.
                definition = sample # Preserves complete position, heading and appearance facts.
                break # Stops the inner search once a temple exists.
        if not definition.is_empty(): break # Stops the outer search once a temple exists.
    assert(not definition.is_empty(), "World generation must produce Cambell temple shrines") # Rejects placement rules that make the feature unreachable.
    var guarded: Node3D = streamer._install(definition)
    var watch := guarded.get_node("Shadow Ninja Watch") as CambellTempleGuardWatch
    assert(watch != null and watch.top_level and watch._dialogue == game.get_node("Dialogue Interaction"), "Streamed temples must compose their guard watch and shared dialogue")
    guarded.queue_free()
    await process_frame
    assert(String(definition["id"]) == "cambell_temple:%d:%d" % [accepted_cell.x, accepted_cell.y], "Temple identity must derive from its stable world province") # Keeps quest save identity independent from scene instances.
    assert(sampler.is_clearing(definition["position"]), "Temple sampler must reserve the complete monument grounds") # Verifies direct temple reservation.
    assert(GraveyardSampler.for_terrain(terrain).is_clearing(definition["position"]), "Shared landmark clearing facade must protect temples from scenery") # Verifies existing vegetation/decorations automatically respect temples.
    assert(not GraveyardSampler.for_terrain(terrain).is_graveyard_clearing(definition["position"]), "Accepted Cambell temples must not overlap graveyards") # Verifies nonrecursive landmark separation.
    var scheduler: GenerationScheduler = game.get_node("GenerationScheduler") # Reuses the production cooperative generation budget.
    scheduler.active_owner = game # Associates focused parity work with the active fixture.
    var incremental: Dictionary = await CambellTempleSampler.new(terrain).sample_cell_incremental(accepted_cell, scheduler) # Exercises the yielded placement path independently.
    assert(incremental == definition, "Incremental and synchronous temple placement must agree") # Verifies matching candidate order and random consumption.
    var temple: Node3D = CambellTempleGeometry.new().build(sampler, definition) # Builds the accepted monument using production geometry.
    assert(temple is StaticBody3D, "Temple architecture must have one static collision owner") # Verifies compact physical composition.
    assert(temple.name == "Temple Of Cambell", "Temple root must use the readable authored POI name") # Verifies scene and map naming.
    assert(String(temple.get_meta("temple_id")) == String(definition["id"]), "Temple geometry must expose its stable quest identity") # Verifies discovery metadata.
    assert(String(temple.get_meta("poi_title")) == "Temple Of Cambell", "Temple geometry must expose its map title") # Verifies exploration metadata.
    assert(temple.get_child_count() == 4 and temple.get_child(0) is MeshInstance3D and temple.get_child(1) is CollisionShape3D, "Temple must retain batched architecture and a separate removable door barricade") # Protects the low-node-count composition.
    var podium: TemplePodium = temple.get_node("Temple Podium") as TemplePodium
    assert(podium.temple_id == String(definition["id"]) and podium.position == Vector3(0, CambellTempleGeometry.SANCTUM_TOP, 0), "Every temple needs an interactable central podium")
    var visual: MeshInstance3D = temple.get_child(0) as MeshInstance3D # Reads the single temple render batch.
    var collision: CollisionShape3D = temple.get_child(1) as CollisionShape3D # Reads the single temple collision batch.
    assert(visual.mesh != null and visual.mesh.get_surface_count() == 1, "Temple must render as one material surface") # Protects draw-call count.
    assert(visual.mesh.get_faces().size() > 300, "Temple must contain substantial monumental architecture") # Rejects accidental placeholder or empty geometry.
    assert(collision.shape != null, "Temple stairs, floors, columns and shrine must be physically solid") # Verifies static collision generation.
    temple.position = terrain.world_to_local_position(temple.get_meta("world_position")) # Places the monument at its authoritative local coordinate.
    temple.rotation.y = float(definition["yaw"]) # Applies the deterministic heading exactly like live streaming.
    if streamer._cells.has(accepted_cell) and is_instance_valid(streamer._cells[accepted_cell]): streamer._cells[accepted_cell].queue_free() # Removes any ordinary streamed copy of the checked province.
    streamer._cells[accepted_cell] = temple # Publishes the test monument through the same collection used by compass and discovery.
    streamer.add_child(temple) # Registers the actual mesh and collision in the production world.
    await physics_frame # Allows static collision resources to enter the active physics space.
    var boards: StaticBody3D = temple.get_node("Royal Door Boards") as StaticBody3D
    assert(_door_blocked(temple, player), "The barricade must stop a player-sized capsule")
    assert(boards.visible and not (boards.get_node("Boards Collision") as CollisionShape3D).disabled)
    assert(_door_hit(temple, player).get("collider") == boards, "Wooden boards must physically block the doorway before permission")
    var compass: WorldCompass = game.get_node("WorldCompass") # Resolves the existing heading guidance UI.
    var compass_points: Array[Dictionary] = [] # Collects only nearby temple compass entries.
    compass._collect_cells(streamer, "_cells", "temple", "◆", definition["position"] + Vector2(80.0, 0.0), compass_points) # Queries the temple from outside its immediate discovery threshold.
    assert(compass_points.any(func(point: Dictionary) -> bool: return point["kind"] == "temple" and point["icon"] == "◆"), "Cambell temples must appear as dedicated compass POIs") # Verifies navigation integration.
    for identity: String in ["resident:a", "resident:b", "resident:c"]: story.progress.meet_resident(identity) # Advances only the scene-independent story prerequisites.
    assert(story.progress.ask_resident("resident:c")) # Reaches the wizard-referral stage through the real progression API.
    assert(story.progress.reveal()) # Simulates the completed wizard revelation before temple discovery.
    assert(story.progress.stage == LocketStoryState.Stage.REVEALED, "Wizard revelation must precede temple discovery") # Protects story ordering.
    streamer._check_discoveries(definition["position"]) # Simulates the player entering the accepted temple grounds through the production discovery path.
    assert(story.progress.stage == LocketStoryState.Stage.REVEALED, "Seeing a protected temple cannot bypass royal permission")
    assert(story.progress.royal.refuse("npc:city_king:11:900001", Vector2i.ZERO, 3, Vector3.ZERO, 0))
    assert(story.progress.royal.alert() and story.progress.royal.defend())
    for index: int in range(RoyalPermissionState.ZOMBIES): assert(story.progress.royal.mark_dead(index))
    assert(story.progress.royal.request_report() and story.progress.royal.permit("npc:city_king:11:900001"))
    var before_permission: Dictionary = story.snapshot()
    before_permission.royal.stage = RoyalPermissionState.Stage.REPORT_REQUESTED
    story.on_royal_permission_granted()
    await physics_frame
    await physics_frame
    assert(not boards.visible and (boards.get_node("Boards Collision") as CollisionShape3D).disabled)
    assert(not _door_blocked(temple, player), "Permission must allow a player-sized capsule through")
    assert(_door_hit(temple, player).is_empty(), "Permission must clear the actual doorway collision")
    var after_permission: Dictionary = story.snapshot()
    story.restore(before_permission)
    await physics_frame
    await physics_frame
    assert(boards.visible and _door_hit(temple, player).get("collider") == boards, "Loading an earlier save must restore the barricade")
    var locked_regenerated: Node3D = streamer._install(definition)
    assert((locked_regenerated.get_node("Royal Door Boards") as StaticBody3D).visible)
    assert(not (locked_regenerated.get_node("Royal Door Boards/Boards Collision") as CollisionShape3D).disabled)
    locked_regenerated.free()
    story.restore(after_permission)
    await physics_frame
    await physics_frame
    assert(not boards.visible and _door_hit(temple, player).is_empty(), "Loading permission must restore the open doorway")
    var regenerated: Node3D = streamer._install(definition)
    assert(not (regenerated.get_node("Royal Door Boards") as StaticBody3D).visible, "Newly streamed temples must respect existing permission")
    assert((regenerated.get_node("Royal Door Boards/Boards Collision") as CollisionShape3D).disabled)
    regenerated.free()
    story.reconcile_known_temples() # Preserve the discovery fact when permission is earned after an earlier visit.
    assert(story.progress.stage == LocketStoryState.Stage.TEMPLE_FOUND, "Entering a Cambell temple must continue the main quest") # Verifies scene signal wiring to the quest service.
    assert(story.progress.temple_id == String(definition["id"]), "Quest progress must retain the exact discovered temple") # Verifies save-relevant shrine identity.
    var marker: Dictionary = exploration.record.get_markers().get(String(definition["id"]), {}) # Reads the marker published through the existing map API connection.
    assert(not marker.is_empty() and marker["kind"] == "temple" and marker["title"] == "Temple Of Cambell", "Temple discovery must persist a named exploration marker") # Verifies map signal wiring and metadata.
    var restored_record: ExplorationRecord = ExplorationRecord.new() # Creates a detached persistent map model.
    restored_record.restore(exploration.record.snapshot()) # Exercises the existing exploration save format.
    assert(restored_record.get_markers().has(String(definition["id"])), "Cambell temple map discovery must survive restoration") # Verifies persistent POI knowledge.
    var restored_story: LocketStoryState = LocketStoryState.new() # Creates detached quest state for save round-trip verification.
    restored_story.restore(story.snapshot()) # Restores the exact main-quest snapshot produced after discovery.
    assert(restored_story.stage == LocketStoryState.Stage.TEMPLE_FOUND and restored_story.temple_id == String(definition["id"]), "Cambell temple quest discovery must survive restoration") # Verifies exact story continuation persistence.
    var original_local: Vector3 = temple.position # Records the current floating-origin-relative placement.
    terrain._world_origin_offset += Vector2(4096.0, -4096.0) # Simulates a long-distance floating-origin rebase.
    streamer._update_origin_positions() # Repositions retained temple roots through the production handler.
    assert(temple.position == terrain.world_to_local_position(temple.get_meta("world_position")), "Temple must rebase from stable absolute coordinates") # Verifies world-position ownership.
    terrain._world_origin_offset -= Vector2(4096.0, -4096.0) # Restores the original world-origin offset.
    streamer._update_origin_positions() # Returns retained temples to their previous local frame.
    assert(temple.position == original_local, "Temple must return losslessly after origin restoration") # Checks stable placement across repeated rebasing.
    var legacy: Dictionary = story.snapshot()
    legacy.erase("royal")
    story.restore(legacy)
    await physics_frame
    await physics_frame
    assert(story.has_temple_permission() and not boards.visible and _door_hit(temple, player).is_empty(), "Legacy completed temple saves retain open access")
    streamer._cells.erase(accepted_cell) # Releases temporary collection ownership before teardown.
    game.queue_free() # Releases the production fixture and all temple resources.
    await process_frame # Allows complete scene teardown before exiting.
    print("PASS Cambell temple shrines: deterministic placement, large batched solid architecture, shared clearings, scheduler parity, compass/map discovery, quest continuation, persistence, rebasing and solid boarded doors before royal permission") # Reports complete focused coverage.
    quit() # Completes the regression process successfully.

func _door_hit(temple: Node3D, player: FirstPersonPlayer) -> Dictionary:
    var from: Vector3 = temple.to_global(Vector3(0, CambellTempleGeometry.SANCTUM_TOP + 1.0, 18.0))
    var to: Vector3 = temple.to_global(Vector3(0, CambellTempleGeometry.SANCTUM_TOP + 1.0, 13.0))
    return player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))

func _door_blocked(temple: Node3D, player: FirstPersonPlayer) -> bool:
    var shape: CapsuleShape3D = CapsuleShape3D.new()
    shape.radius = 0.35
    shape.height = 1.8
    var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.collision_mask = 1
    query.transform = temple.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, CambellTempleGeometry.SANCTUM_TOP + 0.95, 15.6))
    return not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

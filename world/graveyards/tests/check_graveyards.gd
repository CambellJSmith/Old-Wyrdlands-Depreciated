extends SceneTree # Verifies graveyard POIs through the production game, terrain, physics, and exploration services.

func _initialize() -> void: # Starts verification after the scene tree becomes available.
    _run.call_deferred() # Runs asynchronous checks outside initialization.

func _run() -> void: # Exercises the actual new-game composition before isolated generation checks.
    var scene: PackedScene = load("res://application/game/game.tscn") # Loads the production game scene.
    assert(scene != null, "Game scene must load") # Rejects broken scene integration.
    var game: Node3D = scene.instantiate() # Creates a fresh game without a saved starting position.
    root.add_child(game) # Runs the normal startup and collision-safe player placement.
    var player: FirstPersonPlayer = game.get_node("DynamicEntities/Player") # Resolves the real player capsule.
    var terrain: InfiniteTerrain = game.get_node("World/Terrain") # Resolves production terrain.
    var streamer: GraveyardStreamer = game.get_node("World/Graveyards") # Resolves the composed cemetery service.
    for child: Node in game.get_children(): # Stops unrelated exterior streaming during the focused checks.
        if child.name not in ["World", "DynamicEntities", "GenerationScheduler", "ExplorationMap"]: child.set_process(false) # Keeps startup and required cooperative services available.
    for child: Node in game.get_node("World").get_children(): # Avoids unrelated world population and road generation.
        if child.name not in ["Terrain", "Graveyards"]: child.set_process(false) # Retains only services needed for the checked feature.
    var deadline: int = Time.get_ticks_msec() + 20000 # Bounds the startup verification.
    while not game.get_node("SaveSystem").ready_to_save and Time.get_ticks_msec() < deadline: await physics_frame # Waits for actual collision-safe startup completion.
    assert(game.get_node("SaveSystem").ready_to_save, "New-game startup must complete") # Rejects stalled startup.
    player.set_physics_process(false) # Holds the player still while inspecting collision.
    var world: Vector3 = terrain.local_to_world_position(player.global_position) # Reads the actual absolute spawn location.
    assert(Vector2(world.x, world.z).distance_to(GraveyardLayout.START_SPAWN) < 0.01, "Player must start beside the opened grave") # Checks the actual new-game horizontal spawn.
    assert(absf(world.y - CampSampler.new(terrain).ground_height(GraveyardLayout.START_SPAWN)) < 0.5, "Spawn must be safely grounded") # Rejects buried or unresolved fallback placement.
    var starter: Node3D = streamer.ensure_starting_graveyard() # Reads the actual initial cemetery.
    assert(int(starter.get_meta("grave_count")) == 15, "Starting cemetery must contain its complete grave rows") # Verifies the complete starting layout.
    assert(int(starter.get_meta("open_grave_count")) == 1, "Exactly one starting grave must be open") # Rejects multiple opened graves or a missing rupture.
    assert(starter.get_child(0) is MeshInstance3D, "Cemetery must use a composed scenery batch") # Checks the combined renderer.
    var styles: Dictionary = {} # Counts distinct classic marker silhouettes.
    for plot: Dictionary in GraveyardLayout.plots(GraveyardLayout.starting_definition()): styles[plot["style"]] = true # Collects actual generated marker shapes.
    assert(styles.size() == 5, "Starting cemetery must contain varied marker shapes") # Verifies slabs, crosses, pointed, stepped, and obelisk markers.
    var sampler: GraveyardSampler = GraveyardSampler.for_terrain(terrain) # Reads shared deterministic POI plans.
    assert(sampler.is_clearing(GraveyardLayout.START_POSITION), "Starting POI must reserve scenery clearance") # Protects graves from decorations and vegetation.
    assert(WorldPathNetwork.for_terrain(terrain).obstructed(Vector2.ZERO), "Generated roads must avoid the cemetery") # Verifies road routing reservation.
    assert(not CampSampler.new(terrain)._is_suitable(Vector2.ZERO), "Camps must not overlap the starting cemetery") # Verifies independent camp exclusion.
    await physics_frame # Synchronizes the complete cemetery and terrain colliders.
    var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state # Reads the active production physics space.
    for point: Vector2 in [Vector2(-0.45, -0.70), Vector2(0.45, -0.70), Vector2(-0.45, 0.70), Vector2(0.45, 0.70), Vector2.ZERO]: # Checks all four chunk quadrants and the middle of the opening.
        var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(point.x, sampler.ground_height(Vector2.ZERO) + 3.0, point.y), Vector3(point.x, sampler.ground_height(Vector2.ZERO) - 3.0, point.y), 1) # Casts down through the actual grave opening.
        query.exclude = [player.get_rid()] # Excludes the player while testing terrain.
        var hit: Dictionary = space.intersect_ray(query) # Reads the nearest physical surface.
        assert(not hit.is_empty() and absf(hit.position.y - (sampler.ground_height(Vector2.ZERO) - GraveyardLayout.OPEN_DEPTH)) < 0.001, "Open grave must expose its real floor without an invisible lid") # Checks both terrain clipping and solid pit depth.
    var step_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(0.0, sampler.ground_height(Vector2.ZERO) + 3.0, 1.1), Vector3(0.0, sampler.ground_height(Vector2.ZERO) - 3.0, 1.1), 1) # Probes the collapsed-earth exit foothold.
    var step_hit: Dictionary = space.intersect_ray(step_query) # Reads the actual solid dirt ledge.
    var floor_height: float = sampler.ground_height(Vector2.ZERO) - GraveyardLayout.OPEN_DEPTH # Resolves the empty floor beneath the step.
    assert(not step_hit.is_empty() and absf(step_hit.position.y - floor_height - 0.65) < 0.001, "Open grave must have a solid exit foothold") # Verifies a real climb-out surface.
    var jump_height: float = FirstPersonPlayer.JUMP_VELOCITY * FirstPersonPlayer.JUMP_VELOCITY / (2.0 * float(ProjectSettings.get_setting("physics/3d/default_gravity"))) # Reads the existing player's theoretical jump reach.
    assert(step_hit.position.y - floor_height < jump_height - 0.1 and sampler.ground_height(Vector2.ZERO) - step_hit.position.y < jump_height - 0.1, "Both grave exit jumps must fit normal movement") # Keeps floor-to-step and step-to-rim jumps safely reachable.
    _check_walls(starter, GraveyardLayout.starting_definition(), sampler, space, player.get_rid()) # Checks solid starting walls and both clear entrances.
    var marker_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(0.0, sampler.ground_height(Vector2.ZERO) + 0.6, -3.0), Vector3(0.0, sampler.ground_height(Vector2.ZERO) + 0.6, -1.0), 1) # Aims through the opened grave's intact headstone.
    assert(not space.intersect_ray(marker_query).is_empty(), "Headstone must be solid") # Verifies marker collision.
    var capsule_query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new() # Checks the real player capsule at the actual spawn.
    capsule_query.shape = player.get_collision_shape() # Uses the same physical shape as movement.
    capsule_query.transform = player.global_transform * player.get_collision_local_transform() # Places the capsule at the initialized position.
    capsule_query.exclude = [player.get_rid()] # Excludes the tested player's own collider.
    assert(space.intersect_shape(capsule_query).is_empty(), "Player must spawn clear of grave debris and terrain") # Verifies safe actual capsule placement.
    var exploration: ExplorationTracker = game.get_node("ExplorationMap") # Reads the existing persistent POI discovery service.
    exploration.player_point = GraveyardLayout.START_SPAWN # Supplies the real exterior starting footprint.
    exploration._discover_landmarks() # Discovers existing streamed cemeteries without procedural searching.
    var marker: Dictionary = exploration.record.get_markers().get("graveyard:starting", {}) # Reads the special starting POI marker.
    assert(not marker.is_empty() and marker["kind"] == "graveyard" and marker["title"] == "Awakening Graveyard", "Starting cemetery must be a named POI") # Verifies marker kind and readable name.
    var restored: ExplorationRecord = ExplorationRecord.new() # Creates a detached persistent exploration model.
    restored.restore(exploration.record.snapshot()) # Exercises the existing map persistence format.
    assert(restored.get_markers().has("graveyard:starting"), "Graveyard discovery must survive save restoration") # Verifies saved POI knowledge.
    var accepted_cell: Vector2i = Vector2i.ZERO # Retains the accepted wilderness region for cooperative parity checks.
    var definition: Dictionary = {} # Retains a real wilderness cemetery for layout and determinism checks.
    for z: int in range(-2, 3): # Searches a bounded nearby test region.
        for x: int in range(-2, 3): # Visits each nearby ownership cell.
            var cell: Vector2i = Vector2i(x, z) # Resolves a deterministic cemetery region.
            var sample: Dictionary = sampler.sample_cell(cell) # Reads the complete regional plan.
            assert(sample == GraveyardSampler.new(terrain).sample_cell(cell), "Independent graveyard samplers must agree") # Verifies regeneration across cache loss.
            if not sample.is_empty(): # Retains an accepted actual cemetery and its ownership.
                definition = sample # Retains the accepted cemetery layout.
                accepted_cell = cell # Retains its regional identity.
        if not definition.is_empty(): break # Stops once a usable wilderness POI is verified.
    assert(not definition.is_empty(), "World generation must produce wilderness graveyard POIs") # Rejects an unusable placement algorithm.
    assert(sampler.is_clearing(definition["position"]), "Wilderness cemetery must reserve its footprint") # Verifies shared site exclusion.
    var scheduler: GenerationScheduler = game.get_node("GenerationScheduler") # Reuses the production cooperative generation budget.
    scheduler.active_owner = game # Associates focused parity work with the active fixture.
    var incremental: Dictionary = await GraveyardSampler.new(terrain).sample_cell_incremental(accepted_cell, scheduler) # Exercises the yielded placement path independently of the graveyard cache.
    assert(incremental == definition, "Incremental and synchronous cemetery placement must agree") # Verifies matching candidate order and random consumption.
    var ordinary: Node3D = GraveyardGeometry.new().build(sampler, definition) # Builds the accepted ordinary cemetery.
    assert(int(ordinary.get_meta("open_grave_count")) == 0, "Ordinary cemeteries must keep their graves closed") # Reserves the unique opened grave for the start.
    ordinary.position = terrain.world_to_local_position(ordinary.get_meta("world_position")) # Places the tested wilderness cemetery at its real world location.
    game.get_node("World/Graveyards").add_child(ordinary) # Makes the accepted ordinary POI available to real compass queries.
    await physics_frame # Registers the ordinary cemetery wall collider.
    _check_walls(ordinary, definition, sampler, space, player.get_rid()) # Checks rotated wilderness walls and both physical passages.
    streamer._cells[accepted_cell] = ordinary # Publishes the same root ownership used by live streaming.
    var compass: WorldCompass = game.get_node("WorldCompass") # Reads existing heading guidance.
    var compass_points: Array[Dictionary] = [] # Collects visible cemetery bearings independently of fallback markers.
    compass._collect_cells(streamer, "_cells", "graveyard", "†", definition["position"] + Vector2(40.0, 0.0), compass_points) # Queries the accepted cemetery from outside its discovery footprint.
    assert(compass_points.any(func(point: Dictionary) -> bool: return point["kind"] == "graveyard"), "Wilderness graveyards must appear as compass POIs") # Verifies heading guidance integration.
    var rebuilt: Node3D = GraveyardGeometry.new().build(sampler, GraveyardLayout.starting_definition()) # Recreates the special cemetery after unloading.
    assert((rebuilt.get_child(0) as MeshInstance3D).mesh.get_faces() == (starter.get_child(0) as MeshInstance3D).mesh.get_faces(), "Starting graveyard must rebuild identically") # Verifies stable scenery and blast debris.
    var worker: Array = TerrainGenerationJob.new(Vector2i.ZERO, {}).generate() # Runs the production worker-only terrain path.
    var direct: Array = TerrainMeshBuilder.new(SeamlessTerrainHeightSampler.new(), null, null, false).build_chunk_arrays(Vector2i.ZERO) # Runs synchronous CPU terrain construction.
    assert(worker[0][Mesh.ARRAY_VERTEX] == direct[Mesh.ARRAY_VERTEX] and worker[0][Mesh.ARRAY_INDEX] == direct[Mesh.ARRAY_INDEX], "Worker and synchronous excavation must match") # Verifies identical render and collision construction paths.
    var old_position: Vector3 = starter.global_position # Records the current special cemetery root.
    terrain._world_origin_offset += Vector2(4096.0, 4096.0) # Simulates the actual terrain origin offset used during long travel.
    streamer._update_origin_positions() # Exercises cemetery rebasing through its subscribed handler.
    assert(starter.position == terrain.world_to_local_position(starter.get_meta("world_position")), "Graveyard must rebase using absolute coordinates") # Verifies stable world placement.
    terrain._world_origin_offset -= Vector2(4096.0, 4096.0) # Restores the test world's origin.
    streamer._update_origin_positions() # Returns cemetery roots to the initial local frame.
    assert(starter.global_position == old_position, "Graveyard must return to its original transform") # Checks lossless origin restoration.
    streamer._cells.erase(accepted_cell) # Releases the temporary ordinary POI registration.
    ordinary.free() # Releases the checked ordinary scenery.
    rebuilt.free() # Releases detached reconstructed scenery.
    game.queue_free() # Releases actual world and player resources.
    await process_frame # Allows complete scene teardown.
    print("Graveyard checks passed: spawn, unique open grave, pit physics, solid markers and walls, player/NPC entrances, POIs, persistence, reservations, deterministic rebuild, worker parity, rebasing.") # Reports complete verified coverage.
    quit() # Completes the regression process successfully.

func _check_walls(cemetery: Node3D, definition: Dictionary, sampler: GraveyardSampler, space: PhysicsDirectSpaceState3D, excluded: RID) -> void: # Checks actual wall collision and both capsule-sized entrances.
    var bounds: Rect2 = GraveyardLayout.wall_bounds(definition) # Reads authoritative perimeter dimensions.
    var origin: Vector2 = definition["position"] # Reads the cemetery's absolute origin.
    var yaw: float = definition["yaw"] # Reads the actual layout rotation.
    var wall_point: Vector2 = Vector2(bounds.position.x, bounds.get_center().y) # Targets a solid side wall away from both entrances.
    var inside: Vector2 = origin + (wall_point + Vector2(0.8, 0.0)).rotated(-yaw) # Starts just inside the solid wall.
    var outside: Vector2 = origin + (wall_point - Vector2(0.8, 0.0)).rotated(-yaw) # Ends just outside the solid wall.
    var height: float = maxf(sampler.ground_height(inside), sampler.ground_height(outside)) + 0.75 # Keeps the wall probe above the actual terrain.
    var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(inside.x, height, inside.y), Vector3(outside.x, height, outside.y), 1) # Crosses the solid grey masonry.
    ray.exclude = [excluded] # Avoids the player while checking wall collision.
    var hit: Dictionary = space.intersect_ray(ray) # Reads actual solid perimeter collision.
    assert(not hit.is_empty() and hit["collider"] == cemetery, "Grey graveyard walls must block movement") # Rejects decorative walls without real collision.
    for entrance: Vector2 in GraveyardLayout.wall_entrances(definition): # Checks both opposing perimeter gaps.
        var inward: Vector2 = Vector2(0.0, 1.0 if entrance.y == bounds.position.y else -1.0) # Points from the entrance toward its cemetery aisle.
        for lateral: float in [-1.10, 0.0, 1.10]: # Exercises the opening centre and both side clearances.
            var first: Vector2 = origin + (entrance + Vector2(lateral, 0.0) + inward * 0.8).rotated(-yaw) # Starts inside the physical wall envelope.
            var last: Vector2 = origin + (entrance + Vector2(lateral, 0.0) - inward * 0.8).rotated(-yaw) # Ends outside the physical wall envelope.
            var floor: float = maxf(sampler.ground_height(first), sampler.ground_height(last)) + 0.10 # Keeps the passage probe above actual ground.
            for actor_radius: float in [0.40, 0.24]: # Matches the current player and ordinary NPC capsule radii.
                var capsule: CapsuleShape3D = CapsuleShape3D.new() # Creates a physical passage probe.
                capsule.radius = actor_radius # Matches the actor's actual footprint.
                capsule.height = 1.8 if actor_radius > 0.3 else 1.65 # Matches the actor's current body height.
                var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new() # Configures continuous passage through the gap.
                query.shape = capsule # Uses the same capsule geometry as actors.
                query.transform = Transform3D(Basis.IDENTITY, Vector3(first.x, floor + capsule.height * 0.5, first.y)) # Starts the capsule in the actual entrance corridor.
                query.motion = Vector3(last.x - first.x, 0.0, last.y - first.y) # Sweeps completely through the stone wall's envelope.
                query.collision_mask = 1 # Matches the scenery layer included by player and NPC movement.
                query.exclude = [excluded] # Ignores the player's existing collider.
                assert(space.intersect_shape(query).is_empty(), "Entrances must have clear capsule starting positions") # Rejects hidden blockers at the opening edge.
                var motion: PackedFloat32Array = space.cast_motion(query) # Sweeps a full actor capsule through the physical gap.
                assert(motion.size() == 2 and is_equal_approx(motion[0], 1.0), "Players and NPCs must pass through both wall gaps") # Rejects masonry or collision spanning a passage.
    for corner: Vector2 in [bounds.position, bounds.end, Vector2(bounds.position.x, bounds.end.y), Vector2(bounds.end.x, bounds.position.y)]: # Checks every perimeter corner against shared scenery reservations.
        assert(corner.length() + GraveyardLayout.WALL_THICKNESS < GraveyardLayout.CLEARING_RADIUS, "Walls must fit within existing cemetery clearings") # Keeps scenery and road exclusions valid for the complete wall.

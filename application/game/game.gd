extends Node3D # Owns and initializes the active world, player, and developer interface composition.

const PLAYER_SPAWN_PROBE_DISTANCE: float = 512.0 # Starts the player collider high enough to sweep down onto any expected terrain elevation.
const PLAYER_SPAWN_CLEARANCE: float = 0.08 # Leaves a small separation above the collision surface after the downward shape cast.
const PLAYER_SPAWN_REFINEMENT_DISTANCE: float = 16.0 # Refines the broad downward sweep into an accurate grounded capsule position.
const TERRAIN_COLLISION_MASK: int = 1 # Restricts spawn placement queries to the terrain physics layer.
const SPAWN_QUERY_ATTEMPTS: int = 3 # Allows physics synchronization more than one frame before using the height-sample fallback.
const PLAYER_SPAWN_FALLBACK_CLEARANCE: float = 16.0 # Keeps the emergency sampled-height fallback far above all nearby terrain variation.

@onready var _terrain: InfiniteTerrain = $World/Terrain # Stores the active infinite terrain and water controller.
@onready var _dynamic_entities: Node3D = $DynamicEntities # Owns active entities that participate in floating-origin rebasing.
@onready var _player: FirstPersonPlayer = $DynamicEntities/Player # Stores the active first-person player instance.
@onready var _underwater_view: UnderwaterView = $UnderwaterView # Stores the camera-dependent underwater post-process controller.
@onready var _developer_console: DeveloperConsole = $DeveloperConsole # Stores the reusable tilde console that controls developer commands.

func _ready() -> void: # Connects environment and developer controls before deferring terrain-backed player initialization.
    var npc_resources := NpcResourceCache.new()
    npc_resources.name = "NpcResources"
    add_child(npc_resources)
    var visual_transitions := WorldVisualTransition.new()
    visual_transitions.name = "WorldVisualTransitions"
    add_child(visual_transitions)
    visual_transitions.initialize(self)
    var fog_frontier := LoadingFogFrontier.new()
    fog_frontier.name = "LoadingFogFrontier"
    add_child(fog_frontier)
    fog_frontier.initialize(_terrain, $WorldDecorations, _player, _player.get_view_camera(), $World/WorldEnvironment.environment)
    LootSession.records.clear()
    WayshrineRegistry.activated.clear()
    $SaveSystem.prepare()
    var relationships := NpcRelationships.new()
    relationships.name = "NpcRelationships"
    add_child(relationships)
    _player.initialize_environment(_terrain) # Supplies authoritative terrain and water sampling directly to player movement.
    _underwater_view.initialize(_player, _terrain) # Supplies the active camera and water system to the underwater view effect.
    _developer_console.initialize(_player) # Supplies the active player directly without global state or signals.
    var cities := CityTravel.new()
    cities.name = "CityTravel"
    add_child(cities)
    cities.initialize(_player,_terrain)
    $BuildingInteriors.initialize(_player, _terrain)
    var ferries := FerrySystem.new()
    ferries.name = "Ferries"
    ferries.initialize(_terrain,_player)
    $World.add_child(ferries)
    var ferry_ui := FerryInteraction.new()
    ferry_ui.name = "FerryInteraction"
    ferry_ui.initialize(_player)
    add_child(ferry_ui)
    _initialize_game.call_deferred() # Starts the collision-synchronized spawn sequence outside the scene-tree ready callback.

func _initialize_game() -> void: # Builds nearby collision and places the complete player capsule onto the aisle beside the unique opened grave.
    await $LoadingScreen.begin("Loading world…")
    _player.set_physics_process(false) # Prevents gravity and movement while terrain collision and spawn placement are unresolved.
    _player.velocity = Vector3.ZERO # Clears inherited movement before positioning the player for the downward collision query.
    $World/Graveyards.ensure_starting_graveyard() # Installs the unique cemetery before new-game or restored player activation.
    if not $SaveSystem.startup.is_empty():
        await _restore_saved_game()
        await _prepare_nearby_scenery()
        $LoadingScreen.finish()
        return
    var spawn_horizontal: Vector2 = GraveyardLayout.START_SPAWN # Starts new games in the aisle beside the unique opened grave.
    var sampled_height: float = _terrain.get_height_at(spawn_horizontal) # Samples terrain only to establish a high collision-query starting point.
    var provisional_position: Vector3 = Vector3(spawn_horizontal.x, sampled_height + PLAYER_SPAWN_PROBE_DISTANCE, spawn_horizontal.y) # Places the player collider well above the expected surface.
    _player.global_position = provisional_position # Keeps the active player completely clear while terrain collision enters the physics space.
    await _terrain.initialize_incremental(_player, _dynamic_entities) # Builds the initial collision neighbourhood around the starting cemetery and registers floating-origin participants.
    var resolved_position: Vector3 = await _resolve_player_spawn_position(provisional_position, sampled_height) # Sweeps the actual player capsule down against synchronized collision.
    _player.global_position = resolved_position # Places the player at the collision-safe position beside the opened grave.
    _player.rotation.y = 0.0 # Faces the opened grave and its disturbed headstone from the starting aisle.
    $DungeonSystem._initialize_starting_pair(Vector2(resolved_position.x,resolved_position.z))
    if $DungeonSystem._starting_pair != null: $DungeonSystem._stream_pair($DungeonSystem._starting_pair)
    await _prepare_nearby_scenery()
    _player.velocity = Vector3.ZERO # Prevents any pre-spawn velocity from affecting the first active physics frame.
    await get_tree().physics_frame # Lets the physics server register the final player transform before movement begins.
    _player.set_physics_process(true) # Enables normal player movement only after collision-backed placement is complete.
    $SaveSystem.finish_loading()
    $LoadingScreen.finish()

func _prepare_nearby_scenery() -> void:
    if not _terrain.can_process() or not _terrain.is_visible_in_tree(): return
    var was_processing: bool = _player.is_physics_processing()
    _player.set_physics_process(false)
    await $LoadingScreen.begin("Loading nearby scenery…")
    var absolute: Vector3 = _terrain.local_to_world_position(_player.global_position)
    await $WorldDecorations.prepare_nearby(Vector2(absolute.x, absolute.z))
    _player.set_physics_process(was_processing)

func _resolve_player_spawn_position(provisional_position: Vector3, sampled_height: float) -> Vector3: # Finds a non-overlapping root position using the player's complete collision capsule.
    var downward_motion: Vector3 = Vector3.DOWN * PLAYER_SPAWN_PROBE_DISTANCE * 2.0 # Sweeps from safely above the surface to safely below every expected terrain elevation.
    for _attempt: int in range(SPAWN_QUERY_ATTEMPTS): # Retries across physics frames while newly created terrain shapes synchronize.
        await get_tree().physics_frame # Waits for generated collision shapes to become queryable in the physics space.
        var safe_fraction: float = _cast_player_toward_terrain(downward_motion) # Finds the maximum safe fraction of the downward capsule motion.
        if safe_fraction < 1.0: # Detects a terrain collision along the complete downward sweep.
            var safe_position: Vector3 = provisional_position + downward_motion * safe_fraction + Vector3.UP * PLAYER_SPAWN_CLEARANCE # Retains the broad sweep's conservative safe position.
            _player.global_position = safe_position # Starts the precision sweep near actual graveyard ground.
            var refinement_motion: Vector3 = Vector3.DOWN * PLAYER_SPAWN_REFINEMENT_DISTANCE # Avoids metre-scale rounding from the long broad sweep.
            var refinement_fraction: float = _cast_player_toward_terrain(refinement_motion) # Rechecks the complete capsule through the short precision sweep.
            if refinement_fraction < 1.0: return safe_position + refinement_motion * refinement_fraction + Vector3.UP * PLAYER_SPAWN_CLEARANCE # Places the player just above the actual solid ground.
            return safe_position # Keeps the verified broad safe position if precision collision becomes unavailable.
    return Vector3(provisional_position.x, sampled_height + PLAYER_SPAWN_FALLBACK_CLEARANCE, provisional_position.z) # Falls back above the authored height sample rather than ever placing the player inside terrain.

func _cast_player_toward_terrain(downward_motion: Vector3) -> float: # Queries how far the player's full collision shape can descend without intersecting terrain.
    var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new() # Creates the reusable parameter container required by direct-space shape queries.
    query.shape = _player.get_collision_shape() # Uses the exact capsule resource that controls player movement collision.
    query.transform = _player.global_transform * _player.get_collision_local_transform() # Places the query shape at the player's current high provisional transform.
    query.motion = downward_motion # Requests one continuous downward sweep instead of trusting a centre-point height sample.
    query.collision_mask = TERRAIN_COLLISION_MASK # Limits the query to the terrain collision layer.
    query.collide_with_bodies = true # Allows the shape cast to detect streamed StaticBody3D terrain chunks.
    query.collide_with_areas = false # Excludes non-solid trigger areas from spawn placement.
    query.margin = PLAYER_SPAWN_CLEARANCE # Preserves a small separation from the contacted terrain surface.
    var excluded_bodies: Array[RID] = [_player.get_rid()] # Prevents the player's own body from appearing in its spawn query.
    query.exclude = excluded_bodies # Applies the explicit body exclusion list to the query.
    var cast_result: PackedFloat32Array = get_world_3d().direct_space_state.cast_motion(query) # Performs the capsule sweep against synchronized world collision.
    if cast_result.size() < 2: # Handles an invalid or unavailable query result defensively.
        return 1.0 # Reports no resolved collision so the caller can wait and retry.
    return cast_result[0] # Returns the documented maximum safe proportion of the requested motion.

func _restore_saved_game():
    var save = $SaveSystem
    var dungeon = $DungeonSystem
    var state = save.startup
    if state.starting_pair != null:
        dungeon._starting_pair = state.starting_pair
        dungeon._starting_region_coordinate = state.starting_pair.region_coordinate
    # Build overworld collision before restoring an interior so exits remain usable.
    var exterior: Vector3 = state.position if state.active_pair == null else state.active_pair.endpoint_a_world_position
    if int(state.get("generation_version", 1)) < WaterBodyPlan.GENERATION_VERSION: # Repairs player clearance after basin terrain changes.
        var horizontal: Vector2 = Vector2(exterior.x, exterior.z) # Samples the saved absolute overworld position.
        var safe_height: float = maxf(_terrain.get_height_at(horizontal), _terrain.get_water_level_at(horizontal)) + 2.0 # Clears new terrain and any planned water surface.
        exterior.y = maxf(exterior.y, safe_height) # Preserves safe elevated saves while preventing buried restoration.
        if state.active_pair == null: # Keeps interior coordinates independent of overworld generation.
            state.position = exterior # Restores the adjusted exterior through the normal loading path.
    _player.global_position = exterior
    await _terrain.initialize_incremental(_player,_dynamic_entities)
    _terrain._rebase_world_if_needed()
    if state.starting_pair != null and dungeon._is_pair_within_distance(state.starting_pair,Vector2(exterior.x,exterior.z),DungeonSystem.PAIR_LOAD_DISTANCE):
        dungeon._stream_pair(state.starting_pair)
    if state.active_pair != null:
        dungeon._stream_pair(state.active_pair)
        dungeon.interior_layout_version = int(state.get("cave_layout_version", 1))
        if not dungeon._enter_dungeon(state.active_pair.pair_id,DungeonPairDefinition.Endpoint.A):
            save.status = "Could not restore cave; returned to its entrance."
        else:
            _player.global_position = state.position
        dungeon.interior_layout_version = DungeonLayoutGenerator.LAYOUT_VERSION
    else:
        _player.global_position = _terrain.world_to_local_position(state.position)
    _player.velocity = Vector3.ZERO
    save.restore_player()
    if not state.get("city",{}).is_empty():
        await $CityTravel.restore(state.city)
        _player.rotation.y = state.yaw
    await get_tree().physics_frame
    await get_tree().physics_frame
    _player.set_physics_process(true)
    save.finish_loading()

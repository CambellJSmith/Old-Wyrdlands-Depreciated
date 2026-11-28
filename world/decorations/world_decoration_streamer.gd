extends Node3D # Streams dense deterministic smooth trees and boulders independently from terrain mesh generation.
class_name WorldDecorationStreamer # Makes the optimized decoration system available to the game composition root.

const VISUAL_RADIUS: int = 5 # Keeps a broad 2.8-kilometre decoration field while reducing loaded decoration chunks from 169 to 121.
const COLLISION_RADIUS: int = 1 # Keeps physical shapes in a three-by-three chunk area instead of the original five-by-five area.
const NEAR_LOD_RADIUS: int = 1 # Uses full decoration geometry only in chunks immediately surrounding the player.
const MEDIUM_LOD_RADIUS: int = 2 # Uses the middle detail tier before switching to minimal silhouettes.
# LoadingFogFrontier caps radial depth fog at 640 m with full density, so chunk
# rings starting farther away (ring 4 starts at 768 m) are pure fog colour. They
# stay loaded for collision, roads and the fog frontier, but are not drawn.
const FAR_LOD_RADIUS: int = 3
const INITIAL_BUILD_RADIUS: int = 0 # Builds only the current decoration chunk synchronously to reduce startup stalls.
const CHUNKS_BUILT_PER_FRAME: int = 1 # Limits dense placement and MultiMesh creation to one missing chunk per rendered frame.
const LOD_UPDATES_PER_FRAME: int = 4 # Spreads retained-chunk LOD buffer rebuilds across frames after crossing a chunk boundary.
const STREAM_STATE_REFRESH_INTERVAL: float = 0.15 # Avoids checking chunk, LOD, and floating-origin state every rendered frame.
const SPAWN_EXCLUSION_RADIUS: float = 32.0 # Keeps the immediate shoreline start clear of trunks, rocks, and spawn-cast interference.
const INVALID_CHUNK_COORDINATE: Vector2i = Vector2i(2_147_483_647, 2_147_483_647) # Forces the first streaming refresh after initialization.

var _terrain: InfiniteTerrain # Supplies authoritative height, water, and floating-origin coordinate conversion.
var _player: Node3D # Identifies the moving subject that controls decoration streaming.
var _sampler: WorldDecorationSampler # Generates deterministic dense placements from global scatter grids and density noise.
var _mesh_library: WorldDecorationMeshLibrary # Owns shared LOD meshes and reusable primitive collision resources.
var _current_chunk_coordinate: Vector2i = INVALID_CHUNK_COORDINATE # Stores the active streaming centre around the player.
var _chunks: Dictionary[Vector2i, WorldDecorationChunk] = {} # Stores every loaded decoration chunk by absolute world-grid coordinate.
var _desired_chunks: Dictionary[Vector2i, bool] = {} # Stores the current visible decoration set.
var _building: Dictionary = {}
var _pending_chunks: Array[Vector2i] = [] # Holds missing chunks in near-to-far generation order.
var _pending_chunk_index: int = 0 # Tracks the next queued coordinate without repeatedly shifting the array.
var _pending_lod_updates: Array[Vector2i] = [] # Holds retained chunks that crossed a visual detail boundary.
var _pending_lod_index: int = 0 # Tracks the next LOD update without shifting the queue.
var _lod_updating: bool = false # Prevents overlapping LOD consumers while operation admission yields.
var _last_origin_local_position: Vector2 = Vector2(INF, INF) # Detects floating-origin changes so loaded decoration chunks remain aligned.
var _state_refresh_elapsed: float = 0.0 # Accumulates time between inexpensive stream-state checks.
var _initializing = false
var _path_dirty: Dictionary[Vector2i, Rect2] = {} # Coalesces road neighborhoods awaiting retained-candidate filtering.
var _path_refreshing: bool = false # Prevents overlapping road-update consumers.
var _collision_pending: Dictionary[Vector2i, bool] = {}
var _collision_updating: bool = false
var generation_statistics: Dictionary = {"reservation_elapsed_us": 0, "placement_worker_us": 0, "cache_hits": 0, "reservation_cache_hits": 0, "snapshot_heights_reused": 0, "visual_install_us": 0, "collision_install_us": 0}
var _initialized: bool = false # Tracks whether the terrain-backed initial decoration neighbourhood has been created.

func _ready() -> void: # Resolves game-scene dependencies while waiting for shoreline spawn initialization to finish.
    var terrain_node: Node = get_node_or_null("../World/Terrain") # Finds the active terrain controller mounted by the game scene.
    var player_node: Node = get_node_or_null("../DynamicEntities/Player") # Finds the active first-person player mounted by the game scene.
    if terrain_node is InfiniteTerrain: # Verifies the expected terrain type before storing it.
        _terrain = terrain_node as InfiniteTerrain # Stores exact height, water, and floating-origin services.
    if player_node is Node3D: # Verifies the expected spatial player dependency.
        _player = player_node as Node3D # Stores the subject that controls streaming and collision distance.

func initialize(terrain: InfiniteTerrain, player: Node3D, spawn_world_position: Vector2, library: WorldDecorationMeshLibrary = null) -> void: # Connects the streamer and builds the current dense decoration chunk.
    if _initialized: # Detects an accidental repeated initialization request.
        return # Preserves the existing deterministic streamed state.
    _terrain = terrain # Stores the exact world query and coordinate-conversion service.
    var network := WorldPathNetwork.for_terrain(_terrain)
    if not network.chunk_routes_ready.is_connected(_on_paths_ready): network.chunk_routes_ready.connect(_on_paths_ready)
    _player = player # Stores the subject that controls streaming distance and collision.
    _mesh_library = library if library != null else WorldDecorationMeshLibrary.new() # Builds every shared smooth LOD and collision resource once.
    _sampler = WorldDecorationSampler.new(_terrain) # Creates deterministic dense scatter fields using the established terrain world seed.
    _sampler.defer_path_filtering() # Retain stable candidates while roads update their visible membership.
    _sampler.set_exclusion_area(spawn_world_position, SPAWN_EXCLUSION_RADIUS) # Protects the immediate player start from generated obstacles.
    _current_chunk_coordinate = _get_chunk_coordinate(_get_player_world_position()) # Calculates the initial absolute decoration chunk coordinate.
    _refresh_streaming_set(_current_chunk_coordinate) # Builds desired and queued chunk coordinates around the player.
    _build_initial_area(_current_chunk_coordinate) # Creates only the current visible and collidable chunk synchronously.
    _refresh_collision_states() # Applies the reduced collision radius to the initial chunk.
    _update_chunk_local_positions() # Aligns all generated chunks with the terrain's current floating origin.
    _initialized = true # Marks the streamer ready for ordinary bounded updates.

func _physics_process(_delta: float) -> void:
    if not _initialized or _player == null or _terrain == null or not _player.is_physics_processing() or not _terrain.is_visible_in_tree(): return
    var cell := _get_chunk_coordinate(_get_player_world_position())
    if _chunks.has(cell) and not _chunks[cell]._collision_ready: _chunks[cell].set_collision_active(true)

func _process(delta: float) -> void:
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        _profile__process(delta)
        return
    var _profile_token = RuntimeProfiler.begin("decorations.stream")
    _profile__process(delta)
    RuntimeProfiler.end(_profile_token)

func _profile__process(delta: float) -> void: # Advances bounded dense streaming while checking expensive state at a reduced frequency.
    if not _initialized: # Detects the startup period before the game finishes collision-backed shoreline placement.
        _try_initialize_from_game_scene() # Initializes only after terrain chunks exist and player physics has resumed.
        return # Defers ordinary streaming until dependencies and spawn position are authoritative.
    if _terrain == null or _player == null: # Handles dependencies removed unexpectedly after initialization.
        return # Skips work while the active world is unavailable.
    _state_refresh_elapsed += delta # Accumulates rendered time between stream-centre and floating-origin checks.
    if _state_refresh_elapsed >= STREAM_STATE_REFRESH_INTERVAL: # Detects the next bounded state refresh.
        _state_refresh_elapsed = 0.0 # Restarts the inexpensive interval.
        _update_chunk_positions_if_origin_changed() # Keeps every loaded object aligned after terrain rebases the local world.
        var player_chunk_coordinate: Vector2i = _get_chunk_coordinate(_get_player_world_position()) # Finds the player's current absolute decoration chunk.
        if player_chunk_coordinate != _current_chunk_coordinate: # Detects movement across a chunk boundary.
            _current_chunk_coordinate = player_chunk_coordinate # Stores the new streaming centre.
            _refresh_streaming_set(_current_chunk_coordinate) # Rebuilds desired, queued, unloaded, LOD, and collision states.
    _build_pending_chunks() # Generates at most one missing dense object chunk this frame.
    _apply_pending_lod_updates() # Rebuilds only a few retained-chunk LOD buffers per frame to avoid boundary spikes.
    _apply_pending_collisions()
    _refresh_dirty_paths() # Apply road masks to retained placements without rebuilding complete chunks.

func _try_initialize_from_game_scene() -> void: # Detects completion of the existing deferred terrain and player spawn sequence.
    if _initializing: return
    if _terrain == null or _player == null: # Waits for both scene dependencies to resolve.
        return # Leaves startup polling active.
    if _terrain.get_loaded_chunk_count() <= 0: # Detects whether the terrain controller has completed its initial synchronous chunk build.
        return # Waits until authoritative nearby ground and water geometry exist.
    if not _player.is_physics_processing(): # Detects the period while the game root deliberately suspends movement for spawn placement.
        return # Waits until the final collision-safe player position has been applied.
    var player_world_position: Vector3 = _terrain.local_to_world_position(_player.global_position) # Converts the resolved shoreline start into stable absolute coordinates.
    var spawn = Vector2(player_world_position.x,player_world_position.z)
    if GenerationScheduler.instance == null: initialize(_terrain,_player,spawn)
    else:
        _initializing = true
        _initialize_incremental(spawn,GenerationScheduler.instance)

func get_loaded_chunk_count() -> int: # Reports the number of currently retained decoration chunks for profiling.
    return _chunks.size() # Returns both populated and empty generated chunk records.

func prepare_nearby(spawn: Vector2, timeout_seconds: float = 3.0) -> void:
    var deadline: int = Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
    var scheduler := GenerationScheduler.instance
    if not _initialized and not _initializing:
        if scheduler == null: initialize(_terrain, _player, spawn)
        else:
            _initializing = true
            await _initialize_incremental(spawn, scheduler)
    var first := Vector2i(((spawn - Vector2.ONE * 64.0) / TerrainConfiguration.CHUNK_SIZE).floor())
    var last := Vector2i(((spawn + Vector2.ONE * 64.0) / TerrainConfiguration.CHUNK_SIZE).floor())
    while is_inside_tree() and Time.get_ticks_msec() < deadline:
        var ready: bool = _initialized
        for z: int in range(first.y, last.y + 1):
            for x: int in range(first.x, last.x + 1):
                if not _chunks.has(Vector2i(x, z)): ready = false
        if ready: return
        await get_tree().process_frame

func _refresh_streaming_set(centre: Vector2i) -> void: # Recalculates every decoration chunk required around a new streaming centre.
    _desired_chunks.clear() # Removes coordinates from the previous visible set.
    _pending_chunks.clear() # Discards stale queue ordering before rebuilding near-to-far work.
    _pending_chunk_index = 0 # Restarts sequential queue reading.
    for ring: int in range(VISUAL_RADIUS + 1): # Visits square chunk rings from nearest to farthest.
        _append_ring_coordinates(centre, ring) # Adds every coordinate belonging to the current ring.
    var point := _get_player_world_position()
    _pending_chunks.sort_custom(func(a: Vector2i, b: Vector2i):
        var a_centre := (Vector2(a) + Vector2.ONE * 0.5) * TerrainConfiguration.CHUNK_SIZE
        var b_centre := (Vector2(b) + Vector2.ONE * 0.5) * TerrainConfiguration.CHUNK_SIZE
        return point.distance_squared_to(a_centre) < point.distance_squared_to(b_centre)
    )
    var chunks_to_remove: Array[Vector2i] = [] # Collects obsolete chunks without mutating the dictionary during iteration.
    for chunk_coordinate: Vector2i in _chunks.keys(): # Examines every currently loaded decoration chunk.
        if not _desired_chunks.has(chunk_coordinate): # Detects chunks that left the visible radius.
            chunks_to_remove.append(chunk_coordinate) # Defers removal until iteration has completed.
    for chunk_coordinate: Vector2i in chunks_to_remove: # Removes every no-longer-visible object chunk.
        var chunk: WorldDecorationChunk = _chunks[chunk_coordinate] # Retrieves the streamable chunk node.
        _chunks.erase(chunk_coordinate) # Removes the coordinate from active lookup immediately.
        chunk.queue_free() # Releases MultiMeshes, placements, collision owners, and the chunk node at frame end.
    _refresh_collision_states() # Re-evaluates physical interaction immediately around the new centre.
    _queue_lod_updates() # Defers retained-chunk visual LOD rebuilds across several rendered frames.

func _append_ring_coordinates(centre: Vector2i, ring: int) -> void: # Adds one deterministic square ring of desired chunk coordinates.
    for offset_z: int in range(-ring, ring + 1): # Visits each row crossing the current square ring.
        for offset_x: int in range(-ring, ring + 1): # Visits each column crossing the current square ring.
            if maxi(absi(offset_x), absi(offset_z)) != ring: # Skips coordinates inside the current perimeter.
                continue # Continues until reaching a coordinate exactly on the ring edge.
            var chunk_coordinate: Vector2i = centre + Vector2i(offset_x, offset_z) # Converts local ring offset into absolute chunk space.
            _desired_chunks[chunk_coordinate] = true # Marks the coordinate as required for rendering.
            if _chunks.has(chunk_coordinate): # Detects a chunk retained from the previous streaming set.
                continue # Avoids rebuilding existing objects.
            _pending_chunks.append(chunk_coordinate) # Queues the missing chunk in useful near-to-far order.

func _build_pending_chunks() -> void: # Builds a bounded number of queued dense decoration chunks during the current frame.
    if _building.size() >= 3: return
    var chunks_built: int = 0 # Tracks completed work against the per-frame budget.
    while chunks_built < CHUNKS_BUILT_PER_FRAME and _pending_chunk_index < _pending_chunks.size(): # Continues while budget and queued work remain.
        var chunk_coordinate: Vector2i = _pending_chunks[_pending_chunk_index] # Retrieves the next missing coordinate without shifting the queue.
        _pending_chunk_index += 1 # Advances sequentially to the next queued item.
        if not _desired_chunks.has(chunk_coordinate): # Detects stale work after rapid player movement.
            continue # Skips chunks that are no longer visible.
        if _chunks.has(chunk_coordinate) or _building.has(chunk_coordinate): # Detects a chunk created synchronously or through an earlier queue entry.
            continue # Avoids duplicate generation.
        if GenerationScheduler.instance == null: _build_chunk(chunk_coordinate)
        else:
            _building[chunk_coordinate] = true
            _build_incremental(chunk_coordinate,GenerationScheduler.instance) # Generates deterministic placements and their LOD-batched visuals.
        chunks_built += 1 # Consumes one unit of the current frame's generation budget.

func _build_initial_area(centre: Vector2i) -> void: # Builds only the current decoration chunk during startup.
    for offset_z: int in range(-INITIAL_BUILD_RADIUS, INITIAL_BUILD_RADIUS + 1): # Visits the configured startup rows.
        for offset_x: int in range(-INITIAL_BUILD_RADIUS, INITIAL_BUILD_RADIUS + 1): # Visits the configured startup columns.
            var chunk_coordinate: Vector2i = centre + Vector2i(offset_x, offset_z) # Converts the local offset into absolute chunk space.
            if _chunks.has(chunk_coordinate): # Detects a chunk already built through another path.
                continue # Avoids duplicate nodes and placements.
            if GenerationScheduler.instance == null: _build_chunk(chunk_coordinate)
            else:
                _building[chunk_coordinate] = true
                _build_incremental(chunk_coordinate,GenerationScheduler.instance) # Creates the startup object chunk synchronously.

func _build_chunk(chunk_coordinate: Vector2i) -> void:
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        _profile__build_chunk(chunk_coordinate)
        return
    var _profile_token = RuntimeProfiler.begin("decorations.build_chunk")
    _profile__build_chunk(chunk_coordinate)
    RuntimeProfiler.end(_profile_token)

func _profile__build_chunk(chunk_coordinate: Vector2i) -> void: # Generates one dense decoration chunk and installs it at the current floating-origin position.
    var placements: Array[WorldDecorationPlacement] = _sampler.sample_chunk(chunk_coordinate, _mesh_library.get_boulder_variant_count()) # Generates deterministic trees and rounded rocks for this absolute chunk.
    var chunk: WorldDecorationChunk = WorldDecorationChunk.new() # Creates the independently streamable decoration body.
    chunk.name = "DecorationChunk_%d_%d" % [chunk_coordinate.x, chunk_coordinate.y] # Gives the runtime node a coordinate-derived diagnostic name.
    chunk.position = _get_chunk_local_position(chunk_coordinate) # Places chunk-local transforms relative to the current floating origin.
    add_child(chunk) # Adds the chunk beneath the dedicated decoration streamer.
    var chunk_distance: int = _get_chunk_distance(chunk_coordinate) # Measures the new chunk against the active player-centred grid.
    chunk.set_collision_player(_player)
    chunk.configure(placements, _mesh_library, _get_lod_level(chunk_distance), Vector2(chunk_coordinate) * TerrainConfiguration.CHUNK_SIZE, _road_suppression) # Creates draw-batched visuals against the appropriate shared distance mesh.
    _chunks[chunk_coordinate] = chunk # Registers the chunk for streaming, collision, LOD, and rebase alignment.
    chunk.set_collision_active(chunk_distance <= COLLISION_RADIUS) # Enables physical objects only in the reduced near-player region.

func _get_player_world_position() -> Vector2: # Converts the player's current local scene transform into stable absolute world coordinates.
    var world_position: Vector3 = _terrain.local_to_world_position(_player.global_position) # Uses the same floating-origin conversion as movement and water systems.
    return Vector2(world_position.x, world_position.z) # Returns the horizontal coordinate used by decoration chunking.

func _get_chunk_coordinate(world_position: Vector2) -> Vector2i: # Converts an absolute horizontal position into the shared integer chunk grid.
    return Vector2i(floori(world_position.x / TerrainConfiguration.CHUNK_SIZE), floori(world_position.y / TerrainConfiguration.CHUNK_SIZE)) # Uses floor division so negative world coordinates remain stable.

func _get_chunk_local_position(chunk_coordinate: Vector2i) -> Vector3: # Converts an absolute decoration chunk coordinate into current near-origin scene space.
    var world_position: Vector3 = Vector3(float(chunk_coordinate.x) * TerrainConfiguration.CHUNK_SIZE, 0.0, float(chunk_coordinate.y) * TerrainConfiguration.CHUNK_SIZE) # Calculates the absolute back-left chunk origin.
    return _terrain.world_to_local_position(world_position) # Removes the terrain's accumulated floating-origin offset.

func _update_chunk_positions_if_origin_changed() -> void: # Detects terrain rebases without requiring internal origin state access.
    var local_world_origin: Vector3 = _terrain.world_to_local_position(Vector3.ZERO) # Reads where absolute world origin currently lies in local scene space.
    var local_origin_horizontal: Vector2 = Vector2(local_world_origin.x, local_world_origin.z) # Extracts the floating-origin translation signature.
    if local_origin_horizontal.is_equal_approx(_last_origin_local_position): # Detects whether terrain has retained the same local origin.
        return # Leaves every chunk transform unchanged.
    _update_chunk_local_positions() # Repositions all loaded object chunks after a terrain rebase.

func _update_chunk_local_positions() -> void: # Aligns all loaded decoration chunks with the terrain's current floating origin.
    var local_world_origin: Vector3 = _terrain.world_to_local_position(Vector3.ZERO) # Reads the current local representation of absolute origin.
    _last_origin_local_position = Vector2(local_world_origin.x, local_world_origin.z) # Stores the signature used to detect later changes.
    for chunk_coordinate: Vector2i in _chunks.keys(): # Visits every loaded decoration chunk.
        var chunk: WorldDecorationChunk = _chunks[chunk_coordinate] # Retrieves the chunk requiring alignment.
        chunk.position = _get_chunk_local_position(chunk_coordinate) # Repositions all batched visuals and collision together without regeneration.

func _get_chunk_distance(chunk_coordinate: Vector2i) -> int: # Measures square-grid distance from one decoration chunk to the player.
    var offset: Vector2i = chunk_coordinate - _current_chunk_coordinate # Calculates the signed chunk-grid offset.
    return maxi(absi(offset.x), absi(offset.y)) # Uses Chebyshev distance matching the square streamed rings.

func _get_lod_level(chunk_distance: int) -> int: # Selects the shared decoration mesh detail appropriate to one chunk ring.
    if chunk_distance <= NEAR_LOD_RADIUS: # Detects chunks where individual trunks, branches, and rocks are clearly readable.
        return WorldDecorationMeshLibrary.LOD_NEAR # Uses the fullest optimized smooth geometry.
    if chunk_distance <= MEDIUM_LOD_RADIUS: # Detects the middle visible distance band.
        return WorldDecorationMeshLibrary.LOD_MEDIUM # Uses substantially reduced shared geometry.
    if chunk_distance <= FAR_LOD_RADIUS: # Detects the last ring that can reach inside the fog.
        return WorldDecorationMeshLibrary.LOD_FAR # Uses minimal smooth silhouettes without shadows.
    return WorldDecorationMeshLibrary.LOD_HIDDEN # Skips drawing chunks that are entirely fogged.

func _refresh_collision_states() -> void:
    for cell: Vector2i in _chunks:
        var chunk: WorldDecorationChunk = _chunks[cell]
        var distance: int = _get_chunk_distance(cell)
        if distance == 0:
            # Never let the player enter a rendered current chunk without physics.
            chunk.set_collision_active(true)
            _collision_pending.erase(cell)
        elif chunk._collision_active != (distance <= COLLISION_RADIUS):
            _collision_pending[cell] = distance <= COLLISION_RADIUS

func _apply_pending_collisions() -> void:
    if _collision_updating or _collision_pending.is_empty(): return
    _collision_updating = true
    _install_pending_collisions(GenerationScheduler.instance)

func _install_pending_collisions(scheduler: GenerationScheduler) -> void:
    for cell: Vector2i in _collision_pending.keys():
        _collision_pending.erase(cell)
        if not _chunks.has(cell): continue
        var chunk: WorldDecorationChunk = _chunks[cell]
        if scheduler != null and not await scheduler.operation_checkpoint(self): break
        if not is_instance_valid(chunk) or chunk.is_queued_for_deletion() or _chunks.get(cell) != chunk: continue
        var enabled: bool = _get_chunk_distance(cell) <= COLLISION_RADIUS
        if not enabled:
            chunk.set_collision_active(false)
            continue
        chunk.begin_collision_install()
        while is_instance_valid(chunk) and not chunk.is_queued_for_deletion() and _chunks.get(cell) == chunk:
            var started: int = Time.get_ticks_usec()
            var done: bool = chunk.install_collision_batch(8)
            generation_statistics.collision_install_us += Time.get_ticks_usec() - started
            if scheduler != null: scheduler.record_operation(started)
            if done: break
            if scheduler != null and not await scheduler.operation_checkpoint(self): break
            if not is_instance_valid(chunk) or chunk.is_queued_for_deletion() or _chunks.get(cell) != chunk: break
            if _get_chunk_distance(cell) > COLLISION_RADIUS:
                chunk.set_collision_active(false)
                break
            if _get_chunk_distance(cell) == 0:
                chunk.set_collision_active(true)
                break
    _collision_updating = false

func _queue_lod_updates() -> void: # Queues retained chunks for bounded visual detail changes after the streaming centre moves.
    _pending_lod_updates.clear() # Discards stale LOD work from the previous centre.
    _pending_lod_index = 0 # Restarts sequential queue reading.
    for ring: int in range(VISUAL_RADIUS + 1): # Prioritizes nearby visual changes before distant rings.
        for offset_z: int in range(-ring, ring + 1): # Visits each row crossing the current square ring.
            for offset_x: int in range(-ring, ring + 1): # Visits each column crossing the current square ring.
                if maxi(absi(offset_x), absi(offset_z)) != ring: # Skips coordinates inside the current perimeter.
                    continue # Continues until reaching the active ring edge.
                var chunk_coordinate: Vector2i = _current_chunk_coordinate + Vector2i(offset_x, offset_z) # Converts the ring offset into absolute chunk space.
                if _chunks.has(chunk_coordinate) and _chunks[chunk_coordinate].get_lod_level() != _get_lod_level(ring): # Queue only retained chunks that actually need a tier change.
                    _pending_lod_updates.append(chunk_coordinate) # Queues near-to-far work without rebuilding unchanged tiers immediately.

func _apply_pending_lod_updates() -> void:
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        _profile__apply_pending_lod_updates()
        return
    var _profile_token = RuntimeProfiler.begin("decorations.lod")
    _profile__apply_pending_lod_updates()
    RuntimeProfiler.end(_profile_token)

func _profile__apply_pending_lod_updates() -> void: # Starts one bounded LOD consumer without admitting concurrent frame work.
    if _lod_updating or _pending_lod_index >= _pending_lod_updates.size(): return # Skip unchanged or already running LOD work.
    _lod_updating = true # Reserve the consumer before any scheduler yield.
    _apply_lod_updates_incremental(GenerationScheduler.instance) # Admit changed chunks through the shared engine-operation budget.

func _apply_lod_updates_incremental(scheduler: GenerationScheduler) -> void: # Updates actual changed tiers with stale-travel checks after admission.
    var updates_applied: int = 0 # Bound work when the synchronous fallback has no scheduler.
    while updates_applied < LOD_UPDATES_PER_FRAME and _pending_lod_index < _pending_lod_updates.size(): # Visit only pending actual changes.
        var cell: Vector2i = _pending_lod_updates[_pending_lod_index] # Capture a requested retained coordinate.
        _pending_lod_index += 1 # Consume the queue slot before yielding to other world work.
        if not _chunks.has(cell): continue # Ignore chunks unloaded after queue construction.
        var chunk: WorldDecorationChunk = _chunks[cell] # Retain the exact node identity across scheduler waits.
        var lod: int = _get_lod_level(_get_chunk_distance(cell)) # Resolve the current desired distance tier.
        if chunk.get_lod_level() == lod: continue # Avoid consuming operation admission for unchanged tiers.
        if scheduler != null and not await scheduler.operation_checkpoint(self): break # Separate changed chunks from every other costly generation operation.
        if not is_instance_valid(chunk) or chunk.is_queued_for_deletion() or not _chunks.has(cell) or _chunks[cell] != chunk: continue # Discard obsolete node identities after travel.
        lod = _get_lod_level(_get_chunk_distance(cell)) # Recompute desired detail after movement during admission.
        if chunk.get_lod_level() == lod: continue # Avoid updating a tier that became unnecessary while waiting.
        var started: int = Time.get_ticks_usec() # Measure first-visit buffers and subsequent mesh swaps alike.
        chunk.set_lod_level(lod) # Reuse persistent tree buffers and lazy cached rock batches.
        if scheduler != null: scheduler.record_operation(started) # Expose the remaining indivisible engine-operation cost.
        updates_applied += 1 # Count actual changed chunks rather than no-op queue entries.
    _lod_updating = false # Let the next frame consume remaining or newly queued changes.

func _build_incremental(cell: Vector2i, scheduler: GenerationScheduler):
    if not _terrain._height_sampler is SeamlessTerrainHeightSampler or not _terrain._water_level_sampler is SeamlessTerrainWaterLevelSampler:
        # Preserve custom/legacy terrain sampling rather than substituting production geography.
        await _build_custom_incremental(cell, scheduler)
        return
    scheduler.active_owner = self
    scheduler.active_priority = 0 if _get_chunk_distance(cell) <= COLLISION_RADIUS else 2
    var started: int = Time.get_ticks_usec()
    var reservations: DecorationReservationIndex = await DecorationReservationIndex.prepare(_sampler, cell, scheduler)
    generation_statistics.reservation_elapsed_us += Time.get_ticks_usec() - started
    if reservations == null or not is_inside_tree() or not _desired_chunks.has(cell):
        _building.erase(cell)
        return
    generation_statistics.reservation_cache_hits += int(reservations.cache_hit)
    while not scheduler.has_worker_room():
        await scheduler.frame_started
        if scheduler._closing or not is_inside_tree() or not _desired_chunks.has(cell):
            _building.erase(cell)
            return
    var surfaces: Dictionary = {}
    for z: int in range(-1, 2):
        for x: int in range(-1, 2):
            var coordinate := cell + Vector2i(x, z)
            if _terrain._surface_snapshots.has(coordinate): surfaces[coordinate] = _terrain._surface_snapshots[coordinate]
    var job := DecorationGenerationJob.new(cell, surfaces, reservations)
    if not scheduler.submit(self, job.generate, func(rows: Array):
        generation_statistics.placement_worker_us += job.generation_us
        generation_statistics.cache_hits += int(job.cache_hit)
        generation_statistics.snapshot_heights_reused += job.reused_heights
        _install_worker_decorations(cell, rows, scheduler)
    ):
        _building.erase(cell)
        _pending_chunks.append(cell)

func _build_custom_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> void:
    scheduler.active_owner = self
    scheduler.active_priority = 0 if _get_chunk_distance(cell) <= COLLISION_RADIUS else 2
    var placements := await _sampler.sample_chunk_incremental(cell, WorldDecorationMeshLibrary.BOULDER_VARIANT_COUNT, scheduler)
    var rows: Array = []
    for placement: WorldDecorationPlacement in placements:
        rows.append({"kind": placement.kind, "variant": placement.variant, "transform": placement.transform})
    await _install_worker_decorations(cell, rows, scheduler)

func _install_worker_decorations(cell: Vector2i, rows: Array, scheduler: GenerationScheduler) -> void:
    if not await scheduler.operation_checkpoint(self):
        _building.erase(cell)
        return
    if not is_inside_tree() or not _desired_chunks.has(cell) or _chunks.has(cell):
        _building.erase(cell)
        return
    var started: int = Time.get_ticks_usec()
    var chunk := WorldDecorationChunk.new()
    chunk.name = "DecorationChunk_%d_%d" % [cell.x, cell.y]
    chunk.position = _get_chunk_local_position(cell)
    add_child(chunk)
    var distance: int = _get_chunk_distance(cell)
    chunk.set_collision_player(_player)
    chunk.configure(DecorationGenerationJob.unpack(rows), _mesh_library, _get_lod_level(distance), Vector2(cell) * TerrainConfiguration.CHUNK_SIZE, _road_suppression)
    _chunks[cell] = chunk
    generation_statistics.visual_install_us += Time.get_ticks_usec() - started
    scheduler.record_operation(started)
    _building.erase(cell)
    if distance == 0:
        started = Time.get_ticks_usec()
        chunk.set_collision_active(true)
        generation_statistics.collision_install_us += Time.get_ticks_usec() - started
    elif distance <= COLLISION_RADIUS:
        _collision_pending[cell] = true

func _on_paths_ready(cell: Vector2i) -> void: # Queue retained-candidate filtering without destroying scenery chunks.
    var area: Rect2 = Rect2(Vector2(cell) * WorldPathNetwork.CHUNK_SIZE, Vector2.ONE * WorldPathNetwork.CHUNK_SIZE).grow(32) # Include adjacent road shoulders.
    for z: int in range(-1, 2): # Visit neighboring candidate ownership regions.
        for x: int in range(-1, 2): # Include road shoulders crossing chunk edges.
            var affected: Vector2i = cell + Vector2i(x, z) # Resolve the affected decoration coordinate.
            if not _chunks.has(affected) and not _building.has(affected): continue # New chunks filter current roads during initial installation.
            _path_dirty[affected] = _path_dirty[affected].merge(area) if _path_dirty.has(affected) else area # Coalesce repeated notifications into one pending neighborhood.

func _road_suppression(position: Vector2) -> float: # Supplies the authoritative completed-road mask to retained placements.
    return TerrainPathSampler.get_grass_suppression(position, _terrain) # Keep decoration and ground-cover clearances aligned.

func _refresh_dirty_paths() -> void: # Start one cooperative road-filtering consumer at a time.
    if _path_refreshing or _path_dirty.is_empty(): return # Preserve coalescing while the previous consumer yields.
    _path_refreshing = true # Reserve the consumer before starting asynchronous work.
    _refresh_paths_incremental(GenerationScheduler.instance) # Update retained candidates within shared generation slices.

func _refresh_paths_incremental(scheduler: GenerationScheduler) -> void: # Filter only notified road neighborhoods without terrain or density resampling.
    for cell: Vector2i in _path_dirty.keys(): # Snapshot pending coordinates while later notifications remain queued.
        if _building.has(cell): continue # Let initial installation establish current road membership first.
        var area: Rect2 = _path_dirty[cell] # Capture this coordinate's coalesced dirty region.
        _path_dirty.erase(cell) # Preserve notifications arriving during yields as subsequent work.
        if not _chunks.has(cell): continue # Ignore unloaded coordinates.
        var chunk: WorldDecorationChunk = _chunks[cell] # Preserve chunk identity across scheduler waits.
        var valid: bool = true # Track whether candidate work survives travel and teardown.
        for index: int in range(chunk.candidate_count()): # Visit immutable candidate positions without procedural sampling.
            if scheduler != null and not await scheduler.checkpoint(self): # Respect pause state and the shared CPU budget.
                valid = false # Stop processing an invalid scheduler owner.
                break # Unwind this coordinate's update.
            if not is_instance_valid(chunk) or chunk.is_queued_for_deletion() or not chunk.is_inside_tree(): # Reject chunks unloaded during a yield.
                valid = false # Avoid stale instance work.
                break # Stop this candidate pass.
            chunk.refresh_path_candidate(index, area, _road_suppression) # Query only candidates in the affected neighborhood.
        if not valid or not chunk.paths_need_commit(): continue # Avoid invalid or unchanged rendering operations.
        if scheduler != null and not await scheduler.operation_checkpoint(self): break # Share changed-batch admission with terrain and LOD installation.
        if not is_instance_valid(chunk) or chunk.is_queued_for_deletion() or not chunk.is_inside_tree(): continue # Recheck identity after admission yields.
        var started: int = Time.get_ticks_usec() # Measure the indivisible visible and physical membership update.
        chunk.commit_path_visibility() # Preserve the chunk and unaffected physical owners.
        if scheduler != null: scheduler.record_operation(started) # Expose upload and collider update cost.
    _path_refreshing = false # Allow later coalesced notifications to start a new pass.

func _initialize_incremental(spawn: Vector2, scheduler: GenerationScheduler):
    scheduler.active_owner = self
    scheduler.active_priority = 0 # Nearby tree visuals should not wait behind distant landmark and population work.
    var library = WorldDecorationMeshLibrary.new(true)
    await library.initialize_incremental(scheduler)
    if not is_inside_tree() or not await scheduler.checkpoint(self): return
    initialize(_terrain,_player,spawn,library)
    _initializing = false

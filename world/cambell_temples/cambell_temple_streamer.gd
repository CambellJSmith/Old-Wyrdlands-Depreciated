extends Node3D # Streams rare Cambell temple POIs independently from story and save ownership.
class_name CambellTempleStreamer # Composes deterministic temple planning, geometry, rebasing and discovery.

signal temple_discovered(temple_id: String) # Reports only stable temple identity so story progression remains decoupled from world generation.
signal temple_marker_discovered(id: String, title: String, point: Vector2, kind: String) # Publishes explored temple coordinates through the existing persistent map API.

const STREAM_RADIUS: int = 1 # Keeps neighbouring large provinces available near ownership-cell boundaries.
const DISCOVERY_RADIUS: float = 48.0 # Advances discovery only after the player enters the temple grounds.
const INVALID_CELL: Vector2i = Vector2i(2147483647, 2147483647) # Forces an initial streaming refresh.
var _cells: Dictionary = {} # Retains loaded temple roots and explicit empty province results.
var _pending: Array[Vector2i] = [] # Queues unknown provinces from near to far.
var _discovered: Dictionary[String, bool] = {} # Prevents repeated discovery signals during the current game session.
var _centre: Vector2i = INVALID_CELL # Tracks the player's current absolute temple province.
var _building: bool = false # Prevents overlapping scheduled temple construction.
var _elapsed: float = 0.0 # Throttles streaming and discovery distance checks.
var _sampler: CambellTempleSampler # Shares deterministic temple plans with clearing consumers.
@onready var _terrain: InfiniteTerrain = $"../Terrain" # Resolves terrain and floating-origin conversion.
@onready var _player: FirstPersonPlayer = $"../../DynamicEntities/Player" # Resolves the exterior player being followed.

@onready var _story: LocketStory = get_node_or_null("../../LocketStory") as LocketStory

func _ready() -> void: # Connects temple streaming to the existing world lifecycle.
    if _story != null: _story.temple_permission_changed.connect(_refresh_access)
    _ensure_sampler() # Establishes shared placement even if another reservation consumer reached this provider before ready.
    _terrain.origin_shifted.connect(_update_origin_positions) # Rebases retained temples only when the floating origin changes.

func prepare_landmark_reservations(area: Rect2, scheduler: GenerationScheduler) -> void: # Implements the generic large-landmark reservation provider interface.
    var sampler: CambellTempleSampler = _ensure_sampler() # Makes the provider independent from sibling ready-order details.
    if sampler == null: return # Leaves isolated incomplete scene fixtures unaffected when no terrain exists.
    await sampler.prepare_area(area, scheduler) # Budgets temple planning before existing scenery consumers query shared clearings.

func landmark_reservation_shapes() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var sampler := _ensure_sampler()
    if sampler == null: return result
    for cell: Vector2i in sampler._cache:
        var definition: Dictionary = sampler._cache[cell]
        if not definition.is_empty():
            result.append({"kind": "circle", "origin": definition.position, "radius": CambellTempleSampler.CLEARING_RADIUS, "padded": true, "domain": Rect2(Vector2(cell) * CambellTempleSampler.CELL_SIZE, Vector2.ONE * CambellTempleSampler.CELL_SIZE)})
    return result

func is_landmark_clearing(point: Vector2, padding: float = 0.0) -> bool: # Implements the generic synchronous clearing-provider interface.
    var sampler: CambellTempleSampler = _ensure_sampler() # Resolves placement lazily for early synchronous scenery queries.
    return sampler != null and sampler.is_clearing(point, padding) # Delegates deterministic footprint ownership without exposing sampler type to consumers.

func _ensure_sampler() -> CambellTempleSampler: # Resolves the shared sampler safely before or after this node's ready callback.
    if _sampler != null: return _sampler # Reuses the established per-terrain cache.
    if _terrain == null: # Handles reservation queries arriving before onready variables have been assigned.
        var terrain_node: Node = get_node_or_null("../Terrain") # Resolves the sibling terrain through scene composition only when necessary.
        if terrain_node is InfiniteTerrain: _terrain = terrain_node as InfiniteTerrain # Captures the authoritative terrain without duplicating ownership.
    if _terrain == null: return null # Supports isolated scene inspection without a complete world hierarchy.
    _sampler = CambellTempleSampler.for_terrain(_terrain) # Shares one deterministic temple cache across streaming and clearings.
    return _sampler # Returns the established sampler to the caller.

func _process(delta: float) -> void: # Streams and discovers temples only during active exterior gameplay.
    if not _player.is_physics_processing() or _terrain.get_loaded_chunk_count() == 0: return # Avoids work during loading, interiors and paused exterior ownership.
    _elapsed += delta # Accumulates time for one bounded world update.
    if _elapsed >= 0.25: # Refreshes world position four times per second rather than every frame.
        _elapsed = 0.0 # Restarts the bounded streaming tick.
        var world: Vector3 = _terrain.local_to_world_position(_player.global_position) # Reads stable absolute player coordinates across rebases.
        var point: Vector2 = Vector2(world.x, world.z) # Converts the player position into horizontal world space.
        var centre: Vector2i = Vector2i((point / CambellTempleSampler.CELL_SIZE).floor()) # Resolves the player's temple province.
        if centre != _centre: # Rebuilds the retained province set only after crossing a province boundary.
            _centre = centre # Stores the new ownership province.
            _refresh() # Queues newly relevant temple plans and releases obsolete scenery.
        _check_discoveries(point) # Reports entry into already streamed temple grounds independently from map discovery.
    if _pending.is_empty() or _building: return # Avoids redundant or overlapping construction work.
    var cell: Vector2i = _pending.pop_front() # Starts the nearest unknown temple province.
    if GenerationScheduler.instance == null: # Supports isolated previews and deterministic tests without the live scheduler.
        _build_cell(cell) # Builds the complete province synchronously.
    else: # Shares live world-generation admission and cancellation.
        _building = true # Reserves the single temple builder before yielding.
        _build_incremental(cell, GenerationScheduler.instance) # Budgets placement work before mesh allocation.

func _refresh() -> void: # Retains a bounded square of temple provinces around the player.
    _pending.clear() # Discards work queued for the previous streaming centre.
    for key: Variant in _cells.keys(): # Visits a snapshot of retained province identities.
        var cell: Vector2i = key # Temple cells always use absolute Vector2i ownership keys.
        if maxi(absi(cell.x - _centre.x), absi(cell.y - _centre.y)) > STREAM_RADIUS: # Identifies provinces outside the retained neighbourhood.
            if is_instance_valid(_cells[key]): _cells[key].queue_free() # Releases complete temple rendering and collision.
            _cells.erase(key) # Releases empty-province results as well as real roots.
    for ring: int in range(STREAM_RADIUS + 1): # Visits square rings in near-to-far order.
        for z: int in range(-ring, ring + 1): # Visits every row on the current ring.
            for x: int in range(-ring, ring + 1): # Visits every column on the current ring.
                if maxi(absi(x), absi(z)) != ring: continue # Skips coordinates inside the current perimeter.
                var cell: Vector2i = _centre + Vector2i(x, z) # Resolves the absolute temple province.
                if not _cells.has(cell): _pending.append(cell) # Queues only unknown completed results.

func _build_cell(cell: Vector2i) -> void: # Publishes one synchronous temple province.
    var definition: Dictionary = _sampler.sample_cell(cell) # Reads the deterministic accepted or empty temple plan.
    _cells[cell] = null if definition.is_empty() else _install(definition) # Retains empty provinces without allocating scene nodes.

func _build_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> void: # Budgets placement and admits the final temple allocation.
    scheduler.active_owner = self # Associates cancellable procedural work with this streamer.
    scheduler.active_priority = 3 # Keeps terrain, collision and denser nearby gameplay systems ahead of rare temples.
    var definition: Dictionary = await _sampler.sample_cell_incremental(cell, scheduler) # Resolves the broad site cooperatively.
    if not is_inside_tree() or _cells.has(cell) or not _in_range(cell): # Rejects stale work after travel or teardown.
        _building = false # Releases the builder guard.
        return # Avoids installing obsolete temple scenery.
    if not definition.is_empty(): # Requests expensive-operation admission only for an accepted temple.
        if not await scheduler.operation_checkpoint(self): # Shares mesh and trimesh allocation with existing world streamers.
            _building = false # Releases the guard after cancellation.
            return # Leaves incomplete work unpublished.
        if not _in_range(cell) or _cells.has(cell): # Rechecks membership after operation admission yielded.
            _building = false # Releases the guard after travel.
            return # Discards obsolete allocation cleanly.
    var started: int = Time.get_ticks_usec() # Measures the indivisible temple mesh and collision installation.
    _cells[cell] = null if definition.is_empty() else _install(definition) # Publishes only the final complete province result.
    scheduler.record_operation(started) # Records temple allocation in the existing generation diagnostics.
    _building = false # Allows the next queued province to begin.

func _in_range(cell: Vector2i) -> bool: # Checks current retention membership after asynchronous waits.
    return maxi(absi(cell.x - _centre.x), absi(cell.y - _centre.y)) <= STREAM_RADIUS # Uses the same square-ring rule as refresh.

func _install(definition: Dictionary) -> Node3D: # Creates and places one complete temple root.
    var root: Node3D = CambellTempleGeometry.new().build(_sampler, definition, _story == null or not _story.has_temple_permission()) # Builds one batched monument with static collision.
    root.position = _terrain.world_to_local_position(root.get_meta("world_position")) # Places it through authoritative floating-origin conversion.
    root.rotation.y = float(definition["yaw"]) # Applies the sampled temple heading to rendering and collision together.
    add_child(root) # Couples temple lifetime to this streamer.
    var watch := CambellTempleGuardWatch.new()
    watch.configure(_terrain,_player,_story,get_node_or_null("../../Dialogue Interaction") as DialogueInteraction,definition)
    root.add_child(watch) # Couple guard lifetime to temple streaming without rotating their absolute routes.
    return root # Returns the complete retained POI root.

func _refresh_access(granted: bool) -> void:
    for root: Node3D in _cells.values():
        if is_instance_valid(root): CambellTempleGeometry.set_boarded(root, not granted)

func _check_discoveries(player_point: Vector2) -> void: # Detects physical entry into streamed temple grounds without procedural searching.
    for root: Node3D in _cells.values(): # Visits only already streamed accepted temple roots.
        if not is_instance_valid(root) or not root.has_meta("temple_id") or not root.has_meta("world_position"): continue # Skips empty, pending or malformed results.
        var temple_id: String = String(root.get_meta("temple_id")) # Reads the stable quest identity from generated metadata.
        if _discovered.has(temple_id): continue # Emits each temple discovery at most once during this session.
        var world: Vector3 = root.get_meta("world_position") # Reads absolute temple coordinates independent from floating origin.
        if player_point.distance_squared_to(Vector2(world.x, world.z)) > DISCOVERY_RADIUS * DISCOVERY_RADIUS: continue # Requires actual entry into the monument grounds.
        _discovered[temple_id] = true # Locks the discovery before emitting to prevent re-entrant duplicates.
        temple_discovered.emit(temple_id) # Lets the composed quest service decide whether this discovery advances story state.
        temple_marker_discovered.emit(temple_id, String(root.get_meta("poi_title", "Temple Of Cambell")), Vector2(world.x, world.z), "temple") # Persists the explored shrine through the existing exploration-map marker API.

func _update_origin_positions() -> void: # Repositions retained temple roots after a floating-origin shift.
    for root: Node3D in _cells.values(): # Visits accepted streamed temple roots only.
        if is_instance_valid(root): root.position = _terrain.world_to_local_position(root.get_meta("world_position")) # Preserves absolute temple positions across rebases.

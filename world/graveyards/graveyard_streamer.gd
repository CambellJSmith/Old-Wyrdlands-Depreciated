extends Node3D # Streams cemetery POIs independently from terrain and actor ownership.
class_name GraveyardStreamer # Composes graveyard planning and geometry into the active world.

const STREAM_RADIUS: int = 1 # Bounds retained wilderness cemetery regions.
const INVALID_CELL: Vector2i = Vector2i(2147483647, 2147483647) # Forces an initial region refresh.
var _cells: Dictionary = {} # Retains loaded POIs and explicit empty regional results.
var _pending: Array[Vector2i] = [] # Queues unknown regions from near to far.
var _centre: Vector2i = INVALID_CELL # Tracks the current absolute streaming region.
var _building: bool = false # Prevents overlapping scheduled scenery construction.
var _elapsed: float = 0.0 # Throttles world-position and region checks.
var _sampler: GraveyardSampler # Shares the cemetery's deterministic plan cache.
@onready var _terrain: InfiniteTerrain = $"../Terrain" # Resolves terrain and floating-origin conversion.
@onready var _player: FirstPersonPlayer = $"../../DynamicEntities/Player" # Resolves the exterior player being followed.

func _ready() -> void: # Connects scenery to the existing terrain lifecycle.
    _sampler = GraveyardSampler.for_terrain(_terrain) # Shares placement reservations with decoration and vegetation.
    _terrain.origin_shifted.connect(_update_origin_positions) # Rebases retained POIs only when the world origin changes.

func ensure_starting_graveyard() -> Node3D: # Builds the guaranteed starting POI before player activation.
    if _cells.has("starting"): return _cells["starting"] # Reuses the existing special cemetery.
    var root: Node3D = _install(GraveyardLayout.starting_definition()) # Recreates the unique open grave and blast debris.
    _cells["starting"] = root # Gives the special POI a stable identity separate from wilderness regions.
    return root # Allows startup to guarantee cemetery visuals and collision.

func _process(delta: float) -> void: # Streams graveyards only while the exterior player is active.
    if not _player.is_physics_processing() or _terrain.get_loaded_chunk_count() == 0: return # Waits for terrain-backed loading to finish.
    _elapsed += delta # Accumulates time for bounded streaming updates.
    if _elapsed >= 0.2: # Refreshes retained regions on a throttled tick.
        _elapsed = 0.0 # Resets the streaming tick.
        var world: Vector3 = _terrain.local_to_world_position(_player.global_position) # Reads absolute player coordinates across rebases.
        var centre: Vector2i = Vector2i((Vector2(world.x, world.z) / GraveyardSampler.CELL_SIZE).floor()) # Resolves the owning world region.
        if centre != _centre: # Refreshes only when region membership changes.
            _centre = centre # Stores the new streaming region.
            _refresh() # Adds new region work and removes obsolete scenery.
    if _pending.is_empty() or _building: return # Avoids redundant or overlapping construction.
    var cell: Vector2i = _pending.pop_front() # Starts the nearest unknown region.
    if GenerationScheduler.instance == null: # Supports detached previews without the scheduler.
        _build_cell(cell) # Builds a complete cemetery synchronously.
    else: # Shares live world generation admission.
        _building = true # Reserves the asynchronous builder before yielding.
        _build_incremental(cell, GenerationScheduler.instance) # Budgets site checks and geometry installation.

func _refresh() -> void: # Retains a bounded near-to-far set of cemetery POIs.
    _pending.clear() # Discards queued work belonging to the previous centre.
    for key: Variant in _cells.keys(): # Visits a snapshot of retained region identities.
        var cell: Vector2i = Vector2i.ZERO if key is String else key # Treats the starting cemetery as an origin-region POI.
        if maxi(absi(cell.x - _centre.x), absi(cell.y - _centre.y)) > STREAM_RADIUS: # Identifies scenery outside retained streaming range.
            if is_instance_valid(_cells[key]): _cells[key].queue_free() # Releases the complete scenery and collision root.
            _cells.erase(key) # Releases empty-region results as well as real POIs.
    if maxi(absi(_centre.x), absi(_centre.y)) <= STREAM_RADIUS: ensure_starting_graveyard() # Rebuilds the starting POI when returning to its province.
    for ring: int in range(STREAM_RADIUS + 1): # Visits region rings in near-to-far order.
        for z: int in range(-ring, ring + 1): # Visits the ring's rows.
            for x: int in range(-ring, ring + 1): # Visits the ring's columns.
                if maxi(absi(x), absi(z)) != ring: continue # Skips coordinates inside the current ring.
                var cell: Vector2i = _centre + Vector2i(x, z) # Resolves absolute cemetery ownership.
                if not _cells.has(cell): _pending.append(cell) # Queues only unknown regions.

func _build_cell(cell: Vector2i) -> void: # Publishes one complete synchronous regional result.
    var definition: Dictionary = _sampler.sample_cell(cell) # Reads a deterministic dry cemetery plan.
    _cells[cell] = null if definition.is_empty() else _install(definition) # Retains empty results without allocating scenery.

func _build_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> void: # Budgets cemetery planning and admits its combined scenery allocation.
    scheduler.active_owner = self # Associates cancellable world work with this streamer.
    scheduler.active_priority = 2 # Gives nearby terrain collision priority over distant cemetery scenery.
    var definition: Dictionary = await _sampler.sample_cell_incremental(cell, scheduler) # Checks candidate sites cooperatively.
    if not is_inside_tree() or _cells.has(cell) or not _in_range(cell): # Rejects stale work after travel or teardown.
        _building = false # Releases the builder guard.
        return # Avoids installing obsolete POIs.
    if not definition.is_empty(): # Requests allocation admission only for accepted cemetery sites.
        if not await scheduler.operation_checkpoint(self): # Shares expensive mesh and collision admission with other streamers.
            _building = false # Releases the guard after cancellation.
            return # Leaves incomplete regional work unpublished.
        if not _in_range(cell) or _cells.has(cell): # Rechecks streaming membership after admission yielded.
            _building = false # Releases the guard after travel.
            return # Discards obsolete allocation.
    if definition.is_empty(): _cells[cell] = null
    else:
        var scenery: Node3D = await GraveyardGeometry.new().build_incremental(_sampler, definition, scheduler)
        if scenery != null:
            if not is_inside_tree() or not _in_range(cell) or _cells.has(cell): scenery.free()
            else:
                scenery.position = _terrain.world_to_local_position(scenery.get_meta("world_position"))
                add_child(scenery)
                _cells[cell] = scenery
    _building = false

func _in_range(cell: Vector2i) -> bool: # Checks current streaming membership after asynchronous waits.
    return maxi(absi(cell.x - _centre.x), absi(cell.y - _centre.y)) <= STREAM_RADIUS # Uses the same square-ring retention rule.

func _install(definition: Dictionary) -> Node3D: # Composes complete scenery with stable world-position metadata.
    var root: Node3D = GraveyardGeometry.new().build(_sampler, definition) # Builds one batched cemetery and its solid scenery.
    root.position = _terrain.world_to_local_position(root.get_meta("world_position")) # Places the root through authoritative origin conversion.
    add_child(root) # Couples scenery lifetime to this streamer.
    return root # Returns the complete POI root for retention.

func _update_origin_positions() -> void: # Repositions retained cemetery roots after floating-origin movement.
    for root: Node3D in _cells.values(): # Visits existing scenery roots only.
        if is_instance_valid(root): root.position = _terrain.world_to_local_position(root.get_meta("world_position")) # Preserves absolute POI positions across rebases.

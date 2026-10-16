extends RefCounted # Samples reproducible cemetery POIs on suitable dry terrain.
class_name GraveyardSampler # Shares cached graveyard plans with streaming and scenery exclusions.

const CELL_SIZE: float = 768.0 # Spreads wilderness graveyards across exploration regions.
const CHANCE: float = 0.65 # Leaves some world regions without a cemetery.
const ATTEMPTS: int = 16 # Bounds candidate searches in difficult terrain.
const LANDMARK_RESERVATION_GROUP: StringName = &"world_landmark_reservations" # Lets independent large landmarks join existing scenery clearing without sampler dependencies.
static var _shared: Dictionary = {} # Retains samplers only while their terrain remains alive.
var _terrain: InfiniteTerrain # Supplies authoritative ground and water queries.
var _ground: CampSampler # Grounds grave geometry on the rendered terrain triangles.
var _shrines: WayshrineSampler # Reuses settlement and shrine obstruction checks without road-generation recursion.
var _cache: Dictionary[Vector2i, Dictionary] = {} # Remembers accepted and rejected regional samples.

static func for_terrain(terrain: InfiniteTerrain) -> GraveyardSampler: # Returns one bounded plan cache for the current world.
    for key: int in _shared.keys(): # Visits the existing terrain registrations.
        if _shared[key]["terrain"].get_ref() == null: _shared.erase(key) # Releases registrations belonging to freed games.
    var identity: int = terrain.get_instance_id() # Identifies the authoritative terrain instance.
    if not _shared.has(identity): _shared[identity] = {"terrain": weakref(terrain), "sampler": GraveyardSampler.new(terrain)} # Creates a private sampler for this terrain.
    return _shared[identity]["sampler"] # Reuses identical plans across geometry and clearing consumers.

func _init(terrain: InfiniteTerrain) -> void: # Captures world services without owning scene nodes.
    _terrain = terrain # Retains the active sampling interface.
    _ground = CampSampler.for_terrain(terrain) # Reuses exact terrain-triangle grounding.
    _shrines = WayshrineSampler.for_terrain(terrain) # Reuses the existing deterministic landmark dependencies.

var _reservation_filter := ReservationCandidateFilter.new()

func _reservation_sites(cell: Vector2i) -> PackedVector2Array:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("graveyard:%d:%d:%d" % [TerrainHeightSampler.WORLD_SEED, cell.x, cell.y])
    var result := PackedVector2Array()
    if rng.randf() < CHANCE:
        for attempt: int in range(ATTEMPTS):
            result.append(Vector2(cell) * CELL_SIZE + Vector2(rng.randf_range(64.0, CELL_SIZE - 64.0), rng.randf_range(64.0, CELL_SIZE - 64.0)))
    return result

func may_reserve(point: Vector2, padding: float = 0.0) -> bool:
    var cell := Vector2i((point / CELL_SIZE).floor())
    if _cache.has(cell):
        var definition: Dictionary = _cache[cell]
        return not definition.is_empty() and point.distance_squared_to(Vector2(definition.position)) < pow(GraveyardLayout.CLEARING_RADIUS + padding, 2.0)
    return _reservation_filter.touches(point, GraveyardLayout.CLEARING_RADIUS + padding, cell, _reservation_sites)

func may_reserve_area(area: Rect2, cell: Vector2i, padding: float = 32.0) -> bool:
    return _reservation_filter.touches_area(area, GraveyardLayout.CLEARING_RADIUS + padding, cell, _reservation_sites)

func sample_cell(cell: Vector2i) -> Dictionary: # Resolves a complete deterministic plan synchronously when required.
    if _cache.has(cell): return _cache[cell] # Avoids repeating procedural checks for known cells.
    var rng: RandomNumberGenerator = _random(cell) # Recreates the cell's independent random sequence.
    var result: Dictionary = {} # Represents a region without a usable graveyard.
    if rng.randf() < CHANCE: # Applies the region's cemetery probability.
        for attempt: int in range(ATTEMPTS): # Tries a bounded sequence of candidate sites.
            var point: Vector2 = _candidate(cell, rng) # Keeps cemetery footprints inside their owning cells.
            if _suitable(point): # Requires the complete site to be dry, gentle, and unobstructed.
                result = _definition(point, rng) # Captures the accepted layout and heading.
                break # Stops after the first suitable deterministic site.
    _remember(cell, result) # Stores accepted or empty results in the bounded cache.
    return result # Supplies the same definition to all world consumers.

class PendingPlan extends RefCounted:
    signal finished(result: Dictionary)

var _pending_plans: Dictionary[Vector2i, PendingPlan] = {}

func sample_cell_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> Dictionary:
    if _cache.has(cell): return _cache[cell]
    var owner: Node = scheduler.active_owner
    var priority: int = scheduler.active_priority
    if _pending_plans.has(cell):
        var shared: Dictionary = await _pending_plans[cell].finished
        scheduler.active_owner = owner if is_instance_valid(owner) else null
        scheduler.active_priority = priority
        return shared
    var pending := PendingPlan.new()
    _pending_plans[cell] = pending
    var result: Dictionary = await _sample_cell_incremental(cell, scheduler)
    _pending_plans.erase(cell)
    pending.finished.emit(result)
    scheduler.active_owner = owner if is_instance_valid(owner) else null
    scheduler.active_priority = priority
    return result

func _sample_cell_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> Dictionary: # Budgets the same candidate sequence through the shared scheduler.
    if _cache.has(cell): return _cache[cell] # Reuses existing complete plans.
    var rng: RandomNumberGenerator = _random(cell) # Matches synchronous random consumption exactly.
    var result: Dictionary = {} # Retains a rejected region explicitly.
    if rng.randf() < CHANCE: # Matches the synchronous probability decision.
        for attempt: int in range(ATTEMPTS): # Searches identical candidate sites.
            if not await scheduler.checkpoint(): return {} # Cancels incomplete planning without caching rejection.
            var point: Vector2 = _candidate(cell, rng) # Generates the next deterministic site.
            if await _suitable_incremental(point, scheduler): # Checks every terrain probe cooperatively.
                result = _definition(point, rng) # Matches the synchronous accepted layout.
                break # Stops at the first suitable site.
    _remember(cell, result) # Publishes only a completed plan.
    return result # Returns the complete deterministic regional result.

func prepare_area(area: Rect2, scheduler: GenerationScheduler) -> void: # Prepares cemetery and registered large-landmark reservations before asynchronous scenery sampling.
    var first: Vector2i = Vector2i((area.position / CELL_SIZE).floor()) # Resolves the first intersecting ownership region.
    var last: Vector2i = Vector2i((area.end / CELL_SIZE).floor()) # Resolves the last intersecting ownership region.
    for z: int in range(first.y, last.y + 1): # Visits each intersecting region row.
        for x: int in range(first.x, last.x + 1): # Visits each intersecting region column.
            var cell := Vector2i(x, z)
            if may_reserve_area(area, cell):
                await sample_cell_incremental(cell, scheduler) # Only plan sites that can overlap this scenery.
    for owner: Node in _landmark_reservation_owners(): # Visits independently composed large-landmark reservation providers.
        if owner.has_method("prepare_landmark_reservations"): # Accepts only the small reservation-provider interface.
            await owner.call("prepare_landmark_reservations", area, scheduler) # Budgets provider planning without importing or coupling its sampler type.

func is_clearing(point: Vector2, padding: float = 0.0) -> bool: # Reports whether scenery would intrude on a cemetery or registered large landmark.
    if is_graveyard_clearing(point, padding): return true # Preserves existing cemetery reservations unchanged.
    for owner: Node in _landmark_reservation_owners(): # Queries independent large-landmark reservation providers only when a cemetery did not match.
        if owner.has_method("is_landmark_clearing") and bool(owner.call("is_landmark_clearing", point, padding)): return true # Keeps existing scenery consumers unaware of provider implementation types.
    return false # Reports that no registered static landmark reserves this point.

func is_graveyard_clearing(point: Vector2, padding: float = 0.0) -> bool: # Reports only cemetery reservations so other landmark samplers can avoid graveyards without recursion.
    if GraveyardLayout.is_start_clearing(point, padding): return true # Reserves the special cemetery even before its visuals exist.
    if not may_reserve(point, padding): return false
    var cell: Vector2i = Vector2i((point / CELL_SIZE).floor()) # Resolves the candidate's owning cemetery region.
    var definition: Dictionary = sample_cell(cell) # Reuses the deterministic regional plan.
    return not definition.is_empty() and point.distance_squared_to(definition["position"]) < pow(GraveyardLayout.CLEARING_RADIUS + padding, 2.0) # Keeps cemetery ground unobstructed.

func ground_height(point: Vector2) -> float: # Exposes exact triangle grounding to geometry without exposing sampler internals.
    return _ground.ground_height(point) # Matches the visible and collidable ground grid.

func _landmark_reservation_owners() -> Array[Node]: # Finds optional clearing providers without introducing script-class dependency cycles.
    if not is_instance_valid(_terrain) or not _terrain.is_inside_tree(): return [] # Keeps isolated sampler tests independent from scene composition.
    return _terrain.get_tree().get_nodes_in_group(LANDMARK_RESERVATION_GROUP) # Uses scene composition rather than sampler imports to extend clearing policy.

func _random(cell: Vector2i) -> RandomNumberGenerator: # Creates a random stream independent of other POI systems.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Allocates a private candidate sequence.
    rng.seed = hash("graveyard:%d:%d:%d" % [TerrainHeightSampler.WORLD_SEED, cell.x, cell.y]) # Makes cemetery locations reproducible across unloading.
    return rng # Returns the initialized sequence.

func _candidate(cell: Vector2i, rng: RandomNumberGenerator) -> Vector2: # Samples a site safely inside its cell.
    return Vector2(cell) * CELL_SIZE + Vector2(rng.randf_range(64.0, CELL_SIZE - 64.0), rng.randf_range(64.0, CELL_SIZE - 64.0)) # Leaves clearance for layout and vegetation padding.

func _definition(point: Vector2, rng: RandomNumberGenerator) -> Dictionary: # Captures accepted cemetery appearance and POI identity.
    return {"position": point, "yaw": rng.randf_range(0.0, TAU), "seed": rng.randi(), "columns": rng.randi_range(3, 5), "rows": rng.randi_range(2, 4), "starting": false, "title": "Graveyard"} # Keeps ordinary graveyards closed and varied.

func _remember(cell: Vector2i, definition: Dictionary) -> void: # Keeps repeated world travel from growing the plan cache indefinitely.
    CacheEviction.make_room(_cache, 256) # Evicts old regions progressively through the shared cache utility.
    _cache[cell] = definition # Stores both accepted and empty complete results.

func _probe(point: Vector2) -> bool: # Rejects water, lava, existing POIs, settlements, and static wilderness paths.
    return not GraveyardLayout.is_start_clearing(point, 24.0) and not _terrain.has_water_at(point) and not BiomeProfile.is_lava(point) and not BiomeProfile.is_waterfall_gap(point) and not _ground.is_clearing(point) and not _shrines.is_clearing(point, 3.0) and not _shrines._settlement_obstruction(point) and TerrainPathSampler.get_wilderness_grass_suppression(point) <= 0.1 # Uses deterministic upstream plans without generating cemetery-dependent roads.

func _suitable(point: Vector2) -> bool: # Checks the complete graveyard footprint rather than just its centre.
    var low: float = INF # Tracks the lowest sampled ground.
    var high: float = -INF # Tracks the highest sampled ground.
    for z: int in range(-3, 4): # Covers the full plot depth and its edge.
        for x: int in range(-3, 4): # Covers the full plot width and its edge.
            var probe: Vector2 = point + Vector2(x, z) * 4.0 # Samples the rotated layout's enclosing footprint.
            if not _probe(probe): return false # Rejects any obstructed portion of the cemetery.
            var height: float = ground_height(probe) # Reads exact rendered ground.
            low = minf(low, height) # Extends the site's lower elevation bound.
            high = maxf(high, height) # Extends the site's upper elevation bound.
            if high - low > 1.4: return false # Rejects steep or uneven cemetery sites.
    return true # Accepts a completely checked dry site.

func _suitable_incremental(point: Vector2, scheduler: GenerationScheduler) -> bool: # Mirrors synchronous suitability with cooperative upstream planning.
    var low: float = INF # Tracks the same lower elevation bound.
    var high: float = -INF # Tracks the same upper elevation bound.
    for z: int in range(-3, 4): # Covers the same footprint rows.
        for x: int in range(-3, 4): # Covers the same footprint columns.
            if not await scheduler.checkpoint(): return false # Shares generation time with other world systems.
            var probe: Vector2 = point + Vector2(x, z) * 4.0 # Matches the synchronous terrain probe.
            var camp_cell: Vector2i = Vector2i((probe / CampSampler.CELL_SIZE).floor()) # Identifies the upstream camp reservation.
            if _ground.may_reserve(probe, 0.0):
                await _ground.sample_cell_incremental(camp_cell, scheduler) # Resolves camp terrain checks cooperatively.
            var shrine_cell: Vector2i = Vector2i((probe / WayshrineSampler.CELL_SIZE).floor()) # Identifies the upstream shrine reservation.
            if _shrines.may_reserve(probe, 3.0):
                await _shrines.sample_cell_incremental(shrine_cell, scheduler) # Resolves shrine terrain checks cooperatively.
            if await _shrines._settlement_obstruction_incremental(probe, scheduler): return false # Resolves settlement exclusions cooperatively.
            if not _probe(probe): return false # Applies identical completed upstream checks.
            var height: float = ground_height(probe) # Reads the same terrain triangle height.
            low = minf(low, height) # Extends the lower bound identically.
            high = maxf(high, height) # Extends the upper bound identically.
            if high - low > 1.4: return false # Matches synchronous slope rejection.
    return true # Accepts only the same completely checked footprint.

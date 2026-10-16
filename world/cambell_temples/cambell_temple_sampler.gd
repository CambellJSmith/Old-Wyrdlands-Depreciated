extends RefCounted # Samples rare ancient Cambell temple sites on broad, stable terrain.
class_name CambellTempleSampler # Shares deterministic temple plans with streaming and scenery exclusions.

const CELL_SIZE: float = 2048.0 # Gives each temple candidate a large exploration province.
const CHANCE: float = 0.42 # Leaves most provinces without a temple so discoveries remain significant.
const ATTEMPTS: int = 12 # Bounds terrain work in difficult provinces.
const CLEARING_RADIUS: float = 54.0 # Reserves the complete monument and approach around accepted sites.
const CANDIDATE_MARGIN: float = 96.0 # Prevents temple clearings from crossing ownership-cell boundaries.
const FOOTPRINT_STEP: float = 8.0 # Samples the broad temple footprint without excessive terrain queries.
const FOOTPRINT_RADIUS: int = 4 # Covers a sixty-four metre square around the candidate centre.
const MAX_HEIGHT_RANGE: float = 2.4 # Requires a broad, gently varying foundation for monumental stonework.
static var _shared: Dictionary = {} # Retains one bounded sampler cache per live terrain instance.
var _terrain: InfiniteTerrain # Supplies authoritative water and terrain queries.
var _ground: CampSampler # Reuses rendered-triangle grounding and camp reservations.
var _wayshrines: WayshrineSampler # Reuses existing shrine and settlement exclusions.
var _graveyards: GraveyardSampler # Keeps temples clear of existing cemetery POIs without changing cemetery placement.
var _cache: Dictionary[Vector2i, Dictionary] = {} # Remembers accepted and rejected temple provinces.
var _potential_sites: Dictionary[Vector2i, PackedVector2Array] = {}

func _possible_sites(cell: Vector2i) -> PackedVector2Array:
    if _potential_sites.has(cell): return _potential_sites[cell]
    var rng := _random(cell)
    var sites := PackedVector2Array()
    if rng.randf() < CHANCE:
        for attempt: int in range(ATTEMPTS): sites.append(_candidate(cell, rng))
    CacheEviction.make_room(_potential_sites, 128)
    _potential_sites[cell] = sites
    return sites

func _may_reserve(area: Rect2, cell: Vector2i) -> bool:
    # Every possible accepted site belongs to this deterministic candidate set.
    # If none can touch the requested scenery, province planning is unnecessary.
    for point: Vector2 in _possible_sites(cell):
        if area.has_point(point): return true
    return false

static func for_terrain(terrain: InfiniteTerrain) -> CambellTempleSampler: # Returns one deterministic temple cache for the active world.
    for key: int in _shared.keys(): # Visits registered terrain samplers.
        if _shared[key]["terrain"].get_ref() == null: _shared.erase(key) # Releases caches belonging to freed game worlds.
    var identity: int = terrain.get_instance_id() # Uses the live terrain instance as the cache owner.
    if not _shared.has(identity): _shared[identity] = {"terrain": weakref(terrain), "sampler": CambellTempleSampler.new(terrain)} # Creates the world sampler lazily.
    return _shared[identity]["sampler"] # Reuses identical plans across all consumers.

func _init(terrain: InfiniteTerrain) -> void: # Captures upstream deterministic world services.
    _terrain = terrain # Retains the authoritative terrain interface.
    _ground = CampSampler.for_terrain(terrain) # Reuses exact triangle grounding and camp clearings.
    _wayshrines = WayshrineSampler.for_terrain(terrain) # Reuses wayshrine and settlement obstruction rules.
    _graveyards = GraveyardSampler.for_terrain(terrain) # Treats existing graveyards as higher-priority established landmarks.

func sample_cell(cell: Vector2i) -> Dictionary: # Resolves one complete temple province synchronously.
    if _cache.has(cell): return _cache[cell] # Avoids repeating completed deterministic work.
    var rng: RandomNumberGenerator = _random(cell) # Creates the province's independent random sequence.
    var result: Dictionary = {} # Represents a province without an accepted temple.
    if rng.randf() < CHANCE: # Applies the sparse temple probability once per province.
        for attempt: int in range(ATTEMPTS): # Searches a bounded set of reproducible candidate sites.
            var point: Vector2 = _candidate(cell, rng) # Keeps the complete clearing inside its owning province.
            if _suitable(point): # Requires a dry, open, broadly level foundation.
                result = _definition(cell, point, rng) # Captures stable identity, orientation and appearance seed.
                break # Stops after the first valid temple site.
    _remember(cell, result) # Caches accepted and rejected completed provinces.
    return result # Supplies the same plan to streaming and clearing systems.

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

func _sample_cell_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> Dictionary: # Resolves the same candidate sequence cooperatively.
    if _cache.has(cell): return _cache[cell] # Reuses already completed plans.
    var rng: RandomNumberGenerator = _random(cell) # Matches synchronous random consumption exactly.
    var result: Dictionary = {} # Retains an explicitly rejected province.
    if rng.randf() < CHANCE: # Matches the synchronous sparse probability decision.
        for attempt: int in range(ATTEMPTS): # Searches the identical bounded candidate sequence.
            if not await scheduler.checkpoint(): return {} # Cancels incomplete work without caching a rejection.
            var point: Vector2 = _candidate(cell, rng) # Resolves the next reproducible site.
            if await _suitable_incremental(point, scheduler): # Budgets every upstream reservation and terrain probe.
                result = _definition(cell, point, rng) # Matches the synchronous accepted definition.
                break # Stops at the first valid candidate.
    _remember(cell, result) # Publishes only a fully evaluated province.
    return result # Returns the completed deterministic result.

func prepare_area(area: Rect2, scheduler: GenerationScheduler) -> void: # Prepares temple reservations before asynchronous decoration sampling.
    var expanded: Rect2 = area.grow(CLEARING_RADIUS + 32.0) # Includes scenery padding as well as the monument clearing.
    var first: Vector2i = Vector2i((expanded.position / CELL_SIZE).floor()) # Resolves the first relevant temple province.
    var last: Vector2i = Vector2i((expanded.end / CELL_SIZE).floor()) # Resolves the last relevant temple province.
    for z: int in range(first.y, last.y + 1): # Visits every intersecting province row.
        for x: int in range(first.x, last.x + 1): # Visits every intersecting province column.
            var cell := Vector2i(x, z)
            if _may_reserve(expanded, cell):
                await sample_cell_incremental(cell, scheduler) # Only resolve provinces that could actually obstruct this scenery.

func is_clearing(point: Vector2, padding: float = 0.0) -> bool: # Reports whether scenery would intrude on an accepted temple reservation.
    var cell: Vector2i = Vector2i((point / CELL_SIZE).floor()) # Resolves the point's temple province.
    if not _cache.has(cell):
        var potential: bool = false
        for site: Vector2 in _possible_sites(cell):
            if point.distance_squared_to(site) < pow(CLEARING_RADIUS + padding, 2.0):
                potential = true
                break
        if not potential: return false
    var definition: Dictionary = sample_cell(cell) # Reuses its completed deterministic plan.
    return not definition.is_empty() and point.distance_squared_to(definition["position"]) < pow(CLEARING_RADIUS + padding, 2.0) # Keeps the monument and approach unobstructed.

func ground_height(point: Vector2) -> float: # Exposes exact rendered-triangle grounding to temple geometry.
    return _ground.ground_height(point) # Matches the terrain surface used by other world structures.

func _random(cell: Vector2i) -> RandomNumberGenerator: # Creates a random stream independent from all other landmark systems.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Allocates a private deterministic sequence.
    rng.seed = hash("cambell_temple:%d:%d:%d" % [TerrainHeightSampler.WORLD_SEED, cell.x, cell.y]) # Makes sites stable across loading and saves.
    return rng # Returns the initialized province sequence.

func _candidate(cell: Vector2i, rng: RandomNumberGenerator) -> Vector2: # Samples a site whose full clearing remains inside its province.
    return Vector2(cell) * CELL_SIZE + Vector2(rng.randf_range(CANDIDATE_MARGIN, CELL_SIZE - CANDIDATE_MARGIN), rng.randf_range(CANDIDATE_MARGIN, CELL_SIZE - CANDIDATE_MARGIN)) # Preserves deterministic ownership near cell edges.

func _definition(cell: Vector2i, point: Vector2, rng: RandomNumberGenerator) -> Dictionary: # Captures stable temple identity and appearance facts.
    return {"id": "cambell_temple:%d:%d" % [cell.x, cell.y], "position": point, "yaw": rng.randf_range(0.0, TAU), "seed": rng.randi(), "title": "Temple Of Cambell"} # Keeps identity independent from scene instances and floating origin.

func _remember(cell: Vector2i, definition: Dictionary) -> void: # Prevents unbounded plan growth during long-distance travel.
    CacheEviction.make_room(_cache, 128) # Keeps fewer large-province plans than denser landmark systems require.
    _cache[cell] = definition # Stores both accepted and empty completed results.

func _probe(point: Vector2) -> bool: # Rejects terrain and established world reservations unsuitable for monumental foundations.
    return not _terrain.has_water_at(point) and not BiomeProfile.is_lava(point) and not BiomeProfile.is_waterfall_gap(point) and not _ground.is_clearing(point) and not _wayshrines.is_clearing(point, 8.0) and not _wayshrines._settlement_obstruction(point) and not _graveyards.is_graveyard_clearing(point, 8.0) and TerrainPathSampler.get_wilderness_grass_suppression(point) <= 0.1 # Preserves roads, camps, settlements, wayshrines and graveyards around the temple.

func _suitable(point: Vector2) -> bool: # Checks the complete large temple footprint synchronously.
    var low: float = INF # Tracks the lowest sampled foundation point.
    var high: float = -INF # Tracks the highest sampled foundation point.
    for z: int in range(-FOOTPRINT_RADIUS, FOOTPRINT_RADIUS + 1): # Covers the complete monument depth and approach edge.
        for x: int in range(-FOOTPRINT_RADIUS, FOOTPRINT_RADIUS + 1): # Covers the complete monument width and approach edge.
            var probe: Vector2 = point + Vector2(x, z) * FOOTPRINT_STEP # Samples broad foundation points at a bounded density.
            if not _probe(probe): return false # Rejects any occupied or hazardous part of the footprint.
            var height: float = ground_height(probe) # Reads the exact rendered ground elevation.
            low = minf(low, height) # Extends the foundation's lower elevation bound.
            high = maxf(high, height) # Extends the foundation's upper elevation bound.
            if high - low > MAX_HEIGHT_RANGE: return false # Rejects sites too uneven for the buried plinth.
    return true # Accepts a completely checked broad foundation.

func _suitable_incremental(point: Vector2, scheduler: GenerationScheduler) -> bool: # Mirrors suitability while yielding through upstream procedural work.
    var low: float = INF # Tracks the same lower foundation bound.
    var high: float = -INF # Tracks the same upper foundation bound.
    for z: int in range(-FOOTPRINT_RADIUS, FOOTPRINT_RADIUS + 1): # Covers the same footprint rows.
        for x: int in range(-FOOTPRINT_RADIUS, FOOTPRINT_RADIUS + 1): # Covers the same footprint columns.
            if not await scheduler.checkpoint(): return false # Shares frame budget with terrain and nearby gameplay work.
            var probe: Vector2 = point + Vector2(x, z) * FOOTPRINT_STEP # Matches synchronous site sampling exactly.
            var camp_cell: Vector2i = Vector2i((probe / CampSampler.CELL_SIZE).floor()) # Identifies the upstream camp province.
            if _ground.may_reserve(probe, 0.0):
                await _ground.sample_cell_incremental(camp_cell, scheduler) # Resolves camp reservations cooperatively.
            var shrine_cell: Vector2i = Vector2i((probe / WayshrineSampler.CELL_SIZE).floor()) # Identifies the upstream wayshrine province.
            if _wayshrines.may_reserve(probe, 8.0):
                await _wayshrines.sample_cell_incremental(shrine_cell, scheduler) # Resolves wayshrine reservations cooperatively.
            if await _wayshrines._settlement_obstruction_incremental(probe, scheduler): return false # Resolves settlement obstruction cooperatively.
            var graveyard_cell: Vector2i = Vector2i((probe / GraveyardSampler.CELL_SIZE).floor()) # Identifies the existing cemetery province.
            if _graveyards.may_reserve(probe, 8.0):
                await _graveyards.sample_cell_incremental(graveyard_cell, scheduler) # Resolves graveyard reservations before querying them.
            if not _probe(probe): return false # Applies identical completed upstream checks.
            var height: float = ground_height(probe) # Reads the same rendered-triangle elevation.
            low = minf(low, height) # Extends the lower foundation bound identically.
            high = maxf(high, height) # Extends the upper foundation bound identically.
            if high - low > MAX_HEIGHT_RANGE: return false # Matches synchronous terrain-flatness rejection.
    return true # Accepts only the same completely checked broad foundation.

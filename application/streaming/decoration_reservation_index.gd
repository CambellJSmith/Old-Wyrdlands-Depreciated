extends RefCounted
class_name DecorationReservationIndex
const BUCKET_SIZE: float = 128.0
var records: Array[Dictionary] = []
var _buckets: Dictionary[Vector2i, Array] = {}
var cache_key: String = ""
var cache_hit: bool = false
func add(record: Dictionary, area: Rect2) -> void:
    var bounds: Rect2
    if record.kind == "point": bounds = Rect2(record.origin - Vector2.ONE * 0.01, Vector2.ONE * 0.02)
    elif record.kind == "circle":
        var radius: float = record.radius + (8.0 if record.get("padded", false) else 0.0)
        bounds = Rect2(record.origin - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
    elif record.kind == "road": bounds = record.bounds.grow(10.0)
    else:
        var rect: Rect2 = record.rect.grow(float(record.get("base_padding", 0.0)) + 8.0)
        bounds = Rect2(record.origin + rect.position.rotated(-float(record.yaw)), Vector2.ZERO)
        for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]: bounds = bounds.expand(record.origin + corner.rotated(-float(record.yaw)))
    if not bounds.grow(0.001).intersects(area): return
    record["aabb"] = bounds
    records.append(record)
func build() -> void:
    # Hash each shape once rather than repeatedly hashing during sort comparisons.
    var ordered: Array = []
    for record: Dictionary in records: ordered.append([WorldChunkCache.digest(var_to_bytes(record)), record])
    ordered.sort_custom(func(a: Array, b: Array): return a[0] < b[0])
    records.clear()
    var previous: String = ""
    for entry: Array in ordered:
        if entry[0] == previous: continue
        records.append(entry[1])
        previous = entry[0]
    _buckets.clear()
    for record: Dictionary in records:
        var first := Vector2i((record.aabb.position / BUCKET_SIZE).floor())
        var last := Vector2i((record.aabb.end / BUCKET_SIZE).floor())
        for z: int in range(first.y, last.y + 1):
            for x: int in range(first.x, last.x + 1):
                var cell := Vector2i(x, z)
                if not _buckets.has(cell): _buckets[cell] = []
                _buckets[cell].append(record)
func excluded(point: Vector2, padding: float) -> bool:
    for record: Dictionary in _buckets.get(Vector2i((point / BUCKET_SIZE).floor()), []):
        if record.has("domain") and not record.domain.has_point(point): continue
        if record.has("clip_radius") and point.distance_squared_to(record.clip_origin) >= pow(float(record.clip_radius) + padding, 2.0): continue
        match String(record.kind):
            "point":
                if point == record.origin and padding == float(record.padding): return true
            "circle":
                if point.distance_squared_to(record.origin) < pow(float(record.radius) + (padding if record.get("padded", false) else 0.0), 2.0): return true
            "rect":
                if record.rect.grow(float(record.get("base_padding", 0.0)) + padding).has_point((point - Vector2(record.origin)).rotated(float(record.yaw))): return true
            "access":
                if SettlementSampler._segment_distance(point, record.points[0], record.points[1]) < float(record.radius) + padding: return true
            "road":
                if not record.bounds.grow(2.0 + padding).has_point(point): continue
                var distance: float = SettlementSampler._segment_distance(point, record.points[0], record.points[1])
                if 1.0 - smoothstep(float(record.core) + 1.0 + padding, float(record.edge) + 2.0 + padding, distance) > 0.05: return true
    return false
static func domain(cell: Vector2i, size: float) -> Rect2: return Rect2(Vector2(cell) * size, Vector2.ONE * size)
static func prepare(sampler: WorldDecorationSampler, cell: Vector2i, scheduler: GenerationScheduler, flora_candidates: Array[Vector2] = [], flora: bool = false) -> DecorationReservationIndex:
    var terrain: InfiniteTerrain = sampler._terrain
    var area := domain(cell, TerrainConfiguration.CHUNK_SIZE)
    var result := DecorationReservationIndex.new()
    var network := WorldPathNetwork.for_terrain(terrain)
    var roads: Array[Dictionary] = []
    for z: int in range(-1, 2):
        for x: int in range(-1, 2):
            for road: Dictionary in network.cached_routes_in_chunk(cell + Vector2i(x, z)): roads.append(road.duplicate(true))
    var unique_roads: Dictionary = {}
    for road: Dictionary in roads: unique_roads[WorldChunkCache.digest(var_to_bytes(road))] = road
    roads.clear()
    var road_keys: Array = unique_roads.keys()
    road_keys.sort()
    for key: String in road_keys: roads.append(unique_roads[key])
    var spawn: Array = []
    if area.grow(sampler._exclusion_radius).has_point(sampler._exclusion_centre): spawn = [sampler._exclusion_centre, sampler._exclusion_radius]
    var graves := GraveyardSampler.for_terrain(terrain)
    var providers: Array[Node] = graves._landmark_reservation_owners()
    var provider_keys: Array[String] = []
    var fallback_providers: Array[Node] = []
    for provider: Node in providers:
        var script: Script = provider.get_script()
        provider_keys.append(script.resource_path + ":" + FileAccess.get_sha256(script.resource_path) if script != null and FileAccess.file_exists(script.resource_path) else provider.get_class())
        if not provider.has_method("landmark_reservation_shapes"): fallback_providers.append(provider)
    provider_keys.sort()
    result.cache_key = WorldChunkCache.digest(var_to_bytes([roads, spawn, provider_keys, flora]))
    var cached := WorldChunkCache.read("flora_reservations" if flora else "reservations", cell, result.cache_key)
    if fallback_providers.is_empty() and cached.get("records") is Array:
        var valid: bool = true
        for record in cached.records:
            if not record is Dictionary or not record.get("aabb") is Rect2 or not record.get("kind") in ["circle", "rect", "road", "access", "point"]: valid = false; break
        if valid:
            result.records.assign(cached.records)
            result.build()
            result.cache_hit = true
            return result
    var camps: CampSampler = sampler._camp_sampler
    var settlements: SettlementSampler = sampler._settlement_sampler
    var shrines := WayshrineSampler.for_terrain(terrain)
    await graves.prepare_area(area, scheduler)
    # Resolve reservations explicitly before worker scatter begins. Placement
    # queries never request landmarks or touch the scene tree.
    for spacing: float in ([] if flora else [WorldDecorationSampler.TREE_CELL_SIZE, WorldDecorationSampler.BOULDER_CELL_SIZE]):
        var first := Vector2i((area.position / spacing).floor())
        var last := Vector2i(((area.end - Vector2.ONE * 0.001) / spacing).floor())
        var tree: bool = spacing == WorldDecorationSampler.TREE_CELL_SIZE
        for z: int in range(first.y, last.y + 1):
            for x: int in range(first.x, last.x + 1):
                if not await scheduler.checkpoint(scheduler.active_owner): return null
                var point := sampler._get_jittered_candidate(x, z, spacing, WorldDecorationSampler.TREE_JITTER_FRACTION if tree else WorldDecorationSampler.BOULDER_JITTER_FRACTION, 11 if tree else 101)
                if not area.has_point(point): continue
                if not sampler.passes_density(x, z, point, tree): continue
                var padding: float = 8.0 if tree else 5.0
                for provider: Node in fallback_providers:
                    if provider.has_method("is_landmark_clearing") and provider.call("is_landmark_clearing", point, padding):
                        result.add({"kind": "point", "origin": point, "padding": padding}, area)
                if camps.may_reserve(point): await camps.sample_cell_incremental(Vector2i((point / CampSampler.CELL_SIZE).floor()), scheduler)
                if shrines.may_reserve(point, 3.0): await shrines.sample_cell_incremental(Vector2i((point / WayshrineSampler.CELL_SIZE).floor()), scheduler)
                if settlements.may_reserve_town(point, padding): await settlements.sample_town_incremental(Vector2i((point / SettlementSampler.TOWN_CELL_SIZE).floor()), scheduler)
                if settlements.may_reserve_homestead(point, padding + 2.5): await settlements.sample_homestead_incremental(Vector2i((point / SettlementSampler.HOMESTEAD_CELL_SIZE).floor()), scheduler)
    for point: Vector2 in flora_candidates:
        if not await scheduler.checkpoint(scheduler.active_owner): return null
        for provider: Node in fallback_providers:
            if provider.has_method("is_landmark_clearing") and provider.call("is_landmark_clearing", point, 0.0): result.add({"kind": "point", "origin": point, "padding": 0.0}, area)
        if camps.may_reserve(point): await camps.sample_cell_incremental(Vector2i((point / CampSampler.CELL_SIZE).floor()), scheduler)
        if shrines.may_reserve(point): await shrines.sample_cell_incremental(Vector2i((point / WayshrineSampler.CELL_SIZE).floor()), scheduler)
        if settlements.may_reserve_town(point): await settlements.sample_town_incremental(Vector2i((point / SettlementSampler.TOWN_CELL_SIZE).floor()), scheduler)
        if settlements.may_reserve_homestead(point, 2.5): await settlements.sample_homestead_incremental(Vector2i((point / SettlementSampler.HOMESTEAD_CELL_SIZE).floor()), scheduler)
    result.add({"kind": "circle", "origin": GraveyardLayout.START_POSITION, "radius": GraveyardLayout.CLEARING_RADIUS, "padded": true}, area)
    if not spawn.is_empty(): result.add({"kind": "circle", "origin": spawn[0], "radius": spawn[1]}, area)
    for entry: Array in [[camps._cache, CampSampler.CELL_SIZE, CampSampler.CLEARING_RADIUS, false], [graves._cache, GraveyardSampler.CELL_SIZE, GraveyardLayout.CLEARING_RADIUS, true]]:
        for owner_cell: Vector2i in entry[0]:
            if not domain(owner_cell, entry[1]).intersects(area): continue
            var definition: Dictionary = entry[0][owner_cell]
            if not definition.is_empty(): result.add({"kind": "circle", "origin": definition.position, "radius": entry[2], "padded": entry[3], "domain": domain(owner_cell, entry[1])}, area)
    for provider: Node in providers:
        if provider.has_method("landmark_reservation_shapes"):
            for record: Dictionary in provider.call("landmark_reservation_shapes"): result.add(record.duplicate(true), area)
    for owner_cell: Vector2i in shrines._cache:
        if not domain(owner_cell, WayshrineSampler.CELL_SIZE).intersects(area): continue
        var definition: Dictionary = shrines._cache[owner_cell]
        if not definition.is_empty(): result.add({"kind": "circle", "origin": Vector2(definition.position.x, definition.position.z), "radius": WayshrineSampler.CLEARING_RADIUS + (0.0 if flora else 3.0), "domain": domain(owner_cell, WayshrineSampler.CELL_SIZE)}, area)
    for owner_cell: Vector2i in settlements._homesteads:
        if not domain(owner_cell, SettlementSampler.HOMESTEAD_CELL_SIZE).intersects(area): continue
        var home: Dictionary = settlements._homesteads[owner_cell]
        if not home.is_empty(): result.add({"kind": "rect", "origin": home.position, "yaw": home.yaw, "rect": home.bounds, "base_padding": 2.5, "domain": domain(owner_cell, SettlementSampler.HOMESTEAD_CELL_SIZE)}, area)
    for owner_cell: Vector2i in settlements._towns:
        if not domain(owner_cell, SettlementSampler.TOWN_CELL_SIZE).intersects(area): continue
        var town: Dictionary = settlements._towns[owner_cell]
        if town.is_empty(): continue
        var common: Dictionary = {"origin": town.position, "yaw": town.yaw, "domain": domain(owner_cell, SettlementSampler.TOWN_CELL_SIZE)}
        var city: bool = CityGeometry.is_city(town)
        for street: Rect2 in ([Rect2(-65, -65, 130, 130), Rect2(-7, 60, 14, 37)] if city else [Rect2(-4.5, -76, 9, 152), Rect2(-76, -4.5, 152, 9), Rect2(-8, -8, 16, 16)]):
            var record: Dictionary = common.duplicate()
            record.merge({"kind": "rect", "rect": street})
            if not city: record.merge({"clip_origin": town.position, "clip_radius": town.radius})
            result.add(record, area)
        for house: Dictionary in town.houses:
            var house_domain := domain(owner_cell, SettlementSampler.TOWN_CELL_SIZE)
            result.add({"kind": "rect", "origin": house.position, "yaw": house.yaw, "rect": house.bounds, "base_padding": 2.5, "domain": house_domain, "clip_origin": town.position, "clip_radius": town.radius}, area)
            if not city:
                var start: Vector2 = house.path_start
                var end: Vector2 = house.path_end
                # Segment distance matches the original round-ended access path.
                var record: Dictionary = common.duplicate()
                record.merge({"kind": "road", "bounds": Rect2(town.position + start.rotated(-town.yaw), Vector2.ZERO).expand(town.position + end.rotated(-town.yaw)).grow(10.0), "points": PackedVector2Array([town.position + start.rotated(-town.yaw), town.position + end.rotated(-town.yaw)]), "core": 0.2, "edge": -0.8, "clip_origin": town.position, "clip_radius": town.radius})
                record["kind"] = "access"
                record["radius"] = 1.2
                result.add_access(record, area)
    for road: Dictionary in roads:
        var record: Dictionary = road.duplicate(true)
        record["kind"] = "road"
        result.add(record, area)
    result.build()
    return result
func add_access(record: Dictionary, area: Rect2) -> void:
    var bounds: Rect2 = record.bounds.grow(8.0)
    if bounds.intersects(area):
        record["aabb"] = bounds
        records.append(record)

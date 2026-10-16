extends SceneTree

class ShapeProvider extends Node:
    func landmark_reservation_shapes() -> Array[Dictionary]:
        return [{"kind": "circle", "origin": Vector2(-128, -128), "radius": 70.0, "padded": true}]
    func is_landmark_clearing(point: Vector2, padding: float) -> bool:
        return point.distance_squared_to(Vector2(-128, -128)) < pow(70.0 + padding, 2.0)
class QueryProvider extends Node:
    func is_landmark_clearing(point: Vector2, _padding: float) -> bool:
        return point.x > -100.0 and point.x < -50.0

func _initialize() -> void: run.call_deferred()

func run() -> void:
    var terrain := InfiniteTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    terrain._height_sampler = SeamlessTerrainHeightSampler.new()
    terrain._water_level_sampler = SeamlessTerrainWaterLevelSampler.new()
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    scheduler.active_owner = terrain
    scheduler.set_loading(terrain, true)
    var sampler := WorldDecorationSampler.new(terrain)
    sampler.defer_path_filtering()
    sampler.set_exclusion_area(GraveyardLayout.START_SPAWN, 12.0)
    for cell: Vector2i in [Vector2i(-1, -1), Vector2i(0, 0), Vector2i(3, -4)]:
        var cache_path := WorldChunkCache.path_for("terrain", cell)
        DirAccess.remove_absolute(cache_path)
        var cold := TerrainGenerationJob.new(cell, {})
        var buffers := cold.generate()
        assert(not cold.cache_hit)
        var warm := TerrainGenerationJob.new(cell, {})
        assert(warm.generate() == buffers and warm.cache_hit)
        var routes: Dictionary = {cell: [{"bounds": Rect2(Vector2(cell) * 256.0, Vector2.ONE * 256.0), "points": PackedVector2Array([Vector2(cell) * 256.0, Vector2(cell) * 256.0 + Vector2.ONE * 256.0]), "core": 2.0, "edge": 5.0}]}
        var overlay := TerrainGenerationJob.new(cell, routes)
        var road_buffers := overlay.generate()
        assert(overlay.cache_hit, "A road change invalidated geography")
        var builder := TerrainMeshBuilder.new(SeamlessTerrainHeightSampler.new(), null, null, false)
        builder.path_routes = routes
        assert(road_buffers[0] == builder.build_chunk_arrays(cell), "Cached road colours or grave excavation changed")
        assert(road_buffers[1] == buffers[1] and road_buffers[2] == buffers[2])
        var surface := ChunkSurfaceSnapshot.new()
        surface.snapshots[cell] = buffers[3]
        var origin := Vector2(cell) * TerrainConfiguration.CHUNK_SIZE
        for offset: Vector2 in [Vector2.ZERO, Vector2(8, 16), Vector2(248, 248), Vector2(17.25, 31.75)]:
            var point := origin + offset
            assert(surface.height_at(point) == terrain.get_height_at(point))
            assert(surface.ground_at(point) == CampSampler.new(terrain).ground_height(point))
            assert(surface.water_at(point) == terrain.get_water_level_at(point))
        assert(surface.reused > 0)
        var index := await DecorationReservationIndex.prepare(sampler, cell, scheduler)
        assert(index != null)
        for spacing: float in [24.0, 30.0]:
            for z: int in range(floori(origin.y / spacing), ceili((origin.y + 256.0) / spacing)):
                for x: int in range(floori(origin.x / spacing), ceili((origin.x + 256.0) / spacing)):
                    var tree: bool = spacing == 24.0
                    var point := sampler._get_jittered_candidate(x, z, spacing, 0.54 if tree else 0.62, 11 if tree else 101)
                    if not Rect2(origin, Vector2.ONE * 256.0).has_point(point): continue
                    if not sampler.passes_density(x, z, point, tree): continue
                    var padding: float = 8.0 if tree else 5.0
                    assert(index.excluded(point, padding) == sampler._is_excluded(point, padding), "Reservation mismatch at %s" % point)
        var reference := sampler.sample_chunk(cell, 3)
        var job := DecorationGenerationJob.new(cell, {cell: buffers[3]}, index)
        var results: Array = []
        assert(scheduler.submit(terrain, job.generate, func(rows: Array): results.append(rows)))
        while results.is_empty(): await process_frame
        var placements := DecorationGenerationJob.unpack(results[0])
        assert(placements.size() == reference.size(), "Worker changed placement count")
        for i: int in range(reference.size()):
            assert(placements[i].kind == reference[i].kind and placements[i].variant == reference[i].variant and placements[i].transform == reference[i].transform, "Worker changed deterministic placement")
        var cached_job := DecorationGenerationJob.new(cell, {cell: buffers[3]}, index)
        assert(cached_job.generate() == results[0] and cached_job.cache_hit)
        var cached_index := await DecorationReservationIndex.prepare(sampler, cell, scheduler)
        assert(cached_index.cache_hit and cached_index.records == index.records)
        # A checksum failure must regenerate rather than install damaged geometry.
        var file := FileAccess.open(cache_path, FileAccess.WRITE)
        file.store_buffer(var_to_bytes({"version": WorldChunkCache.VERSION, "digest": "invalid", "payload": var_to_bytes({"ground": []})}))
        file.close()
        var damaged := TerrainGenerationJob.new(cell, {})
        assert(damaged.generate() == buffers and not damaged.cache_hit)
    # Registered providers remain scene-composed; workers receive plain data only.
    var shaped := ShapeProvider.new()
    var queried := QueryProvider.new()
    root.add_child(shaped)
    root.add_child(queried)
    shaped.add_to_group(GraveyardSampler.LANDMARK_RESERVATION_GROUP)
    queried.add_to_group(GraveyardSampler.LANDMARK_RESERVATION_GROUP)
    var provider_cell := Vector2i(-1, -1)
    var provider_index := await DecorationReservationIndex.prepare(sampler, provider_cell, scheduler)
    assert(not provider_index.cache_hit, "Query-only providers must be refreshed")
    var provider_reference := sampler.sample_chunk(provider_cell, 3)
    var provider_job := DecorationGenerationJob.new(provider_cell, {}, provider_index)
    var provider_placements := DecorationGenerationJob.unpack(provider_job.generate())
    assert(provider_placements.size() == provider_reference.size())
    for i: int in range(provider_reference.size()): assert(provider_placements[i].transform == provider_reference[i].transform)
    shaped.queue_free()
    queried.queue_free()
    terrain.queue_free()
    scheduler.queue_free()
    await process_frame
    print("PASS exact shared surfaces, signed cells, landmark index parity, real worker placement parity, disk reuse and damaged-cache recovery")
    quit()

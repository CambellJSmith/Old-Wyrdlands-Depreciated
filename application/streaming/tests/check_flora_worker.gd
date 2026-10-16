extends SceneTree
func _initialize(): run.call_deferred()
func run() -> void:
    var terrain := SeamlessInfiniteTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    scheduler.active_owner = terrain
    scheduler.set_loading(terrain, true)
    var flora := GroundFloraStreamer.new()
    root.add_child(flora)
    flora.set_process(false)
    flora._terrain = terrain
    flora._camp_sampler = CampSampler.for_terrain(terrain)
    flora._settlement_sampler = SettlementSampler.for_terrain(terrain)
    flora._water_sampler = SeamlessTerrainWaterLevelSampler.new()
    flora._fertility_noise = flora._create_noise(601, 0.00085, 3, 0.54)
    flora._moisture_noise = flora._create_noise(617, 0.00145, 3, 0.52)
    flora._patch_noise = flora._create_noise(641, 0.0075, 2, 0.48)
    flora._wetland_noise = flora._create_noise(659, 0.0032, 2, 0.50)
    flora._flower_noise = flora._create_noise(683, 0.0023, 3, 0.53)
    for cell: Vector2i in [Vector2i(-1, -1), Vector2i(3, -4)]:
        var scatter := FloraScatterSampler.new()
        var candidates := await scatter.candidates_incremental(cell, scheduler)
        assert(candidates == scatter.candidates(cell), "Cooperative preflight changed candidate order")
        var reservations := await DecorationReservationIndex.prepare(WorldDecorationSampler.new(terrain), cell, scheduler, candidates, true)
        var buffers := TerrainGenerationJob.new(cell, {}).generate()
        var job := FloraGenerationJob.new(cell, {cell: buffers[3]}, reservations)
        var results: Array = []
        assert(scheduler.submit(terrain, job.generate, func(value: Dictionary): results.append(value)))
        while results.is_empty(): await process_frame
        var actual: Dictionary = results[0]
        for species: int in range(1, 5):
            var transforms: Array[Transform3D] = []
            var colours: Array[Color] = []
            var limits: Array[float] = []
            flora._sample_species(species, Vector2(cell) * TerrainConfiguration.CHUNK_SIZE, transforms, colours, limits)
            assert(actual[species] == [transforms, colours, limits], "Worker changed flora transforms, colours or road acceptance for species %s" % species)
        var cached := FloraGenerationJob.new(cell, {}, reservations)
        assert(cached.generate() == actual and cached.cache_hit)
    flora.queue_free()
    terrain.queue_free()
    scheduler.queue_free()
    await process_frame
    print("PASS real flora worker and cache parity for transforms, colours, species, water/altitude/slope rejection and road thresholds across signed cells")
    quit()

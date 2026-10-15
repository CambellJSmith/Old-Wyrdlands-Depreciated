extends SceneTree

class CountingTemple extends CambellTempleSampler:
    var probes: int = 0
    func _suitable(_point: Vector2) -> bool: return true
    func _suitable_incremental(_point: Vector2, scheduler: GenerationScheduler) -> bool:
        probes += 1
        await scheduler.frame_started
        return true

func _initialize(): run.call_deferred()
func request(sampler: CambellTempleSampler, cell: Vector2i, scheduler: GenerationScheduler, output: Array) -> void:
    output.append(await sampler.sample_cell_incremental(cell, scheduler))

func run() -> void:
    var terrain := InfiniteTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    var sampler := CountingTemple.new(terrain)
    var cell := Vector2i.ZERO
    while sampler._possible_sites(cell).is_empty(): cell.x += 1
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    var results: Array = []
    for index: int in range(3): request(sampler, cell, scheduler, results)
    while results.size() < 3: await process_frame
    assert(sampler.probes == 1, "Concurrent scenery repeated the same landmark search")
    var reference := CountingTemple.new(terrain)
    var definition: Dictionary = reference.sample_cell(cell)
    for result: Dictionary in results: assert(result == definition)
    assert(sampler._pending_plans.is_empty())
    # Independently generated definitions and all potential candidates must be
    # included by the spatial prefilter, including signed province coordinates.
    for x: int in range(-4, 5):
        for z: int in range(-4, 5):
            var coordinate := Vector2i(x, z)
            var sites: PackedVector2Array = sampler._possible_sites(coordinate)
            for point: Vector2 in sites:
                assert(sampler._may_reserve(Rect2(point - Vector2.ONE, Vector2.ONE * 2), coordinate))
                assert(sampler.is_clearing(point) == reference.is_clearing(point))
            var outside := Vector2(coordinate) * sampler.CELL_SIZE - Vector2.ONE * 256
            assert(not sampler._may_reserve(Rect2(outside, Vector2.ONE), coordinate))
    var untouched := CountingTemple.new(terrain)
    var far_point := Vector2(cell) * sampler.CELL_SIZE
    assert(not untouched.is_clearing(far_point), "Impossible footprint was reserved")
    assert(untouched._cache.is_empty(), "Scenery planned a province that could not touch it")
    scheduler.queue_free()
    terrain.queue_free()
    await process_frame
    print("PASS shared landmark planning, deterministic result parity, signed candidate bounds and untouched unrelated provinces")
    quit()

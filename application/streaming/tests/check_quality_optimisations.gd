extends SceneTree
class FlatTerrain extends InfiniteTerrain:
    func get_height_at(_point: Vector2) -> float: return 100.0
    func has_water_at(_point: Vector2) -> bool: return false
    func get_water_level_at(_point: Vector2) -> float: return -INF
class CountCamp extends CampSampler:
    var probes: int = 0
    func _is_suitable(_point: Vector2) -> bool: return true
    func _is_suitable_incremental(_point: Vector2, scheduler: GenerationScheduler) -> bool:
        probes += 1
        await scheduler.frame_started
        return true
class CountSettlements extends SettlementSampler:
    var towns: int = 0
    var homes: int = 0
    func _sample_town_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> Dictionary:
        towns += 1
        await scheduler.frame_started
        var definition := {"position": Vector2(cell), "seed": 123}
        _towns[cell] = definition
        return definition
    func _sample_homestead_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> Dictionary:
        homes += 1
        await scheduler.frame_started
        _homesteads[cell] = {}
        return {}
func _initialize(): run.call_deferred()
func request(task: Callable, output: Array) -> void: output.append(await task.call())
func run() -> void:
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    var terrain := FlatTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    scheduler.active_owner = terrain
    scheduler.set_loading(terrain, true)
    var camp := CountCamp.new(terrain)
    var cell := Vector2i.ZERO
    while camp._reservation_sites(cell).is_empty(): cell.x += 1
    var settlements := CountSettlements.new(terrain)
    var camps: Array = []
    var towns: Array = []
    var homes: Array = []
    for i: int in range(4):
        request(camp.sample_cell_incremental.bind(cell, scheduler), camps)
        request(settlements.sample_town_incremental.bind(cell, scheduler), towns)
        request(settlements.sample_homestead_incremental.bind(cell, scheduler), homes)
    while camps.size() < 4 or towns.size() < 4 or homes.size() < 4: await process_frame
    assert(camp.probes == 1 and settlements.towns == 1 and settlements.homes == 1)
    var reference := CountCamp.new(terrain).sample_cell(cell)
    for result: Dictionary in camps: assert(result == reference)
    assert(await settlements.sample_homestead_incremental(cell, scheduler) == {} and settlements.homes == 1)
    assert(CampSampler.for_terrain(terrain) == CampSampler.for_terrain(terrain))
    var graves := GraveyardSampler.for_terrain(terrain)
    for definition: Dictionary in [GraveyardLayout.starting_definition(), {"position": Vector2(500, 500), "yaw": 0.73, "seed": 12345, "columns": 4, "rows": 3, "starting": false, "title": "Graveyard"}]:
        var original := GraveyardGeometry.new().build(graves, definition)
        var staged := await GraveyardGeometry.new().build_incremental(graves, definition, scheduler)
        assert(staged != null)
        assert(original.get_child(0).mesh.surface_get_arrays(0) == staged.get_child(0).mesh.surface_get_arrays(0), "Staging changed graveyard geometry")
        assert(original.get_child(1).shape.get_faces() == staged.get_child(1).shape.get_faces(), "Staging changed cemetery collision")
        assert(original.get_meta("grave_count") == staged.get_meta("grave_count"))
        original.free()
        staged.free()
    var base := WorldChunkCache.fingerprint_for("terrain")
    assert(base == WorldChunkCache.fingerprint_for("terrain", {"world/decorations/world_decoration_mesh_library.gd": "different"}))
    assert(base == WorldChunkCache.fingerprint_for("terrain", {"world/settlements/settlement_sampler.gd": "different"}))
    assert(base != WorldChunkCache.fingerprint_for("terrain", {"world/terrain/seamless_terrain_height_sampler.gd": "different"}))
    assert(WorldChunkCache.fingerprint_for("reservations") != WorldChunkCache.fingerprint_for("reservations", {"world/settlements/settlement_sampler.gd": "different"}))
    assert(WorldChunkCache.fingerprint_for("decorations") != WorldChunkCache.fingerprint_for("decorations", {"world/decorations/world_decoration_sampler.gd": "different"}))
    terrain.queue_free()
    scheduler.queue_free()
    await process_frame
    print("PASS shared concurrent/rejected plans, seeded camp parity, exact staged cemetery meshes/collision and dependency-specific cache invalidation")
    quit()

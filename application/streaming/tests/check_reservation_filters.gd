extends SceneTree
class TerrainFixture extends InfiniteTerrain:
    func get_height_at(_point: Vector2) -> float: return 100.0
    func has_water_at(_point: Vector2) -> bool: return false
    func get_water_level_at(_point: Vector2) -> float: return -INF
class LastCamp extends CampSampler:
    var probes: int = 0
    func _is_suitable(_point: Vector2) -> bool:
        probes += 1
        return probes == ATTEMPTS
class LastShrine extends WayshrineSampler:
    var probes: int = 0
    func _profile_suitable(_point: Vector2) -> bool:
        probes += 1
        return probes == 32
class LastGraveyard extends GraveyardSampler:
    var probes: int = 0
    func _suitable(_point: Vector2) -> bool:
        probes += 1
        return probes == ATTEMPTS
class LastHome extends SettlementSampler:
    var probes: int = 0
    func _within_town(_point: Vector2, _margin: float = 0.0) -> bool: return false
    func _house_patch(_point: Vector2, _yaw: float, _recipe: HouseRecipe, _variation: float, _grade: float) -> Dictionary:
        probes += 1
        return {"highest": 100.0, "lowest": 100.0} if probes == 24 else {}
func _initialize(): run.call_deferred()
func run() -> void:
    var terrain := TerrainFixture.new()
    root.add_child(terrain)
    terrain.set_process(false)
    var accepted: int = 0
    for x: int in range(-3, 4):
        for z: int in range(-3, 4):
            var cell := Vector2i(x, z)
            for type: GDScript in [LastCamp, LastShrine, LastGraveyard]:
                var reference = type.new(terrain)
                var actual: Dictionary = reference.sample_cell(cell)
                if actual.is_empty(): continue
                var point: Vector2 = Vector2(actual.position.x, actual.position.z) if actual.position is Vector3 else actual.position
                var sampler = type.new(terrain)
                assert(sampler.may_reserve(point, 8.0), "Candidate filter missed a late accepted landmark")
                assert(sampler.may_reserve_area(Rect2(point - Vector2.ONE, Vector2.ONE * 2), cell))
                var clearing: bool = sampler.is_graveyard_clearing(point, 8.0) if sampler is GraveyardSampler else sampler.is_clearing(point, 8.0) if sampler is WayshrineSampler else sampler.is_clearing(point)
                assert(clearing, "Filtering removed an actual landmark reservation")
                assert(sampler._cache[cell].position == actual.position)
                accepted += 1
            var reference_home := LastHome.new(terrain)
            var definition: Dictionary = reference_home.sample_homestead(cell)
            if not definition.is_empty():
                var homes := LastHome.new(terrain)
                assert(homes._home_sites(cell).has(definition.position), "Homestead filter consumed a different RNG sequence")
                for padding: float in [0.0, 8.0, 24.0]:
                    var bounds: Rect2 = definition.bounds.grow(2.5 + padding)
                    for corner: Vector2 in [bounds.position, bounds.end, Vector2(bounds.position.x, bounds.end.y), Vector2(bounds.end.x, bounds.position.y)]:
                        var point: Vector2 = definition.position + SettlementSampler.rotate(corner, definition.yaw)
                        assert(homes.may_reserve_homestead(point, 2.5 + padding), "Rotated home footprint escaped its filter")
    var settlements := SettlementSampler.new(terrain)
    assert(not settlements.may_reserve_town(Vector2.ZERO))
    assert(settlements._towns.is_empty(), "An impossible town overlap generated a plan")
    # Direct streaming still plans an entire cell; only scenery overlap queries filter.
    var camp := LastCamp.new(terrain)
    camp.is_clearing(Vector2.ZERO)
    assert(camp._cache.is_empty())
    var shrine := LastShrine.new(terrain)
    shrine.is_clearing(Vector2.ZERO)
    assert(shrine._cache.is_empty())
    assert(accepted > 50)
    terrain.queue_free()
    await process_frame
    print("PASS late-candidate reservation parity, signed cells, seeded homesteads, rotated padded footprints and impossible-overlap rejection")
    quit()

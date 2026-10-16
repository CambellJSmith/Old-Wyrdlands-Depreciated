extends SceneTree
class FlatTerrain extends InfiniteTerrain:
    func get_height_at(_point: Vector2) -> float: return 100.0
    func has_water_at(_point: Vector2) -> bool: return false
    func get_water_level_at(_point: Vector2) -> float: return -INF
class FixedSettlements extends SettlementSampler:
    func may_reserve_town(_point: Vector2, _padding: float = 0.0) -> bool: return true
    func may_reserve_homestead(_point: Vector2, _padding: float = 0.0) -> bool: return true
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var terrain := FlatTerrain.new()
    root.add_child(terrain)
    terrain.set_process(false)
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    scheduler.active_owner = terrain
    scheduler.set_loading(terrain, true)
    var sampler := WorldDecorationSampler.new(terrain)
    var settlements := FixedSettlements.new(terrain)
    sampler._settlement_sampler = settlements
    # Nonzero yaw exercises Node3D's horizontal rotation convention.
    for coordinate: Vector2i in [Vector2i.ZERO, Vector2i(1, 0)]:
        var origin := Vector2(coordinate) * SettlementSampler.TOWN_CELL_SIZE + Vector2(128, 128)
        var house := {"position": origin + Vector2(21, 13), "yaw": 0.73, "bounds": Rect2(-7, -5, 14, 10), "path_start": Vector2(20, 10), "path_end": Vector2(50, 30)}
        settlements._towns[coordinate] = {"position": origin, "yaw": 0.45, "radius": 90.0, "houses": [house], "seed": 1 if coordinate == Vector2i.ZERO else 3}
        var cell := Vector2i((origin / TerrainConfiguration.CHUNK_SIZE).floor())
        # Prevent fixture preparation from manufacturing unrelated homes.
        for z: int in range(-1, 6):
            for x: int in range(-1, 10): settlements._homesteads[Vector2i(x, z)] = {}
        var home_cell := Vector2i((origin / SettlementSampler.HOMESTEAD_CELL_SIZE).floor())
        settlements._homesteads[home_cell] = {"position": origin + Vector2(80, -45), "yaw": -0.81, "bounds": Rect2(-8, -6, 16, 12)}
        var key := WorldChunkCache.path_for("reservations", cell, WorldChunkCache.digest(var_to_bytes([[], [], []])))
        DirAccess.remove_absolute(key)
        var index := await DecorationReservationIndex.prepare(sampler, cell, scheduler)
        for z: int in range(0, 256, 3):
            for x: int in range(0, 256, 3):
                var point := Vector2(cell) * 256.0 + Vector2(x + 0.25, z + 0.25)
                for padding: float in [5.0, 8.0]:
                    assert(index.excluded(point, padding) == sampler._is_excluded(point, padding), "Index mismatch at %s padding %s" % [point, padding])
    terrain.queue_free()
    scheduler.queue_free()
    await process_frame
    print("PASS rotated homes, town streets, round-ended access paths, city exteriors and padded landmark index parity")
    quit()

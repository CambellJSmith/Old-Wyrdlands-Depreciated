extends RefCounted
class_name RoyalBattlePlacement

static func nearby(terrain: InfiniteTerrain, player: FirstPersonPlayer, proposed: Vector3) -> Vector3:
    for offset: Vector3 in [Vector3.ZERO, Vector3(1.3, 0, 0), Vector3(-1.3, 0, 0), Vector3(0, 0, 1.3), Vector3(0, 0, -1.3), Vector3(2.6, 0, 2.6), Vector3(-2.6, 0, 2.6), Vector3(2.6, 0, -2.6), Vector3(-2.6, 0, -2.6)]:
        var candidate: Vector3 = point(terrain, player, proposed + offset)
        if candidate.is_finite(): return candidate
    return Vector3(INF, INF, INF)

static func route(terrain: InfiniteTerrain, player: FirstPersonPlayer, actor: Villager, target: Vector3) -> PackedVector3Array:
    var excluded: Array[RID] = [actor.get_rid(), player.get_rid()]
    var samples: Dictionary[Vector2, Vector3] = {}
    var allowed: Callable = func(location: Vector2) -> bool:
        var sample: Vector3 = point(terrain, player, Vector3(location.x, target.y, location.y), excluded)
        samples[location] = sample
        return sample.is_finite() and sample.y >= minf(target.y, actor.world_position.y) - 1.0 and sample.y <= maxf(target.y, actor.world_position.y) + 1.0
    var goal: Vector2 = Vector2(target.x, target.z)
    if not allowed.call(goal): return PackedVector3Array()
    var walk: Array[Vector2] = NpcHouseholdPath.find(Vector2(actor.world_position.x, actor.world_position.z), goal, allowed)
    var result: PackedVector3Array = PackedVector3Array()
    for location: Vector2 in walk:
        result.append(samples.get(location, actor.world_position))
    return result

static func point(terrain: InfiniteTerrain, player: FirstPersonPlayer, proposed: Vector3, excluded: Array[RID] = []) -> Vector3:
    var actual: Vector3 = terrain.world_to_local_position(proposed)
    var top: float = maxf(actual.y, terrain.get_height_at(Vector2(proposed.x, proposed.z))) + 30.0
    var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Vector3(actual.x, top, actual.z), Vector3(actual.x, top - 70.0, actual.z), 1)
    var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
    var hit: Dictionary = space.intersect_ray(ray)
    if hit.is_empty() or (hit.normal as Vector3).y < 0.7: return Vector3(INF, INF, INF)
    var result: Vector3 = terrain.local_to_world_position(hit.position + Vector3.UP * 0.05)
    if result.y > maxf(proposed.y, terrain.get_height_at(Vector2(result.x, result.z))) + 1.0: return Vector3(INF, INF, INF) # Reject roofs above the expected ground.
    if terrain.has_water_at(Vector2(result.x, result.z)) and result.y <= terrain.get_water_level_at(Vector2(result.x, result.z)) + 0.1: return Vector3(INF, INF, INF)
    var shape: CapsuleShape3D = CapsuleShape3D.new()
    shape.radius = 0.32
    shape.height = 1.7
    var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.collision_mask = 1 | 2 | 4
    query.exclude = excluded
    query.transform.origin = terrain.world_to_local_position(result) + Vector3.UP * 0.87
    return result if space.intersect_shape(query, 1).is_empty() else Vector3(INF, INF, INF)

extends Villager
class_name RoyalSiegeActor

class SiegeCombat extends NpcCombat:
    func score_for(body: Node3D) -> Variant:
        var side: String = String(actor.get_meta("siege_side", ""))
        if side == "messenger": return 100.0
        if body.is_in_group("player"): return 0.0 if side == "undead" else 100.0
        var other: String = String(body.get_meta("siege_side", ""))
        if not other.is_empty(): return 0.0 if (side == "undead") != (other == "undead") else 100.0
        return super.score_for(body)

func _create_combat() -> NpcCombat:
    return SiegeCombat.new()

func _ground_height(point: Vector2) -> float:
    if _terrain != null and is_inside_tree():
        var origin: Vector3 = _terrain.world_to_local_position(Vector3(point.x, world_position.y + 2.0, point.y))
        var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin - Vector3.UP * 8.0, 1)
        var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
        if not hit.is_empty() and (hit.normal as Vector3).y >= 0.7:
            return (hit.position as Vector3).y # Stay on the actual gate road or bridge rather than snapping to terrain beneath it.
    return super._ground_height(point)

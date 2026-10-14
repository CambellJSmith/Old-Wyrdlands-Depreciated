extends RefCounted
class_name RoyalApproach
## Move a quest speaker through native collision before opening their dialogue.

var actor: Villager
var _space: Node3D
var _path: PackedVector3Array = PackedVector3Array()
var _index: int = 0

func start(body: Villager, space: Node3D, path: PackedVector3Array) -> void:
    actor = body
    _space = space
    _path = path
    _index = 0
    actor.set_physics_process(false)
    if actor.home_routine != null: actor.home_routine.interrupt()

func tick(delta: float) -> bool:
    if not is_instance_valid(actor) or actor.health.is_dead() or not actor.can_process() or _path.is_empty(): return false
    while _index < _path.size() and Vector2(actor.world_position.x - _path[_index].x, actor.world_position.z - _path[_index].z).length() < 0.18 and absf(actor.world_position.y - _path[_index].y) < 0.25:
        _index += 1
    if _index >= _path.size():
        actor.velocity = Vector3.ZERO
        actor._play("idle")
        return true
    var target: Vector3 = _path[_index]
    var direction: Vector2 = Vector2(target.x - actor.world_position.x, target.z - actor.world_position.z).normalized()
    actor.velocity.x = direction.x * 2.8
    actor.velocity.z = direction.y * 2.8
    actor.velocity.y = 0.0 if actor.is_on_floor() else maxf(actor.velocity.y - 24.0 * delta, -20.0)
    actor.rotation.y = lerp_angle(actor.rotation.y, atan2(direction.x, direction.y), minf(1.0, delta * 7.0))
    actor._play("run")
    actor.move_and_slide()
    actor.world_position = _space.to_local(actor.global_position) if _space != null else actor._terrain.local_to_world_position(actor.global_position)
    return false

func release() -> void:
    if is_instance_valid(actor): actor.set_physics_process(true)
    actor = null
    _path.clear()

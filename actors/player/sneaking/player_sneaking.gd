extends Node
class_name PlayerSneaking

const HEIGHT: float = 1.1
const SPEED: float = 3.0
const DETECTION_MULTIPLIER: float = 0.45
const REVEAL_SECONDS: float = 3.0
var crouched: bool = false
var _requested: bool = false
var _revealed: float = 0.0
var _player: FirstPersonPlayer
var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _clearance: CapsuleShape3D
var _standing: CapsuleShape3D
var _standing_transform: Transform3D
var _head: Node3D
var _eye_height: float

func _ready() -> void:
    _player = get_parent() as FirstPersonPlayer
    _collider = _player.get_node("CollisionShape3D") as CollisionShape3D
    _head = _player.get_node("Head") as Node3D
    _eye_height = _head.position.y
    _standing_transform = _collider.transform
    _standing = _collider.shape.duplicate() as CapsuleShape3D
    _clearance = _standing.duplicate() as CapsuleShape3D
    _clearance.height -= 0.02 # Exclude ordinary floor contact from standing clearance.
    _capsule = _standing.duplicate() as CapsuleShape3D
    _collider.shape = _capsule # Each player owns its posture; never resize the scene resource.

func restore_posture(value: bool) -> void:
    _requested = value
    tick(0.0)
    _head.position.y = _eye_height - (_standing.height - HEIGHT) if crouched else _eye_height

func toggle() -> void:
    _requested = not _requested

func available() -> bool:
    return not _player.is_swimming() and not _player.is_climbing() and not _player.is_fly_mode_enabled() and not is_instance_valid(_player.water_transport)

func tick(delta: float) -> void:
    _revealed = maxf(0.0, _revealed - delta)
    if _player._gameplay_input_enabled and Input.is_action_pressed("EquipmentPrimary"):
        _revealed = REVEAL_SECONDS # Attacking or preparing a spell temporarily removes concealment.
    if not available(): _requested = false
    if _requested and not crouched:
        crouched = true
        _capsule.height = HEIGHT
        _collider.position.y = _standing_transform.origin.y - (_standing.height - HEIGHT) * 0.5
    elif not _requested and crouched and can_stand():
        crouched = false
        _capsule.height = _standing.height
        _collider.transform = _standing_transform
    var height: float = _eye_height - (_standing.height - HEIGHT) if crouched else _eye_height
    _head.position.y = move_toward(_head.position.y, height, delta * 5.0)

func can_stand() -> bool:
    var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
    query.shape = _clearance
    var local_pose: Transform3D = _standing_transform
    local_pose.origin.y += 0.01
    query.transform = _player.global_transform * local_pose
    query.collision_mask = _player.collision_mask
    query.exclude = [_player.get_rid()]
    return _player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func is_sneaking() -> bool:
    return crouched and available() and _revealed <= 0.0 and not _player.get_health_state().is_dead()

func detection_multiplier() -> float:
    return DETECTION_MULTIPLIER if is_sneaking() else 1.0

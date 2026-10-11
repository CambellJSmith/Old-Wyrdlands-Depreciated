extends Area3D
class_name CampBedroll

const INTERACTION_COLLISION_LAYER: int = 1 << 8
const DEFAULT_WAIT_HOURS: int = 8

func _init() -> void:
    collision_layer = INTERACTION_COLLISION_LAYER
    collision_mask = 0
    monitoring = false
    var shape: CollisionShape3D = CollisionShape3D.new()
    var box: BoxShape3D = BoxShape3D.new()
    box.size = Vector3(0.95, 0.28, 2.05)
    shape.shape = box
    shape.position.y = 0.14
    add_child(shape)

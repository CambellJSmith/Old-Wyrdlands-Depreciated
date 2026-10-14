extends RefCounted
class_name CastleInteriorBuilder
## Compose the keep through the existing room, stair, furniture and household contracts.

static func build(parameters: Dictionary, origin: Vector3 = Vector3.ZERO) -> Node3D:
    var plan: Dictionary = HouseInteriorPlan.create(parameters)
    var room: Node3D = Node3D.new()
    room.name = "Royal Keep Interior"
    room.position = origin
    room.set_meta("spawn_position", plan.spawn)
    room.set_meta("exit_position", plan.exit)
    room.set_meta("interior_plan", plan)
    room.set_meta("interior_theme", "Royal Keep")
    room.set_meta("castle_rooms", ["Throne Hall", "Guard Barracks", "Armoury", "Banquet Hall", "Kitchen", "Royal Bedchamber", "Royal Solar", "Council Chamber", "Library", "Upper Gallery"])
    var geometry: InteriorGeometry = InteriorGeometry.new(room)
    HouseInteriorShell.build(geometry, plan)
    HouseInteriorStairs.build(geometry, plan)
    CastleInteriorArchitecture.build(geometry, plan)
    room.set_meta("household_activities", CastleInteriorFurniture.build(geometry, plan))
    geometry.finish()
    return room

extends RefCounted # Compose complete house rooms through focused architecture and furnishing components.
class_name HouseInteriorBuilder # Keep interior generation independent from travel state and world streaming.

static func build(parameters: Dictionary, origin: Vector3 = Vector3.ZERO) -> Node3D: # Construct a deterministic connected and furnished house interior.
    var plan: Dictionary = HouseInteriorPlan.create(parameters) # Resolve actual room modules, floors, stairs and entrance circulation.
    var room: Node3D = Node3D.new() # Own the complete disposable interior scene.
    room.name = SettlementBusinesses.title(String(parameters.business)) if parameters.has("business") else "House Interior" # Identify the generated building interior clearly.
    room.position = origin # Place room-local geometry in the owner's actual travel space.
    room.set_meta("spawn_position", plan.spawn) # Expose the clear entrance position to the travel controller.
    room.set_meta("exit_position", plan.exit) # Restrict leaving to the actual exit door.
    room.set_meta("interior_plan", plan) # Retain detached deterministic room metadata for verification.
    var geometry: InteriorGeometry = InteriorGeometry.new(room) # Share one static geometry and collision owner across room components.
    HouseInteriorShell.build(geometry, plan) # Build floors, connected walls, apertures, ceilings and bounded room lighting.
    HouseInteriorStairs.build(geometry, plan) # Connect all main storeys through real walkable flights and landings.
    HouseInteriorFurniture.build(geometry, plan) # Give every floor and connected wing a deliberate room purpose.
    room.set_meta("interior_theme", HouseInteriorDetails.build(geometry, plan)) # Dress existing surfaces with a stable household identity without changing circulation collision.
    geometry.finish() # Upload all opaque noninteractive architecture and furniture as one static draw batch.
    return room # Supply the complete enterable scene without retaining global room ownership.

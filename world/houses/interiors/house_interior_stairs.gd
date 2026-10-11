extends RefCounted # Build compact returning stairs with smooth walkable collision and open floor landings.
class_name HouseInteriorStairs # Keep vertical circulation independent from room decoration.

static func build(geometry: InteriorGeometry, plan: Dictionary) -> void: # Connect every main storey with deterministic returning flights.
    var floors: int = int(plan.modules[0].floors) # Read the actual main building storey count.
    if floors < 2: return # Avoid reserving physical stairs in single-storey cottages and longhalls.
    var rect: Rect2 = plan.stairs # Read the shared floor opening and landing footprint.
    var height: float = float(plan.height) # Match the house's real storey spacing.
    var run: float = float(plan.run) # Match the validated horizontal half-flight length.
    var flight_width: float = 0.9 # Keep individual flights wide enough for the actual player capsule.
    var first_x: float = rect.position.x + flight_width * 0.5 # Place the ascending rearward flight next to the outer wall.
    var second_x: float = rect.end.x - flight_width * 0.5 # Place the returning flight beside the central corridor.
    for level: int in range(floors - 1): # Build one connected pair per floor transition.
        var y: float = float(level) * height + 0.08 # Align ramp starts with the floor's physical surface.
        _flight(geometry, first_x, rect.position.y, y, run, height * 0.5, flight_width, false) # Climb toward the turning landing.
        geometry.box("Stair Turning Landing", Vector3(rect.get_center().x, y + height * 0.5 - 0.06, rect.position.y + run + 0.425), Vector3(rect.size.x, 0.12, 0.85), Color("7c5d3e"), true) # Support a capsule-width turn between flights.
        _flight(geometry, second_x, rect.position.y, y + height * 0.5, run, height * 0.5, flight_width, true) # Climb back toward the upper floor's front landing.
        var upper: float = float(level + 1) * height # Resolve guardrail placement at the actual upper floor.
        geometry.box("Stairwell Guard", Vector3(rect.end.x + 0.04, upper + 0.55, rect.get_center().y), Vector3(0.07, 0.94, rect.size.y), Color("57402e"), true) # Protect the open floor edge without narrowing the stair flight.
        geometry.box("Stairwell Rear Guard", Vector3(rect.get_center().x, upper + 0.55, rect.end.y + 0.035), Vector3(rect.size.x, 0.94, 0.07), Color("57402e"), true) # Guard the far end of the open stairwell.
        if level + 1 == floors - 1: geometry.box("Stairwell Front Guard", Vector3(first_x, upper + 0.55, rect.position.y - 0.035), Vector3(flight_width, 0.94, 0.07), Color("57402e"), true) # Leave the returning flight's upper entrance open beside the guard.

static func _flight(geometry: InteriorGeometry, x: float, z: float, y: float, run: float, rise: float, width: float, returning: bool) -> void: # Match visible stair treads to a smooth native collision ramp.
    var steps: int = ceili(rise / 0.15) # Keep tread heights visually appropriate without using step colliders that snag the player.
    for index: int in range(steps): # Build a bounded sequence of visible treads.
        var amount: float = (float(index) + 0.5) / float(steps) # Position each tread within its half-flight.
        var step_y: float = y + rise * float(index + 1) / float(steps) # Match the flight's rising surface.
        var step_z: float = z + run * (1.0 - amount if returning else amount) # Reverse the upper flight toward the front landing.
        geometry.box("Stair Tread", Vector3(x, step_y - 0.045, step_z), Vector3(width, 0.09, run / float(steps) + 0.015), Color("92704a")) # Keep visible steps in the opaque interior batch.
        geometry.box("Stair Riser", Vector3(x, step_y - rise / float(steps) * 0.5, step_z + (-0.5 if returning else 0.5) * run / float(steps)), Vector3(width, rise / float(steps), 0.035), Color("6b5037")) # Close the tread fronts without separate collision seams.
    var low_z: float = z + run if returning else z # Resolve the lower end of this flight.
    var high_z: float = z if returning else z + run # Resolve the upper end of this flight.
    var points: PackedVector3Array = PackedVector3Array() # Retain the convex ramp hull in room-local coordinates.
    for edge_x: float in [x - width * 0.5, x + width * 0.5]: # Build both sides of the smooth wedge.
        points.append(Vector3(edge_x, y - 0.1, low_z)) # Retain the lower support face.
        points.append(Vector3(edge_x, y, low_z)) # Align the start of the ramp with the floor.
        points.append(Vector3(edge_x, y + rise - 0.1, high_z)) # Follow the raised underside so stacked flights preserve full player headroom.
        points.append(Vector3(edge_x, y + rise, high_z)) # Align the raised surface with the next landing.
    geometry.hull("Walkable Stair Flight", points) # Let ordinary CharacterBody movement climb smoothly without bespoke stepping code.

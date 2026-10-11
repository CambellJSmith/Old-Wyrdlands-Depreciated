extends SceneTree # Verify ordinary capsule movement reaches every floor without jumping.

class Walker extends CharacterBody3D: # Exercise native physics with the authored player's body dimensions.
    var target: Vector3 # Retain the current deterministic route waypoint.
    func _ready() -> void: # Compose the physical body used by the movement regression.
        var collider: CollisionShape3D = CollisionShape3D.new() # Own the standing player capsule.
        var shape: CapsuleShape3D = CapsuleShape3D.new() # Match the game's actual first-person collision profile.
        shape.radius = 0.4 # Preserve the player's existing horizontal clearance.
        shape.height = 1.8 # Preserve the player's existing standing headroom.
        collider.shape = shape # Bind native capsule collision.
        collider.position.y = 0.9 # Match feet-relative player body ownership.
        add_child(collider) # Attach the standing collider to the character body.
        floor_snap_length = 0.1 # Retain contact while walking across ramp and landing joins.
        floor_max_angle = PI * 0.25 # Match the authored player's native climb limit.
        safe_margin = 0.001 # Match the game's physical collision margin.
    func _physics_process(delta: float) -> void: # Walk through the actual generated room without special step or jump code.
        var direction: Vector3 = target - global_position # Aim at the current route waypoint.
        direction.y = 0.0 # Leave height changes to native floor collision.
        direction = direction.normalized() * 1.7 if direction.length() > 0.06 else Vector3.ZERO # Advance steadily until the horizontal waypoint is reached.
        velocity.x = direction.x # Apply ordinary horizontal movement.
        velocity.z = direction.z # Apply ordinary depth movement.
        velocity.y = velocity.y - 20.0 * delta if not is_on_floor() else 0.0 # Apply gravity while retaining ordinary grounded movement.
        move_and_slide() # Let the native character controller climb the actual ramp geometry.

func _initialize() -> void: # Start after global class registration.
    run.call_deferred() # Permit native room and character ready callbacks.

func run() -> void: # Exercise compact multi-storey examples from every supported architectural family.
    for layout: int in [HouseRecipe.Layout.LONGHALL, HouseRecipe.Layout.L_SHAPED, HouseRecipe.Layout.CROSS, HouseRecipe.Layout.JETTIED, HouseRecipe.Layout.TOWER, HouseRecipe.Layout.WIZARD_TOWER]: # Cover every family that can contain multiple storeys.
        var recipe: HouseRecipe = HouseRecipe.new() # Compose the production recipe resource.
        recipe.layout = layout # Select the current building family.
        recipe.seed_value = 29 # Keep the architectural fixture deterministic.
        recipe.width = 4.6 # Exercise compact validated town-house width.
        recipe.depth = 5.5 # Exercise compact validated town-house depth.
        recipe.floors = 3 # Verify both successive floor transitions.
        if layout == HouseRecipe.Layout.WIZARD_TOWER: WizardTowerPlacement.configure(recipe, false) # Use the real tall wizard tower circulation profile.
        var exterior: Node3D = HouseGeometry.new().build(recipe) # Generate actual main and annex modules.
        var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate() # Supply detached exterior dimensions.
        parameters["modules"] = exterior.get_meta("house_modules") # Retain exact connected wing volumes.
        parameters["interior_key"] = "stair-fixture:%d" % layout # Isolate persistent container records from other fixtures.
        var room: Node3D = HouseInteriorBuilder.build(parameters) # Build actual architecture, furnishings and smooth stair collision.
        root.add_child(room) # Register room shapes in the actual physics space.
        var plan: Dictionary = room.get_meta("interior_plan") # Read the real circulation anchors.
        var walker: Walker = Walker.new() # Compose the native player-sized movement fixture.
        root.add_child(walker) # Initialize actual character collision.
        walker.position = plan.spawn # Start at the same clear entrance used by gameplay.
        walker.target = plan.spawn # Keep the character still while constructing its route.
        var stairs: Rect2 = plan.stairs # Read the actual floor opening and landing footprint.
        var first_x: float = stairs.position.x + 0.45 # Resolve the lower flight centreline.
        var second_x: float = stairs.end.x - 0.45 # Resolve the returning flight centreline.
        var path: Array[Vector3] = [] # Retain grounded route waypoints through both transitions.
        for level: int in range(2): # Walk through each real storey connection.
            var y: float = float(level) * plan.height + 0.08 # Match the floor's physical surface height.
            path.append(Vector3(plan.corridor, y, stairs.position.y - 0.5)) # Approach through the clear front landing.
            path.append(Vector3(first_x, y, stairs.position.y - 0.5)) # Align with the lower flight before climbing.
            path.append(Vector3(first_x, y + plan.height * 0.5, stairs.position.y + plan.run + 0.425)) # Climb onto the real turning landing.
            path.append(Vector3(second_x, y + plan.height * 0.5, stairs.position.y + plan.run + 0.425)) # Turn laterally onto the returning flight.
            path.append(Vector3(second_x, y + plan.height, stairs.position.y - 0.5)) # Reach the upper front landing through native ramp collision.
            path.append(Vector3(plan.corridor, y + plan.height, stairs.position.y - 0.5)) # Return to the upper floor's clear walking aisle.
        for point: Vector3 in path: # Verify every physical route segment.
            walker.target = point # Advance the character toward this waypoint.
            var arrived: bool = false # Track successful grounded arrival.
            for frame: int in range(1000): # Bound each collision-backed movement attempt.
                await physics_frame # Let the actual native character simulation advance.
                var horizontal: Vector2 = Vector2(walker.position.x - point.x, walker.position.z - point.z) # Measure horizontal arrival independently from floor height.
                if horizontal.length() < 0.09 and absf(walker.position.y - point.y) < 0.15: # Require the correct landing height as well as horizontal position.
                    arrived = true # Record actual successful grounded arrival.
                    break # Stop advancing after the physical waypoint is reached.
            assert(arrived, "Interior Stair Route Blocked") # Reject ramps, ceilings, rails or furniture that prevent ordinary movement.
        walker.free() # Retire native character collision after this building.
        room.free() # Retire room geometry, lighting and interactive storage.
        exterior.free() # Release source architectural geometry.
    print("PASS player-sized CharacterBody reaches all floors in every multi-storey family without jumping") # Report completed native movement verification.
    quit() # Finish the focused regression successfully.

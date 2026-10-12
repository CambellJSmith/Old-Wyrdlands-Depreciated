extends SceneTree # Verify resident-sized native bodies physically reach beds across all home families.

const LIFE: GDScript = preload("res://actors/npcs/households/tests/check_household_life.gd") # Reuse the production-behavior fixture with isolated imported art.

func _initialize() -> void: # Begin after production class registration.
    run.call_deferred() # Compose the actual physics fixtures after initialization.

func run() -> void: # Walk actual compact house circulation rather than merely inspecting graph connectivity.
    var clock: DayNightCycle = LIFE.Clock.new() # Supply the same authoritative clock contract.
    var environment: WorldEnvironment = WorldEnvironment.new() # Satisfy inherited environment lookup.
    environment.name = "WorldEnvironment" # Match the production clock's native child path.
    clock.add_child(environment) # Retain complete inherited clock composition.
    for title: String in ["Sun", "Moon"]: # Satisfy inherited celestial resource references.
        var light: DirectionalLight3D = DirectionalLight3D.new() # Supply the actual inherited node type.
        light.name = title # Match the production clock's child path.
        clock.add_child(light) # Retain complete inherited lookup.
    root.add_child(clock) # Admit the controlled saved world clock.
    clock.set_time_of_day_hours(23.0) # Select real bedtime rather than forcing a pose directly.
    var checked: int = 0 # Count complete native household walks.
    for layout: int in range(1, 8): # Cover every domestic and magical house family.
        for floors: int in [1, 3]: # Cover ground bedrooms and both successive upper-floor transitions.
            if layout == HouseRecipe.Layout.COTTAGE and floors > 1: continue # Preserve the ordinary single-storey cottage fixture.
            var outside: Node3D = LIFE.Exterior.new() # Retain the actor's original exterior coordinate frame.
            root.add_child(outside) # Keep population ownership independent from the room.
            var recipe: HouseRecipe = HouseRecipe.new() # Compose actual production architecture.
            recipe.layout = layout # Select the current architectural family.
            recipe.width = 4.6 # Exercise compact validated settlement widths.
            recipe.depth = 5.5 # Exercise short flights and shallow side wings.
            recipe.floors = floors # Exercise the requested real storey count.
            recipe.seed_value = 29 # Retain deterministic production module geometry.
            var exterior: Node3D = HouseGeometry.new().build(recipe) # Resolve real native module volumes.
            exterior.name = "Movement House %d %d" % [layout, floors] # Give each fixture a separate household identity.
            outside.add_child(exterior) # Preserve original exterior parent lifetime.
            var home: Dictionary = NpcHouseholdIdentity.from_exterior(exterior) # Match actual interior household ownership.
            var actor: Villager = LIFE.Resident.new() # Exercise actual actor behavior with the real standing body dimensions.
            var points: Array[Vector2] = [Vector2(-4.0, -10.0), Vector2(4.0, -10.0)] # Retain an ordinary exterior patrol contract.
            var seed_value: int = 810000 + layout * 10 + floors # Retain independent persistent NPC identities.
            actor.set_meta("spawn_seed", seed_value) # Keep daily timing deterministic.
            actor.configure_space(outside, {"model": 0, "role": "city_peasant", "seed": seed_value, "route": points, "start": 0, "home": home}) # Bind the same production actor and record contract.
            actor._loot_record["household"] = {"key": home.key, "inside": true, "activity": "cook", "room_position": Vector3.ZERO} # Require actual walking before a new sleeping pose.
            outside.add_child(actor) # Compose real health, animation, equipment and movement behavior.
            var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate() # Read exact production room dimensions.
            parameters["modules"] = exterior.get_meta("house_modules") # Retain all actual wings and storeys.
            parameters["interior_key"] = home.key # Match the actual resident's household key.
            var room: Node3D = HouseInteriorBuilder.build(parameters, Vector3(0.0, 1000.0, 0.0)) # Compose real disconnected-room architecture and collision.
            root.add_child(room) # Register native floor, stair and furniture collision.
            var observer: HouseholdInteriorResidents = HouseholdInteriorResidents.new() # Observe the exact existing actor inside its own real home.
            room.add_child(observer) # Keep room-local graph and reservations tied to actual geometry.
            observer.initialize(room, String(home.key)) # Reparent the same resident without cloning state.
            var bed_index: int = 0 # Select a real reachable bed for the physical walk.
            var highest: int = -1 # Prefer the highest actual bedroom storey.
            var index: int = 0 # Track the room's deterministic bed order.
            for activity: Dictionary in observer._activities: # Inspect real accessible furnishings.
                if String(activity.kind) != "sleep": continue # Keep other furnishing slots outside own-bed selection.
                if int(activity.level) > highest: highest = int(activity.level); bed_index = index # Require upper-floor travel wherever a real upper bedroom exists.
                index += 1 # Advance the actual bed preference index.
            actor.home_routine.home["slot"] = bed_index # Reserve that actual highest bedroom without forcing actor coordinates.
            var arrived: bool = false # Require completed native body movement.
            for frame: int in range(10000): # Bound the actual floor-and-stair walk.
                await physics_frame # Advance production routine decisions and real collision.
                if actor.home_routine.pose.activity == "sleep": arrived = true; break # Require real arrival and the actual sleeping pose.
            if not arrived: print("HOUSEHOLD WALK BLOCKED ", layout, " ", floors, " position ", actor.world_position, " index ", actor.home_routine._path_index, " target ", actor.home_routine._activity) # Expose real failed circulation for correction.
            assert(arrived, "Resident Cannot Reach Own Bed") # Reject inaccessible physical household routines.
            assert(actor._visual.basis.y.dot(Vector3.BACK) > 0.9) # Lie on the actual bed rather than idling upright beside it.
            assert(absf(actor._corpse_collider.basis.y.dot(Vector3.BACK)) > 0.9) # Keep interaction collision aligned with the lying body.
            observer.release_residents() # Restore original actor ownership before geometry disposal.
            room.free() # Remove only disposable room architecture.
            outside.free() # Release the retained fixture actor and exterior.
            checked += 1 # Record completed actual native bed use.
    clock.free() # Release the controlled clock after every household walk.
    print("PASS %d native household bed walks: compact wings, sideways mattresses and both floor transitions in all families" % checked) # Report actual resident movement coverage.
    quit() # Finish the real-body household movement suite.

extends SceneTree # Exercise real resident body movement, household schedules, furniture poses and persistence.

class Clock extends DayNightCycle: # Isolate the authoritative clock from unrelated environmental rendering.
    func _ready() -> void: add_to_group(GROUP_NAME) # Expose the same scene-clock contract without sky resource dependencies.
    func _process(_delta: float) -> void: pass # Let the fixture choose explicit world times deterministically.
    func _update_celestial_lights() -> void: pass # Keep direct clock changes independent from missing lighting fixtures.

class Exterior extends Node3D: # Supply a deterministic city-local flat exterior frame.
    func is_walkable(_point: Vector2) -> bool: return true # Leave the bounded home approach clear in this movement fixture.

class Resident extends Villager: # Exercise production behavior while isolating unavailable imported model assets.
    func _profile__ready() -> void: # Compose the actual actor's behavior and native body without loading external art.
        add_to_group("npc") # Keep real household observation and perception discovery.
        _update_cadence.configure(get_instance_id()) # Use the existing native update cadence.
        health = DamageableHealth.new() # Compose authoritative persistent health.
        health.bind_state(_loot_record.health) # Retain the same NPC record used by ordinary populations.
        add_child(health) # Admit normal living actor health.
        magic = MagicCaster.new() # Compose ordinary shared magic behavior.
        add_child(magic) # Admit the existing status/movement effect model.
        combat = NpcCombat.new() # Compose actual peaceful combat ownership.
        add_child(combat) # Retain production perception and interrupt priority.
        combat.configure(self, affection, _loot_record.health) # Keep authoritative relationships and health.
        adventure = NpcAdventureCompanion.new() # Compose ordinary party ownership.
        add_child(adventure) # Keep household interruption compatible with companions.
        adventure.configure(self, _loot_record) # Retain the existing persistent NPC membership record.
        collision_layer = 4 # Match production actor collision membership.
        collision_mask = 1 | 4 # Match actual world and NPC contacts.
        floor_snap_length = 0.4 # Match production resident stair grounding.
        floor_max_angle = deg_to_rad(42.0) # Match actual resident climb capability.
        safe_margin = 0.001 # Keep native ramp boundaries precise in the fixture.
        _corpse_collider = CollisionShape3D.new() # Compose the ordinary actor body shape.
        var capsule: CapsuleShape3D = CapsuleShape3D.new() # Match standing resident proportions.
        capsule.radius = 0.24 # Match actual horizontal clearance.
        capsule.height = 1.65 # Match actual standing headroom.
        _corpse_collider.shape = capsule # Bind real native capsule collision.
        _corpse_collider.position.y = 0.825 # Keep the body feet-relative.
        add_child(_corpse_collider) # Admit actual movement collision.
        _visual = Node3D.new() # Supply an imported-visual substitute for reversible pose checks.
        add_child(_visual) # Retain native visual transform ownership.
        _rig = Skeleton3D.new() # Supply semantic joints for procedural gesture checks.
        _visual.add_child(_rig) # Keep the test joints under the same visual frame.
        for semantic: String in ["Hips", "RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg"]: _rig.add_bone(semantic) # Test actual semantic bone pose APIs without model art.
        _animation = AnimationPlayer.new() # Supply actual animation evaluation ownership.
        _visual.add_child(_animation) # Retain the actor's ordinary clip interface.
        var library: AnimationLibrary = AnimationLibrary.new() # Supply bounded idle and locomotion fixtures.
        for clip: String in CLIPS.values(): # Keep every ordinary action name available.
            var animation: Animation = Animation.new() # Compose a native empty clip for behavior tests.
            animation.length = 1.0 # Retain continuous ordinary pose evaluation.
            animation.loop_mode = Animation.LOOP_LINEAR # Preserve idle and walking playback.
            library.add_animation(clip, animation) # Match the production clip names.
        _animation.add_animation_library("Quaternius", library) # Retain production animation naming.
        _animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL # Match production manual pose evaluation.
        equipment = NpcEquipment.new() # Compose production equipment ownership.
        add_child(equipment) # Retain inventory synchronization and semantic hand placement.
        equipment.configure(self, _rig, _loot_record.inventory) # Bind the same persistent inventory to the test rig.
        _play("idle") # Begin with the actor's ordinary idle pose.
        set_household_home(home_definition) # Compose the actual resident household routine after body dependencies exist.

func _initialize() -> void: # Start after production class registration.
    run.call_deferred() # Compose native physics fixtures after initialization.

func run() -> void: # Exercise actual home use and same-instance room observation.
    var clock: Clock = Clock.new() # Control the authoritative world time without rendering dependencies.
    var world_environment: WorldEnvironment = WorldEnvironment.new() # Satisfy the inherited clock environment lookup.
    world_environment.name = "WorldEnvironment" # Match the production clock child path.
    clock.add_child(world_environment) # Keep inherited resource lookup complete.
    for title: String in ["Sun", "Moon"]: # Satisfy inherited celestial references without rendering resources.
        var light: DirectionalLight3D = DirectionalLight3D.new() # Supply the existing native light type.
        light.name = title # Match the inherited clock child path.
        clock.add_child(light) # Keep inherited resource lookup complete.
    root.add_child(clock) # Admit the scene's real daily schedule source.
    clock.set_time_of_day_hours(17.5) # Begin during the resident's supper preparation period.
    var outside: Exterior = Exterior.new() # Own the resident's original exterior frame.
    root.add_child(outside) # Keep original population lifetime independent from the observed room.
    var recipe: HouseRecipe = HouseRecipe.new() # Compose a real three-storey domestic home.
    recipe.layout = HouseRecipe.Layout.TOWER # Exercise kitchen and upper bedrooms connected by native stairs.
    recipe.width = 4.6 # Use a compact validated settlement footprint.
    recipe.depth = 5.5 # Exercise short returning flights and compact furniture approaches.
    recipe.floors = 3 # Require actual upward and downward stair travel.
    recipe.seed_value = 920041 # Retain deterministic furnishings and household identity.
    var exterior: Node3D = HouseGeometry.new().build(recipe) # Resolve actual production modules.
    exterior.name = "Household Life Fixture" # Supply a stable generated exterior identity.
    outside.add_child(exterior) # Retain physical exterior ownership separately from the interior.
    var ground: StaticBody3D = StaticBody3D.new() # Supply a real exterior floor for visible homeward walks.
    outside.add_child(ground) # Keep outside physics independent from the detached room.
    var ground_collider: CollisionShape3D = CollisionShape3D.new() # Compose the native exterior floor shape.
    var ground_shape: BoxShape3D = BoxShape3D.new() # Supply a flat checked street surface.
    ground_shape.size = Vector3(40.0, 0.2, 40.0) # Cover the household approach and original patrol circuit.
    ground_collider.shape = ground_shape # Bind actual exterior collision.
    ground_collider.position.y = -0.1 # Match the city-local physical floor.
    ground.add_child(ground_collider) # Admit floor collision to the native physics space.
    var home: Dictionary = NpcHouseholdIdentity.from_exterior(exterior) # Match the actual player-interior household key.
    var route: Array[Vector2] = [Vector2(-4.0, -10.0), Vector2(4.0, -10.0), Vector2(4.0, -7.0), Vector2(-4.0, -7.0)] # Retain a real ordinary street circuit outside the door.
    var resident: Resident = Resident.new() # Exercise the existing NPC identity rather than an interior clone.
    resident.set_meta("spawn_seed", 730019) # Supply stable personal daily timing.
    resident.configure_space(outside, {"model": 0, "role": "city_peasant", "seed": 730019, "route": route, "start": 0, "home": home}) # Bind production identity, inventory and household ownership.
    resident._loot_record["household"] = {"key": home.key, "inside": true, "room_position": Vector3.ZERO, "activity": "cook"} # Begin with an already-home resident before room observation.
    outside.add_child(resident) # Compose real health, behavior, animation and native movement.
    var identity: int = resident.get_instance_id() # Retain original actor instance identity across observation.
    var stock: LootStorage = resident.get_inventory() # Retain original persistent inventory ownership.
    var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate() # Retain the actual exterior room dimensions.
    parameters["modules"] = exterior.get_meta("house_modules") # Match all actual generated storeys.
    parameters["interior_key"] = home.key # Match household and container identity.
    var room: Node3D = HouseInteriorBuilder.build(parameters, Vector3(0.0, 1000.0, 0.0)) # Compose the actual detached furnished home.
    root.add_child(room) # Register real native furniture and stair collision.
    var observation: HouseholdInteriorResidents = HouseholdInteriorResidents.new() # Observe existing residents under the actual room.
    room.add_child(observation) # Keep household navigation beside its native room geometry.
    observation.initialize(room, String(home.key)) # Move the same logical occupant into the real room.
    assert(resident.get_instance_id() == identity and resident.get_inventory() == stock and resident.get_parent() == observation) # Preserve actor and inventory identity without clones.
    assert(await wait_activity(resident, "cook")) # Require a real walk to the actual kitchen worktop.
    clock.set_time_of_day_hours(23.0) # Send the resident to their actual upper-storey bed.
    assert(await wait_activity(resident, "sleep")) # Require native capsule stair traversal before sleeping.
    assert(resident.world_position.y > 3.0 and resident._visual.basis.y.dot(Vector3.BACK) > 0.9) # Require actual upper-floor mattress use and a lying visual pose.
    var bed: Vector3 = resident.world_position # Retain the exact reserved sleeping location.
    var saved: Dictionary = resident._loot_record.duplicate(true) # Capture the same resident's persistent home facts.
    assert(SaveCodec.valid(SaveCodec.encode(saved))) # Keep every new routine field compatible with the existing save codec.
    resident.home_routine.interrupt() # Wake the resident through the same gameplay interruption used by conversation or combat.
    assert(resident.home_routine.pose.activity.is_empty() and resident.collision_mask == (1 | 4)) # Restore ordinary visual and movement ownership after waking.
    assert(not resident.world_position.is_equal_approx(bed)) # Stand at the real clear approach beside the bed.
    clock.set_time_of_day_hours(7.0) # Start the household's breakfast routine after a direct clock change.
    assert(await wait_activity(resident, "eat")) # Walk back down actual stairs to the dining furniture.
    observation.release_residents() # Dispose observation without destroying the persistent inhabitant.
    assert(resident.get_parent() == outside and resident.get_instance_id() == identity and not resident.visible) # Restore the same logically indoor actor to its exterior population owner.
    room.free() # Remove disposable architecture after actor ownership is restored.
    var rebuilt: Node3D = HouseInteriorBuilder.build(parameters, Vector3(0.0, 1000.0, 0.0)) # Revisit the same household independently.
    root.add_child(rebuilt) # Register new room collision without replacing the resident.
    var revisit: HouseholdInteriorResidents = HouseholdInteriorResidents.new() # Observe the retained resident on the next visit.
    rebuilt.add_child(revisit) # Attach replacement observation ownership.
    revisit.initialize(rebuilt, String(home.key)) # Restore actual room activity from persistent household facts.
    assert(resident.get_instance_id() == identity and resident.get_inventory() == stock) # Preserve the same NPC and inventory across room reconstruction.
    clock.set_time_of_day_hours(10.0) # Send an ordinary resident outside during their daytime period.
    for frame: int in range(4000): # Bound the actual downstairs departure and original-space return.
        await physics_frame # Advance native actor movement and the authoritative household schedule.
        if not resident.home_routine.is_inside(): break # Stop after the actor reaches the real exit.
    assert(not resident.home_routine.is_inside() and resident._space == outside) # Return through the actual doorway into the original exterior frame.
    revisit.release_residents() # Release the final visited-room observation.
    rebuilt.free() # Retire replacement architecture after identity restoration.
    for frame: int in range(300): await physics_frame # Let the departing resident physically reach and walk their ordinary street circuit.
    clock.set_time_of_day_hours(23.0) # Send the same visible exterior resident home again at night.
    var walked: bool = false # Require actual visible movement before the next household entry.
    var before_return: Vector3 = resident.global_position # Retain the physical street trip origin.
    for frame: int in range(4000): # Bound the native exterior return-home walk.
        await physics_frame # Advance the production resident through actual exterior collision.
        if resident.global_position.distance_to(before_return) > 0.1: walked = true # Require real visible homeward progress.
        if resident.home_routine.is_inside(): break # Stop only after reaching the actual entrance.
    assert(walked and resident.home_routine.is_inside() and not resident.visible) # Enter the own home only after a real exterior approach.
    outside.free() # Release actual actor and exterior fixtures.
    clock.free() # Release the controlled authoritative world clock.
    print("PASS actual resident cooking, upper-floor bed sleep, breakfast, wake interruption, same-instance revisits, outdoor departure and save codec") # Report completed production household life checks.
    quit() # Finish the movement and persistence fixture.

func wait_activity(actor: Resident, activity: String) -> bool: # Wait for actual physical arrival at a household furnishing.
    for frame: int in range(6000): # Bound native movement without skipping through furniture.
        await physics_frame # Let the production NPC and real collision space advance.
        if actor.home_routine.pose.activity == activity: return true # Require the actual completed furniture-use pose.
    print("ACTIVITY STUCK ", activity, " position ", actor.world_position, " path index ", actor.home_routine._path_index, " path ", actor.home_routine._path, " slots ", actor.home_routine._activity, " collider ", actor._corpse_collider.transform) # Expose real failed waypoints for correction.
    return false # Reject unreachable activity rather than claiming visible home life.

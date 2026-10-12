extends SceneTree # Verify resident ownership when activation, party membership, death or exterior lifetime changes.

const LIFE: GDScript = preload("res://actors/npcs/households/tests/check_household_life.gd") # Reuse production actor behavior with model-free native fixtures.

class Resident extends "res://actors/npcs/households/tests/check_household_life.gd".Resident: # Keep this check focused on persistent death tagging rather than imported ragdoll art.
    var corpse_requested: bool = false # Record admission to the existing corpse presentation path.
    func _show_corpse() -> void: corpse_requested = true # Isolate unavailable imported physical skeletons from ownership assertions.

func _initialize() -> void: # Start after production classes register.
    run.call_deferred() # Compose fixtures after the scene tree initializes.

func fixture(seed_value: int) -> Dictionary: # Build a real house and observe its existing persistent resident.
    var outside: Node3D = LIFE.Exterior.new() # Retain the original population coordinate frame.
    root.add_child(outside) # Admit exterior ownership independently from the room.
    var recipe: HouseRecipe = HouseRecipe.new() # Resolve native architecture without imported art.
    recipe.layout = HouseRecipe.Layout.COTTAGE # Keep lifecycle checks independent from stair travel.
    recipe.seed_value = seed_value # Give each fixture a distinct persistent household identity.
    var exterior: Node3D = HouseGeometry.new().build(recipe) # Build the actual exterior metadata.
    exterior.name = "Lifecycle House %d" % seed_value # Retain deterministic entrance identity.
    outside.add_child(exterior) # Retain the exterior under its original population owner.
    var home: Dictionary = NpcHouseholdIdentity.from_exterior(exterior) # Resolve the production household key.
    var actor: Resident = Resident.new() # Keep actual routine, health, inventory and native body components.
    var route: Array[Vector2] = [Vector2(-4.0, -10.0), Vector2(4.0, -10.0)] # Preserve an ordinary outdoor patrol contract.
    actor.configure_space(outside, {"model": 0, "role": "city_peasant", "seed": seed_value, "route": route, "start": 0, "home": home}) # Bind the original resident record and home.
    actor._loot_record["household"] = {"key": home.key, "inside": true, "room_position": Vector3.ZERO, "activity": "sleep"} # Restore a resident already asleep in this household.
    outside.add_child(actor) # Compose real behavior and native body ownership.
    var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate() # Resolve actual production room dimensions.
    parameters["modules"] = exterior.get_meta("house_modules") # Preserve the exterior's exact room volumes.
    parameters["interior_key"] = home.key # Match the persistent inhabitant and container identity.
    var room: Node3D = HouseInteriorBuilder.build(parameters, Vector3(0.0, 1000.0, 0.0)) # Build actual detached room geometry.
    root.add_child(room) # Admit native room collision.
    var observer: HouseholdInteriorResidents = HouseholdInteriorResidents.new() # Observe the original actor without cloning.
    room.add_child(observer) # Bind observation lifetime to disposable room ownership.
    observer.initialize(room, String(home.key)) # Materialize the original sleeping resident.
    return {"outside": outside, "actor": actor, "room": room, "observer": observer} # Supply explicit fixture ownership to each lifecycle case.

func run() -> void: # Exercise changes that must never duplicate or strand an inhabitant.
    var clock: DayNightCycle = LIFE.Clock.new() # Use the real authoritative schedule interface.
    var environment: WorldEnvironment = WorldEnvironment.new() # Satisfy the inherited clock child contract.
    environment.name = "WorldEnvironment" # Match the production environmental lookup.
    clock.add_child(environment) # Keep the inherited onready reference valid.
    for title: String in ["Sun", "Moon"]: # Supply the clock's native celestial children.
        var light: DirectionalLight3D = DirectionalLight3D.new() # Keep clock fixtures independent from imported resources.
        light.name = title # Match the inherited light lookup.
        clock.add_child(light) # Complete authoritative clock composition.
    root.add_child(clock) # Admit schedule discovery through the production group.
    clock.set_time_of_day_hours(23.0) # Select the sleeping household period.
    var living: Dictionary = fixture(920051) # Compose the native activation and interruption case.
    var actor: Resident = living.actor # Retain the same original actor throughout this case.
    assert(actor.home_routine.pose.activity == "sleep") # Require the restored actual mattress pose.
    actor.set_active(false) # Simulate ordinary population distance deactivation.
    assert(actor.collision_layer == 0 and actor.collision_mask == 0) # Keep inactive inhabitants outside living interaction collision.
    actor.set_active(true) # Restore ordinary active household simulation.
    assert(actor.collision_layer == 4 and actor.collision_mask == 0) # Preserve resting posture without reinstating standing contacts.
    actor.home_routine.interrupt() # Yield the bed to dialogue or combat movement.
    assert(actor.home_routine.pose.activity.is_empty() and actor.collision_mask == (1 | 4)) # Restore the live standing body before another behavior moves it.
    assert(actor._corpse_collider.basis.y.dot(Vector3.UP) > 0.9) # Restore standing interaction orientation after waking.
    var party: Node3D = Node3D.new() # Represent the existing party's independent scene ownership.
    root.add_child(party) # Keep active companions outside disposable room lifetime.
    actor._loot_record[NpcAdventureCompanion.RECORD_KEY] = true # Use the existing authoritative party membership record.
    actor.reparent(party, true) # Model the ordinary party component's completed ownership transfer.
    actor._space = living.outside # Supply the party component's independently selected movement frame.
    assert(not actor.home_routine.tick(0.1, true) and not actor.home_routine.is_inside()) # Give party movement priority and release home occupancy.
    living.observer.release_residents() # Close the observed home after recruitment.
    assert(actor.get_parent() == party and actor.visible) # Preserve party ownership when disposing the household visit.
    living.room.free() # Dispose only room architecture and observation.
    actor._loot_record[NpcAdventureCompanion.RECORD_KEY] = false # Finish the isolated party fixture without invoking unrelated travel.
    party.free() # Retire the actor under its current owner.
    living.outside.free() # Release the retained exterior architecture.
    var dead: Dictionary = fixture(920052) # Compose a separate actual household death case.
    var victim: Resident = dead.actor # Retain the original health and household record.
    var death_point: Vector3 = victim.world_position # Capture the actual mattress location before death.
    victim._loot_record.health.set_health(0.0) # Mark the original persistent health state dead.
    victim._on_death() # Exercise the production villager death-to-household dispatch.
    victim.home_routine.interrupt() # Simulate releasing furniture after death.
    assert(victim.corpse_requested and victim._loot_record.household.inside) # Keep death presentation and logical occupancy under the original home.
    assert((victim._loot_record.household.room_position as Vector3).distance_to(death_point) < 0.001) # Preserve actual room-local death coordinates within detached-origin floating-point precision.
    assert(victim._loot_record.position.is_equal_approx(victim.home_routine.home.outside)) # Keep detached room coordinates out of later exterior spawning.
    dead.observer.release_residents() # Close the home without resurrecting or replacing its victim.
    assert(victim.get_parent() == dead.outside and not victim.visible and victim.collision_layer == 0) # Retain the same off-screen dead resident in its original population.
    assert(SaveCodec.valid(SaveCodec.encode(victim._loot_record))) # Keep death and occupancy facts serializable by the existing codec.
    dead.room.free() # Retire the disposable architecture after restoring resident ownership.
    dead.outside.free() # Retire the original actor and exterior together.
    var removed: Dictionary = fixture(920053) # Compose an independently removed exterior lifetime case.
    var retained: Resident = removed.actor # Keep the observed actor alive after its original population disappears.
    var record: Dictionary = retained._loot_record # Retain the same persistent record after actor cleanup.
    removed.outside.free() # Remove the original owner while the resident is observed in the separate room.
    removed.observer.release_residents() # Release observation against an expired original owner.
    assert(retained.is_queued_for_deletion() and record.household.inside) # Preserve saved occupancy while safely releasing an actor without a live population owner.
    removed.room.free() # Retire the remaining disposable room subtree.
    clock.free() # Release the authoritative fixture clock.
    print("PASS household activation, wake collision, party ownership, indoor death persistence and removed exterior teardown") # Report completed lifecycle coverage.
    quit() # Finish the focused native ownership check.

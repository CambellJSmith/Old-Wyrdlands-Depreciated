extends SceneTree # Verify shared casting, real swept impacts, lasting effects and primitive persistence.
const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve integrated actor and equipment dependencies before typed checks.

class FixtureActor extends CharacterBody3D: # Keep real actor collision and health without unrelated patrol or animation work.
    var vitality: HealthState = HealthState.new() # Retain real authoritative damage and protection rules.
    var combat: NpcCombat # Supply the optional directed retaliation contract without unrelated combat simulation.
    var last_source: Node3D # Observe actual hit attribution rather than intended targeting.
    var species: String = "wizard" # Supply a known magic-capable NPC identity.
    var record: Dictionary = {"npc_id": "magic-fixture"} # Reuse the actual NPC-style persistence contract.
    func get_health_state() -> HealthState: # Expose the real shared vitality pool.
        return vitality # Preserve actor-local health ownership.
    func get_relationship_species() -> String: # Supply canonical NPC magic loadout selection.
        return species # Keep authored species independent from visual models.
    func get_social_record() -> Dictionary: # Supply existing actor persistence ownership.
        return record # Keep the fixture's NPC-style record stable across snapshots.
    func get_social_space() -> Object: # Expose actual physical identity for directed relationship initialization.
        return get_world_3d() # Keep controlled actors in their actual shared physics space.
    func get_default_affection() -> float: # Supply supported initial directed NPC relationships.
        return 100.0 # Keep fixture hostility independent from player affinity.
    func receive_equipment_hit(hit: EquipmentHit) -> void: # Observe the actual caster and apply normal protected damage.
        last_source = hit.source # Retain actual hit attribution for collision interception checks.
        vitality.apply_damage(hit.damage) # Reuse actor-local wards, resistance and developer protection.
    func _physics_process(_delta: float) -> void: # Remain physically available without unrelated movement.
        pass # Keep actual spell availability guards active during controlled collision tests.

func _initialize() -> void: # Defer tests until the physics and global scene services exist.
    run.call_deferred() # Permit real actor ready callbacks and collision synchronization.

func actor(scene: Node3D, point: Vector3, id: String) -> FixtureActor: # Compose a real health-bearing collider with the production caster.
    var body: FixtureActor = FixtureActor.new() # Create a controlled physical actor.
    body.record["npc_id"] = id # Keep actual attribution and streaming identity unique.
    body.collision_layer = 4 # Match existing NPC collision geometry.
    body.position = point # Place physical actor coordinates before registration.
    var collision: CollisionShape3D = CollisionShape3D.new() # Compose real collision geometry.
    var shape: CapsuleShape3D = CapsuleShape3D.new() # Match ordinary humanoid actor footprint.
    shape.radius = 0.4 # Keep finite-width grazing tests geometrically meaningful.
    shape.height = 1.8 # Cover actual spell release and aim heights.
    collision.shape = shape # Bind the real physical humanoid shape.
    collision.position.y = 0.9 # Place the capsule above the actor's ground root.
    body.add_child(collision) # Compose actor collision before attaching it to the world.
    var magic: MagicCaster = MagicCaster.new() # Compose the actual shared caster and timed effects.
    magic.name = "MagicCaster" # Match production impact and strategy lookup.
    body.add_child(magic) # Let the caster bind actual owning health on ready.
    scene.add_child(body) # Register the composed actor and collision in the real physics world.
    return body # Supply the actual actor fixture to tests.

func reset(caster: MagicCaster, mana: float = 100.0) -> void: # Reset only mutable actor magic between independent gameplay scenarios.
    var data: Dictionary = caster.snapshot() # Keep canonical learned spell identities and slot validation.
    data.mana = mana # Restore ordinary finite fixture resources.
    data.cooldown = 0.0 # Remove previous scenario recovery timing.
    data.regen_delay = 0.0 # Remove previous scenario resource delay.
    data.effects = {} # Remove previous scenario timed effects.
    caster.restore(data) # Apply the production validated restoration path.
    caster.set_physics_process(false) # Keep explicit test advances deterministic between real collision waits.

func run() -> void: # Verify actual spell mechanics rather than only authored catalogue values.
    assert(SpellCatalogue.get_ids().size() == 31) # Require the complete authored personal, travelling and aimed construct spell collection.
    for id: StringName in SpellCatalogue.get_ids(): # Verify every canonical ability has coherent shared rule metadata.
        var spell: SpellDefinition = SpellCatalogue.get_spell(id) # Resolve the cached immutable definition.
        assert(spell != null and spell.get_cost() > 0.0 and spell.get_cast_time() > 0.0 and spell.get_cooldown() > 0.0) # Require finite actual casting restrictions.
        assert(SpellCatalogue.spell_from_tome(SpellCatalogue.tome_id(id)) == id) # Require physical learning books to resolve the same canonical ability.
    var scene: Node3D = Node3D.new() # Compose a real shared physics space.
    root.add_child(scene) # Register physical fixtures before advancing gameplay.
    var source: FixtureActor = actor(scene, Vector3.ZERO, "caster") # Compose the actual casting NPC fixture.
    var target: FixtureActor = actor(scene, Vector3(0, 0, -8), "target") # Compose the intended hostile aim target.
    var blocker: FixtureActor = actor(scene, Vector3(0, 0, -3), "interceptor") # Place another actual actor between the caster and intended target.
    var caster: MagicCaster = source.get_node("MagicCaster") # Resolve production shared casting rules.
    var target_magic: MagicCaster = target.get_node("MagicCaster") # Resolve production target effects and resources.
    var blocker_magic: MagicCaster = blocker.get_node("MagicCaster") # Resolve production intercepted effect ownership.
    for id: StringName in SpellCatalogue.get_ids(): caster.learn(id) # Permit all authored abilities for the controlled caster.
    reset(caster) # Begin deterministic mana and timing checks.
    source.vitality.set_health(40.0) # Create actual missing health for personal restoration.
    assert(caster.request_cast(&"mend")) # Begin a real prepared personal spell.
    caster._physics_process(0.2) # Advance only part of the authored preparation.
    assert(source.vitality.get_health() == 40.0 and caster.get_mana() == 100.0) # Require no premature healing or resource spending.
    caster.cancel_cast() # Interrupt the unfinished spell.
    assert(caster.get_mana() == 100.0 and source.vitality.get_health() == 40.0) # Require interrupted preparation to spend no mana or replay an impact.
    assert(caster.request_cast(&"mend")) # Prepare a new actual healing cast.
    caster._physics_process(0.46) # Complete the shared windup and delivery path.
    assert(source.vitality.get_health() == 75.0 and caster.get_mana() == 82.0) # Require capped actual healing and atomic authored mana spending.
    assert(not caster.request_cast(&"fire_bolt", target)) # Reject duplicate casting during shared recovery.
    reset(caster) # Begin insufficient resource checks independently.
    caster.drain_mana(99.0) # Leave a genuine insufficient mana pool.
    assert(not caster.request_cast(&"mend") and caster.get_mana() == 1.0) # Reject the whole cast without spending partial resources.
    reset(caster) # Begin resource regeneration expiry checks independently.
    caster.drain_mana(50.0) # Create actual resource recovery work.
    var recovery: Dictionary = caster.snapshot() # Preserve actual learned state while controlling delay timing.
    recovery.regen_delay = 0.0 # Begin recovery immediately for exact focus overlap testing.
    caster.restore(recovery) # Use the real validated state transition.
    caster.get_effects().apply(&"focus", 5.0, 1.0, source) # Apply a short concentration effect.
    caster._physics_process(3.0) # Cross the effect's expiry within one simulated update.
    assert(is_equal_approx(caster.get_mana(), 73.0)) # Count the bonus only while focus actually lasts.
    reset(target_magic) # Begin shared health protection scenarios.
    target.vitality.restore_full_health() # Restore actual health before damage checks.
    target_magic.get_effects().apply(&"ward", 45.0, 12.0, target) # Compose a real consumable barrier.
    assert(MagicImpact.damage(target, source, 25.0, target.global_position) == 0.0) # Absorb an incoming hit through the authoritative health filter.
    assert(target_magic.get_effects().get_power(&"ward") == 20.0) # Consume only protection actually used.
    assert(MagicImpact.damage(target, source, 30.0, target.global_position) == 10.0) # Pass barrier overflow through ordinary health damage.
    assert(not target_magic.get_effects().has_effect(&"ward")) # Remove a fully consumed barrier immediately.
    target.vitality.restore_full_health() # Restore actual health before combined protection checks.
    target_magic.get_effects().apply(&"stone_skin", 0.35, 15.0, target) # Apply timed damage resistance.
    target_magic.get_effects().apply(&"ward", 45.0, 12.0, target) # Compose resistance with a barrier.
    assert(MagicImpact.damage(target, source, 100.0, target.global_position) == 20.0) # Apply resistance before consuming finite ward protection.
    reset(target_magic) # Begin developer protection checks independently.
    target.vitality.set_infinite_health_enabled(true) # Enable actual shared health protection.
    target_magic.get_effects().apply(&"ward", 45.0, 12.0, target) # Install beneficial protection while developer health protection is active.
    MagicImpact.apply(SpellCatalogue.get_spell(&"venom_dart"), target, source, target.global_position) # Attempt actual hostile direct and lasting magic.
    assert(target.vitality.get_health() == 100.0 and not target_magic.get_effects().has_effect(&"poison") and target_magic.get_effects().get_power(&"ward") == 45.0) # Preserve health, avoid hostile statuses and leave unnecessary ward absorption untouched.
    target.vitality.set_infinite_health_enabled(false) # Restore ordinary health rules.
    reset(target_magic) # Begin precise periodic status timing checks.
    target_magic.get_effects().apply(&"poison", 4.0, 8.0, source) # Install attributed periodic poison.
    target_magic.get_effects().advance(2.5) # Cross multiple periodic pulses and retain a fractional remainder.
    assert(target.vitality.get_health() == 92.0 and target.last_source == source) # Apply every elapsed pulse through actual attacker attribution.
    target_magic.get_effects().apply(&"poison", 2.0, 8.0, blocker) # Refresh a weaker duplicate status without additive stacking.
    target_magic.get_effects().advance(0.5) # Reach the existing pulse phase rather than a freshly reset timer.
    assert(target.vitality.get_health() == 88.0 and target.last_source == source) # Preserve stronger potency and the original strongest attacker.
    target_magic.get_effects().cleanse() # Remove harmful statuses through actual spell utility.
    target_magic.get_effects().advance(8.0) # Attempt further pulses after cleansing.
    assert(target.vitality.get_health() == 88.0) # Prevent cleansed periodic damage from continuing.
    target_magic.get_effects().apply(&"haste", 1.35, 2.0, target) # Apply actual movement enhancement.
    target_magic.get_effects().apply(&"frost", 0.5, 1.0, source) # Compose an actual hostile slow.
    assert(is_equal_approx(target_magic.get_effects().movement_multiplier(), 0.675)) # Combine haste and frost without changing permanent movement stats.
    target_magic.get_effects().advance(1.0) # Expire the shorter hostile slow.
    assert(is_equal_approx(target_magic.get_effects().movement_multiplier(), 1.35)) # Preserve the longer beneficial status independently.
    target_magic.get_effects().advance(1.0) # Expire the remaining movement enhancement.
    assert(target_magic.get_effects().movement_multiplier() == 1.0) # Restore ordinary movement after all timed modifiers expire.
    reset(caster) # Begin interruption checks with full finite resources.
    assert(caster.request_cast(&"fire_bolt", target)) # Start an actual prepared offensive spell.
    caster.get_effects().apply(&"silence", 1.0, 1.0, target) # Apply hostile interruption during windup.
    caster._physics_process(0.2) # Run actual shared preparation revalidation.
    assert(not caster.is_casting() and caster.get_mana() == 100.0) # Interrupt the unfinished spell without charging undelivered magic.
    assert(not caster.request_cast(&"mend")) # Prevent personal casting while silence remains.
    caster.get_effects().advance(0.8) # Expire actual silence timing.
    assert(caster.request_cast(&"mend")) # Restore shared casting eligibility after the control effect expires.
    caster.cancel_cast() # Release this eligibility-only preparation.
    reset(caster) # Begin real physics interception checks.
    reset(target_magic) # Remove previous target status and resource fixtures.
    reset(blocker_magic) # Keep intercepted periodic effect timing deterministic.
    source.vitality.restore_full_health() # Restore actual caster availability.
    target.vitality.restore_full_health() # Restore the intended target's actual health.
    blocker.vitality.restore_full_health() # Restore the intervening target's actual health.
    await physics_frame # Register all real collision transforms.
    await physics_frame # Finish physical synchronization before casting.
    assert(caster.request_cast(&"fire_bolt", target)) # Prepare real travelling magic toward the intended actor.
    caster._physics_process(0.31) # Complete preparation and launch the actual authored sweep scene.
    caster.set_physics_process(false) # Hold resource timing deterministic while physical delivery proceeds.
    var projectiles: Array[Node] = get_nodes_in_group("magic_projectile") # Resolve the actual live projectile delivery.
    assert(projectiles.size() == 1) # Require exactly one accepted travelling cast.
    var projectile: SpellProjectile = projectiles[0] as SpellProjectile # Retain the actual physical delivery for duplicate impact checks.
    projectile._physics_process(0.5) # Sweep through all potential blockers in one large physics interval.
    assert(blocker.vitality.get_health() == 82.0 and target.vitality.get_health() == 100.0 and blocker.last_source == source) # Hit the real intervening actor with correct caster attribution.
    projectile._physics_process(0.5) # Attempt duplicate delivery before deferred removal.
    assert(blocker.vitality.get_health() == 82.0) # Make already consumed projectile callbacks inert.
    assert(blocker_magic.get_effects().has_effect(&"burn")) # Apply the lasting effect to the actor actually intercepted.
    blocker_magic.get_effects().clear() # Remove intercepted burn before independent blocker tests.
    var wall: StaticBody3D = StaticBody3D.new() # Compose actual thin solid cover for fast-spell testing.
    var wall_collision: CollisionShape3D = CollisionShape3D.new() # Compose the cover's real collider.
    var box: BoxShape3D = BoxShape3D.new() # Make a thin wall crossed by an entire long frame of travel.
    box.size = Vector3(2, 3, 0.05) # Keep the cover narrow enough to expose discrete movement tunnelling.
    wall_collision.shape = box # Bind actual solid cover geometry.
    wall.add_child(wall_collision) # Compose the physical cover.
    wall.position = Vector3(0, 1, -1.3) # Put cover before both physical actor targets.
    scene.add_child(wall) # Register real static geometry.
    await physics_frame # Synchronize newly added cover.
    await physics_frame # Finish cover collision registration.
    reset(caster) # Restore a valid independent travelling cast.
    var world: MagicProjectileWorld = MagicProjectileWorld.for_caster(caster) # Resolve actual spell-space ownership.
    assert(world.spawn(caster, SpellCatalogue.get_spell(&"sun_lance"), Vector3(0, 1.2, 0), Vector3.FORWARD)) # Launch a fast real finite-width spell into solid cover.
    projectile = get_nodes_in_group("magic_projectile")[0] as SpellProjectile # Resolve the accepted delivery scene.
    projectile._physics_process(0.5) # Sweep far beyond the thin cover in one frame.
    assert(target.vitality.get_health() == 100.0 and blocker.vitality.get_health() == 82.0) # Prevent travelling magic from tunnelling through cover.
    wall.free() # Remove cover before grazing-width checks.
    blocker.global_position = Vector3(8, 0, -3) # Move the previous intervening actor away from the cast path.
    target.global_position = Vector3(0.49, 0, -4) # Put the target just beyond a centre-line ray but within the visible projectile width.
    await physics_frame # Synchronize moved actual target colliders.
    await physics_frame # Complete the physical grazing fixture.
    assert(world.spawn(caster, SpellCatalogue.get_spell(&"sun_lance"), Vector3(0, 1.2, 0), Vector3.FORWARD)) # Launch straight past the off-axis target centre.
    projectile = get_nodes_in_group("magic_projectile")[0] as SpellProjectile # Resolve actual finite-width delivery.
    projectile._physics_process(0.3) # Sweep the authored sphere through the real target's edge.
    assert(target.vitality.get_health() == 62.0) # Catch contacts a centre-line ray would incorrectly miss.
    reset(target_magic) # Remove target fixtures before life-drain checks.
    target.vitality.restore_full_health() # Create ordinary living life-drain stock.
    source.vitality.set_health(40.0) # Create meaningful missing caster health.
    target_magic.get_effects().apply(&"ward", 20.0, 10.0, target) # Protect most of the siphon strike.
    MagicImpact.apply(SpellCatalogue.get_spell(&"siphon_orb"), target, source, target.global_position) # Apply actual life theft through protected health damage.
    assert(target.vitality.get_health() == 96.0 and source.vitality.get_health() == 42.0) # Heal only from actual damage that passed the ward.
    target.vitality.set_health(0.0) # Make the potential healing recipient a real corpse.
    assert(not MagicImpact.apply(SpellCatalogue.get_spell(&"mending_orb"), target, source, target.global_position)) # Reject restorative impacts on dead actors.
    assert(target.vitality.is_dead() and not target_magic.get_effects().is_active()) # Prevent accidental resurrection and clear all corpse statuses.
    reset(caster) # Begin detached persistence checks independently.
    caster.get_effects().apply(&"poison", 4.0, 8.0, blocker) # Record a real attributed lasting status.
    caster.get_effects().advance(0.4) # Retain an actual fractional next-pulse phase.
    var frozen: Dictionary = caster.snapshot() # Freeze learned abilities, resources and active statuses.
    assert(MagicSave.valid(frozen)) # Require the complete shared casting state to be semantically saveable.
    var decoded: Variant = SaveCodec.decode(JSON.parse_string(JSON.stringify(SaveCodec.encode(frozen)))) # Exercise real numeric JSON and codec round-trip behaviour.
    assert(MagicSave.valid(decoded)) # Accept the actual persisted primitive representation.
    caster.get_effects().cleanse() # Mutate live statuses after freezing.
    assert(frozen.effects.has("poison")) # Ensure background snapshots do not share live status containers.
    caster.restore(decoded) # Restore actual elapsed status and resource state.
    assert(caster.snapshot() == frozen) # Restore without resetting duration, tick phase or replaying initial impact.
    var invalid: Dictionary = frozen.duplicate(true) # Corrupt a detached status payload.
    invalid.effects.poison[1] = -1.0 # Introduce an invalid expiry duration.
    assert(not MagicSave.valid(invalid)) # Reject incompatible magic before a save can replace a valid slot.
    assert(MagicSave.valid({})) # Keep pre-magic saves compatible without inventing historical active effects.
    scene.free() # Release real actors, sweeps and weak attribution references together.
    print("PASS shared casts, mana, windup, interruption, cooldown, exact focus expiry, wards, resistance, timed statuses, cleansing, real interception, thin cover, grazing width, life theft, corpse restrictions and JSON persistence") # Report verified actual magic mechanics.
    quit() # Finish the headless regression successfully.

extends "res://actors/magic/tests/check_magic.gd" # Reuse real health-bearing collision fixtures for tactical magic integration checks.

func reset(caster: MagicCaster, mana: float = 100.0) -> void: # Keep real transfer scenarios independent from automatic resource regeneration.
    super.reset(caster, mana) # Restore actual validated ability and resource ownership.
    var state: Dictionary = caster.snapshot() # Retain the actual restored resources and learned abilities.
    state.regen_delay = 2.0 # Delay unrelated regeneration while advancing a controlled preparation.
    caster.restore(state) # Install the controlled timing through real persistence validation.
    caster.set_physics_process(false) # Keep explicit test advances deterministic.

func run() -> void: # Verify distinct control, offence, support, propagation and resource interactions.
    var scene: Node3D = Node3D.new() # Compose one actual shared physical world.
    root.add_child(scene) # Register production scene ownership.
    var source: FixtureActor = actor(scene, Vector3.ZERO, "variety-caster") # Compose the actual caster and health model.
    var target: FixtureActor = actor(scene, Vector3(0, 0, -3), "variety-target") # Compose an actual contacted recipient.
    var caster: MagicCaster = source.get_node("MagicCaster") # Resolve shared spell and resource ownership.
    var recipient: MagicCaster = target.get_node("MagicCaster") # Resolve shared target statuses.
    for id: StringName in SpellCatalogue.get_ids(): caster.learn(id) # Permit each supported ability in controlled interaction scenarios.
    reset(caster) # Begin deterministic resource and status state.
    reset(recipient) # Keep target status timing under explicit test control.
    assert(MagicImpact.apply(SpellCatalogue.get_spell(&"entangling_seed"), target, source, target.global_position)) # Deliver an actual movement-control spell.
    assert(recipient.get_effects().movement_multiplier() == 0.0 and target.is_physics_processing()) # Root voluntary movement while preserving actor physics and casting availability.
    assert(recipient.request_cast(&"mend")) # Permit rooted actors to fight back with magic.
    recipient.cancel_cast() # Release the eligibility-only personal preparation.
    recipient.get_effects().advance(3.0) # Cross exact root expiry through real status timing.
    assert(recipient.get_effects().movement_multiplier() == 1.0) # Restore base movement after control expires.
    reset(recipient) # Begin compound vulnerability and protection checks.
    target.vitality.restore_full_health() # Supply actual health before protected damage.
    recipient.get_effects().apply(&"vulnerability", 0.4, 8.0, source) # Install an actual setup curse.
    recipient.get_effects().apply(&"stone_skin", 0.35, 8.0, target) # Combine ordinary resistance with vulnerability.
    recipient.get_effects().apply(&"ward", 5.0, 8.0, target) # Add consumable protection after resistance.
    assert(is_equal_approx(MagicImpact.damage(target, source, 10.0, target.global_position), 4.1)) # Apply vulnerability before resistance and ward without duplicate damage multiplication.
    recipient.get_effects().apply(&"ward", 30.0, 8.0, target) # Add real beneficial protection to strip.
    recipient.get_effects().apply(&"haste", 1.35, 8.0, target) # Add another real beneficial modifier.
    recipient.get_effects().apply(&"poison", 4.0, 8.0, source) # Keep a separate harmful status during hostile dispelling.
    MagicImpact.apply(SpellCatalogue.get_spell(&"null_orb"), target, source, target.global_position) # Deliver actual hostile buff removal.
    assert(not recipient.get_effects().has_effect(&"ward") and not recipient.get_effects().has_effect(&"haste") and recipient.get_effects().has_effect(&"poison") and recipient.get_effects().has_effect(&"vulnerability")) # Strip beneficial magic while retaining unrelated harmful curses.
    recipient.get_effects().apply(&"silence", 1.0, 4.0, source) # Apply a hostile state that prevents personal cleansing.
    MagicImpact.apply(SpellCatalogue.get_spell(&"cleansing_orb"), target, source, target.global_position) # Cleanse a silenced recipient through another actor's physical delivery.
    assert(not recipient.get_effects().is_active()) # Remove all supported harmful statuses including roots and silence.
    MagicImpact.apply(SpellCatalogue.get_spell(&"aegis_orb"), target, source, target.global_position) # Deliver actual projectile protection support.
    assert(recipient.get_effects().get_power(&"ward") == 40.0) # Install protection on the contacted recipient rather than the caster.
    reset(recipient) # Remove protection before periodic support and draining checks.
    target.vitality.set_health(40.0) # Supply meaningful missing health for sustained support.
    MagicImpact.apply(SpellCatalogue.get_spell(&"renewal_orb"), target, source, target.global_position) # Install actual ally regeneration.
    recipient.get_effects().advance(2.0) # Advance actual periodic restoration pulses.
    assert(target.vitality.get_health() == 50.0) # Restore capped living health over time instead of a renamed instant heal.
    reset(recipient) # Remove regeneration before life theft.
    source.vitality.set_health(40.0) # Supply actual missing caster health.
    target.vitality.restore_full_health() # Supply actual drainable recipient health.
    recipient.get_effects().apply(&"ward", 6.0, 10.0, target) # Protect part of the first drain pulses.
    MagicImpact.apply(SpellCatalogue.get_spell(&"leeching_mark"), target, source, target.global_position) # Install attributed actual periodic life theft.
    recipient.get_effects().advance(2.0) # Resolve protected and partially exposed drain pulses.
    assert(target.vitality.get_health() == 98.0 and source.vitality.get_health() == 41.0) # Heal only from actual health removed after shielding.
    var saved: Dictionary = recipient.snapshot() # Freeze the new status through actual primitive persistence.
    assert(MagicSave.valid(JSON.parse_string(JSON.stringify(saved)))) # Validate every new periodic status through the real JSON save schema.
    reset(caster, 20.0) # Begin a genuinely depleted receiving mana pool.
    reset(recipient, 7.0) # Supply less mana than the authored transfer requests.
    MagicImpact.apply(SpellCatalogue.get_spell(&"mage_leech"), target, source, target.global_position) # Transfer resources through the actual contact and shared impact rules.
    assert(caster.get_mana() == 27.0 and recipient.get_mana() == 0.0) # Restore only available actual mana rather than the requested amount.
    reset(caster, 20.0) # Begin actual health-for-resource casting.
    source.vitality.set_health(40.0) # Supply payable nonlethal sacrifice stock.
    caster.get_effects().apply(&"ward", 45.0, 12.0, source) # Ensure ordinary protection cannot erase a resource sacrifice.
    assert(caster.request_cast(&"blood_pact")) # Prepare the actual utility ability.
    caster._physics_process(0.51) # Complete real delivery and ordinary mana charging.
    assert(source.vitality.get_health() == 20.0 and caster.get_mana() == 47.0 and caster.get_effects().get_power(&"ward") == 45.0) # Pay real health and net mana while retaining unrelated shielding.
    reset(caster, 20.0) # Begin insufficient sacrifice validation.
    source.vitality.set_health(20.0) # Supply health that cannot safely pay the whole sacrifice.
    assert(caster.request_cast(&"blood_pact")) # Permit preparation before release validates actual payable health.
    caster._physics_process(0.51) # Attempt actual nonlethal resource conversion.
    assert(source.vitality.get_health() == 20.0 and caster.get_mana() == 20.0) # Reject the entire unpaid utility without killing or charging the caster.
    reset(caster) # Remove prior personal modifiers before offensive composition.
    reset(recipient) # Remove prior target modifiers before outgoing damage checks.
    source.vitality.restore_full_health() # Restore actual actor eligibility.
    target.vitality.restore_full_health() # Supply an ordinary unprotected hit recipient.
    caster.get_effects().apply(&"empower", 0.35, 12.0, source) # Apply a real personal offence buff.
    caster.get_effects().apply(&"weakness", 0.45, 9.0, target) # Combine a real hostile weakening curse.
    assert(is_equal_approx(MagicImpact.damage(target, source, 10.0, target.global_position), 7.425)) # Multiply ordinary spell damage once through both offensive effects.
    reset(caster) # Remove outgoing modifiers before propagation checks.
    reset(recipient) # Hold target timing deterministic during collision synchronization.
    target.vitality.restore_full_health() # Restore the direct chain recipient.
    var second: FixtureActor = actor(scene, Vector3(2, 0, -3), "variety-second") # Compose a real nearby chain recipient.
    var third: FixtureActor = actor(scene, Vector3(4, 0, -3), "variety-third") # Compose a real farther jump recipient.
    for body: FixtureActor in [source, target, second, third]: # Register actual physical participants in production area lookup.
        body.add_to_group("npc") # Use the actual shared spatial actor index.
        reset(body.get_node("MagicCaster")) # Freeze unrelated resource and periodic timing.
    await physics_frame # Register all actual collision transforms.
    await physics_frame # Complete physical synchronization before indexed propagation.
    NearbyActorIndex.invalidate() # Rebuild the shared index after controlled fixture membership changes.
    MagicImpact.apply(SpellCatalogue.get_spell(&"chain_lightning"), target, source, target.global_position + Vector3.UP) # Deliver actual bounded fading secondary impacts.
    assert(target.vitality.get_health() == 80.0 and second.vitality.get_health() == 86.0 and is_equal_approx(third.vitality.get_health(), 90.2)) # Hit distinct nearest recipients with fading damage and no repeat primary impact.
    assert(source.vitality.get_health() == 100.0) # Keep the caster outside its own hostile propagation.
    for body: FixtureActor in [target, second, third]: body.vitality.restore_full_health() # Reset actual life pools for cover-aware bursts.
    var wall: StaticBody3D = StaticBody3D.new() # Compose real scenery between nearby recipients.
    var collision: CollisionShape3D = CollisionShape3D.new() # Compose actual cover collision.
    var shape: BoxShape3D = BoxShape3D.new() # Supply thin cover that must block secondary magic.
    shape.size = Vector3(0.1, 3, 8) # Extend cover across the intended secondary contact paths.
    collision.shape = shape # Bind the actual cover shape.
    wall.add_child(collision) # Compose the real static obstacle.
    wall.position = Vector3(1, 1, -3) # Separate the primary contact from both jump recipients.
    scene.add_child(wall) # Register cover in the actual physics world.
    await physics_frame # Synchronize real cover geometry.
    await physics_frame # Complete real cover synchronization.
    MagicImpact.apply(SpellCatalogue.get_spell(&"chain_lightning"), target, source, target.global_position + Vector3.UP) # Attempt actual chain propagation through scenery.
    assert(target.vitality.get_health() == 80.0 and second.vitality.get_health() == 100.0 and third.vitality.get_health() == 100.0) # Stop every blocked jump before unrelated actors receive damage.
    target.vitality.restore_full_health() # Reset the nearby exposed actor before a personal burst.
    MagicImpact.apply(SpellCatalogue.get_spell(&"thunderclap"), source, source, source.global_position + Vector3.UP) # Deliver a real caster-safe self area attack.
    assert(target.vitality.get_health() < 100.0 and second.vitality.get_health() == 100.0 and source.vitality.get_health() == 100.0) # Respect actual distance, cover and caster exclusion on personal area damage.
    target.vitality.restore_full_health() # Reset the exposed recipient before actual scenery-triggered delivery.
    var world: MagicProjectileWorld = MagicProjectileWorld.for_caster(caster) # Reuse authored physical projectile ownership.
    assert(world.spawn(caster, SpellCatalogue.get_spell(&"starburst"), source.global_position + Vector3.UP * 1.2, Vector3.RIGHT)) # Launch an actual area projectile into real scenery.
    var projectile: SpellProjectile = get_nodes_in_group("magic_projectile")[0] # Resolve the actual finite-width travelling delivery.
    projectile._physics_process(0.1) # Sweep to the real wall contact and invoke its exposed-side burst.
    assert(target.vitality.get_health() < 100.0 and second.vitality.get_health() == 100.0 and source.vitality.get_health() == 100.0) # Explode on scenery while respecting cover, caster exclusion and physical delivery.
    var player: FirstPersonPlayer = preload("res://actors/player/first_person_player.tscn").instantiate() # Compose the actual player weapon and resource contract.
    scene.add_child(player) # Initialize actual shared player damage modifiers.
    player.set_physics_process(false) # Keep physical player movement outside the explicit weapon impact check.
    player.position = Vector3(50, 20, 0) # Keep the player fixture clear of unrelated area contacts.
    var player_magic: MagicCaster = player.get_node("MagicCaster") # Resolve actual offensive player status ownership.
    player_magic.get_effects().apply(&"empower", 0.35, 12.0, player) # Apply a real personal weapon enhancement.
    player_magic.get_effects().apply(&"weakness", 0.45, 9.0, source) # Apply a real hostile player weakening curse.
    target.vitality.restore_full_health() # Supply actual unprotected health for real weapon hit delivery.
    var hit: EquipmentHit = EquipmentHit.create(player, EquipmentCatalog.get_definition(&"iron_sword"), target.global_position, Vector3.UP) # Create the actual production weapon hit contract.
    target.receive_equipment_hit(hit) # Deliver through the target's ordinary physical hit receiver.
    assert(is_equal_approx(target.vitality.get_health(), 79.21)) # Apply both offensive effects once to actual physical player weapon damage.
    scene.free() # Release actor filters, cover and disposable feedback ownership.
    print("PASS roots, vulnerability/protection order, hostile dispel, ally cleanse/protection/regeneration, shield-aware periodic life theft, conserved mana theft, nonlethal blood sacrifice, offensive modifiers, fading chain contacts and cover-aware caster-safe area attacks") # Report distinct production mechanics covered by actual actor and physics checks.
    quit() # Complete the tactical magic regression successfully.

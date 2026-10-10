extends SceneTree # Verify real NPC combat decisions and shared projectile ownership limits.
const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve real gameplay dependencies before composed actor fixtures.

class Mage extends CharacterBody3D: # Compose actual combat and casting without unrelated patrol or rig timing.
    var affection: AffectionState = AffectionState.new(0.0) # Supply explicit player hostility for combat decisions.
    var health: HealthState = HealthState.new() # Reuse authoritative protection and damage rules.
    var combat: NpcCombat # Compose the production target and action controller.
    var magic: MagicCaster # Compose the production shared spell controller.
    var record: Dictionary = {"npc_id": "controlled-mage"} # Supply stable relationship and persistence ownership.
    var space: Object # Permit controlled travel boundary changes.
    func _ready() -> void: # Bind actual actor composition before combat runs.
        space = get_world_3d() # Begin in the actual shared exterior space.
        add_to_group("npc") # Register with the production nearby actor index.
        combat = NpcCombat.new() # Reuse actual hostility, target selection and action timing.
        combat.name = "Combat" # Expose shared composition to the caster.
        add_child(combat) # Retain controller lifetime under the actor.
        combat.configure(self, affection, health) # Bind authoritative resources and relationships.
        magic = MagicCaster.new() # Reuse real mana and effects rather than a fixture implementation.
        magic.name = "MagicCaster" # Expose production composition contracts.
        add_child(magic) # Initialize actual innate wizard abilities.
    func _physics_process(_delta: float) -> void: # Keep physical availability without unrelated movement.
        pass # Advance decisions explicitly for deterministic checks.
    func get_health_state() -> HealthState: # Expose authoritative actor health.
        return health # Preserve shared damage ownership.
    func get_social_record() -> Dictionary: # Expose stable relationship and save ownership.
        return record # Retain actual mutable NPC persistence.
    func get_social_space() -> Object: # Expose the actor's actual casting space.
        return space # Permit controlled travel boundary checks.
    func get_relationship_species() -> String: # Assign a coherent innate magic loadout.
        return "wizard" # Keep the fixture independent from visual model indices.
    func get_default_affection() -> float: # Supply supported relationship initialization.
        return 100.0 # Keep directed NPC relationships separate from player hostility.
    func perform_action(_action: String) -> bool: # Allow the production strategy to reserve an action.
        return true # Remove rig timing from spell decision assertions.

func _initialize() -> void: # Start after scene services exist.
    run.call_deferred() # Permit actor ready and physics synchronization.

func reset(caster: MagicCaster, mana: float = 100.0) -> void: # Reset scenarios through validated production restoration.
    var state: Dictionary = caster.snapshot() # Retain actual ability ownership.
    state.mana = mana # Set the controlled resource pool.
    state.cooldown = 0.0 # Remove preceding recovery timing.
    state.regen_delay = 2.0 # Prevent explicit simulation advances from obscuring finite spending.
    state.effects = {} # Remove prior scenario statuses.
    caster.restore(state) # Use actual validation and resource restoration.
    caster.set_physics_process(false) # Keep explicit advances deterministic.

func run() -> void: # Verify hostile casting, interruption, friendly restoration and bounded delivery.
    var scene: Node3D = Node3D.new() # Compose a real shared physical world.
    root.add_child(scene) # Register production scene services.
    var mage: Mage = Mage.new() # Compose actual NPC combat and magic.
    scene.add_child(mage) # Initialize production components.
    var player: FirstPersonPlayer = preload("res://actors/player/first_person_player.tscn").instantiate() # Compose the actual player resource and collision model.
    scene.add_child(player) # Bind actual player health and mana.
    player.set_physics_process(false) # Hold aim target placement without player movement.
    player.position = Vector3(0, 0, -8) # Supply a clear ranged engagement.
    await physics_frame # Synchronize real target collision.
    reset(mage.magic) # Begin with a controlled finite resource pool.
    assert(mage.combat.tick(0.3) and mage.magic.is_casting()) # Require actual combat to choose shared magic against the real player.
    mage.magic._physics_process(0.26) # Complete anti-caster preparation through the real shared rules.
    assert(mage.magic.get_mana() == 82.0 and get_nodes_in_group("magic_projectile").size() == 1) # Require finite mana spending and actual travelling delivery.
    var projectile: SpellProjectile = get_nodes_in_group("magic_projectile")[0] # Resolve the actual delivered projectile.
    projectile._physics_process(0.3) # Sweep through the actual player's collider.
    assert(player.get_health_state().get_health() == 78.0 and player.get_node("MagicCaster").get_mana() == 82.0) # Require actual shared health and mana impact on the player.
    reset(mage.magic, 0.0) # Exhaust actual NPC resources.
    assert(mage.combat.get_attack_reach() == NpcCombat.REACH and not NpcMagicStrategy.try_cast(mage.magic, player)) # Require physical fallback when no spell can be afforded.
    reset(mage.magic) # Restore the next interruption scenario.
    assert(mage.magic.request_cast(&"fire_bolt", player)) # Begin actual hostile preparation.
    mage.affection.set_score(100.0) # Pacify the actual directed player relationship.
    mage.magic._physics_process(0.4) # Recheck hostility at actual release.
    assert(mage.magic.get_mana() == 100.0 and get_nodes_in_group("magic_projectile").is_empty()) # Reject pacified target delivery without charging resources.
    assert(mage.magic.request_cast(&"mend")) # Begin a real personal preparation.
    mage.magic.get_effects().apply(&"silence", 1.0, 0.1, player) # Interrupt before the next simulation callback.
    assert(not mage.magic.is_casting()) # Require immediate interruption even if silence expires during a later long frame.
    reset(mage.magic) # Remove preceding hostile status state.
    mage.magic.learn(&"mending_orb") # Grant supported friendly travelling magic through the shared API.
    player.get_health_state().set_health(40.0) # Supply a real living recipient in need of restoration.
    assert(mage.magic.request_cast(&"mending_orb", player)) # Permit explicit friendly targeting independently from hostility.
    mage.magic._physics_process(0.41) # Complete real friendly projectile preparation.
    assert(mage.magic.get_mana() == 82.0) # Require finite friendly delivery spending.
    projectile = get_nodes_in_group("magic_projectile")[0] # Resolve actual friendly delivery.
    projectile._physics_process(0.5) # Sweep to the physically contacted player.
    assert(player.get_health_state().get_health() == 72.0) # Restore the real contacted living ally.
    reset(mage.magic) # Begin over-budget delivery checks.
    var reservations: Array[Node] = [] # Hold controlled existing live delivery reservations.
    for index: int in range(MagicProjectileWorld.MAX_PROJECTILES): # Fill the shared scene budget through real group ownership.
        var reservation: Node = Node.new() # Compose one controlled existing delivery owner.
        scene.add_child(reservation) # Register the actual group reservation in this scene.
        reservation.add_to_group("magic_projectile") # Consume a real shared delivery slot.
        reservations.append(reservation) # Retain cleanup ownership.
    assert(mage.magic.request_cast(&"mending_orb", player)) # Prepare a valid spell before final budget validation.
    mage.magic._physics_process(0.41) # Attempt actual delivery against the full budget.
    assert(mage.magic.get_mana() == 100.0 and get_nodes_in_group("magic_projectile").size() == MagicProjectileWorld.MAX_PROJECTILES) # Reject excess delivery without spending mana or exceeding the cap.
    for reservation: Node in reservations: reservation.free() # Release controlled budget owners immediately.
    reset(mage.magic) # Begin coordinate-space isolation checks.
    assert(mage.magic.request_cast(&"mend")) # Prepare a real spell in the current physical space.
    mage.space = scene # Simulate an actual change of casting coordinate space.
    mage.magic._physics_process(0.5) # Cross preparation completion after travel.
    assert(not mage.magic.is_casting() and mage.magic.get_mana() == 100.0) # Cancel travel-spanning preparation without a delayed impact.
    mage.space = mage.get_world_3d() # Restore the original physical casting space.
    assert(mage.magic.request_cast(&"mending_orb", player)) # Prepare a real travelling ability before a second travel boundary.
    mage.magic._physics_process(0.41) # Deliver a real disposable projectile.
    projectile = get_nodes_in_group("magic_projectile")[0] # Resolve the actual pending travelling delivery.
    mage.space = scene # Move the caster into a different coordinate identity.
    projectile._physics_process(0.5) # Advance actual delivery after the source changes space.
    assert(get_nodes_in_group("magic_projectile").is_empty() and player.get_health_state().get_health() == 72.0) # Expire cross-space delivery before unrelated coordinates can receive impact.
    mage.space = mage.get_world_3d() # Restore shared physical identity for actual tactical counter decisions.
    reset(mage.magic) # Supply a finite actual resource pool for a protection counter.
    var target_magic: MagicCaster = player.get_node("MagicCaster") # Resolve the real hostile player's status component.
    target_magic.get_effects().apply(&"ward", 40.0, 12.0, player) # Supply actual protection that warrants a tactical dispel.
    assert(NpcMagicStrategy.ranged_spell(mage.magic, player) == &"null_orb") # Require actual NPC decisions to counter protection rather than blindly dealing damage.
    mage.affection.set_score(0.0) # Restore explicit hostility before real counter delivery.
    assert(mage.magic.request_cast(&"null_orb", player)) # Prepare the actual selected tactical counter.
    mage.magic._physics_process(0.46) # Deliver the counter through finite shared preparation.
    projectile = get_nodes_in_group("magic_projectile")[0] # Resolve the actual tactical travelling delivery.
    projectile._physics_process(0.5) # Sweep to the protected player's physical collider.
    assert(not target_magic.get_effects().has_effect(&"ward") and mage.magic.get_mana() == 76.0) # Strip actual protection with real finite spending and no free NPC counter.
    mage.magic.learn(&"blood_pact") # Grant an actual authored sacrifice ability through shared knowledge ownership.
    var sacrifice: Dictionary = mage.magic.snapshot() # Preserve validated actual NPC learned state.
    sacrifice.known.erase("focus") # Select the real sacrifice decision independently from a wizard's concentration alternative.
    sacrifice.mana = 20.0 # Supply a genuinely depleted resource pool with a payable preparation cost.
    sacrifice.cooldown = 0.0 # Remove the preceding tactical counter recovery.
    sacrifice.regen_delay = 2.0 # Hold ordinary regeneration outside the controlled sacrifice preparation.
    mage.magic.restore(sacrifice) # Install controlled state through actual production validation.
    mage.magic.set_physics_process(false) # Advance preparation explicitly without unrelated timing.
    mage.health.restore_full_health() # Supply actual healthy sacrifice stock.
    assert(NpcMagicStrategy.try_cast(mage.magic, player)) # Require real NPC decisions to choose an available health-for-mana trade.
    mage.magic._physics_process(0.51) # Complete the actual shared sacrifice and completed-cast cost.
    assert(mage.health.get_health() == 80.0 and mage.magic.get_mana() == 47.0) # Pay actual NPC health for finite resources through the shared player/NPC spell rules.
    scene.free() # Release real actor filters and disposable scene ownership.
    print("PASS NPC offensive decisions, finite mana and melee fallback, pacification, immediate silence interruption, friendly projectile healing, shared delivery cap and travel isolation") # Report production behavior covered by actual physics and actor composition.
    quit() # Finish deterministic NPC integration checks.

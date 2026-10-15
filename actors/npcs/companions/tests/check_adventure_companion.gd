extends SceneTree # Exercise recruitment, persistence, protection and corpse looting through production NPC composition.

func _initialize() -> void: # Run after the headless scene tree has completed initialization.
    run.call_deferred() # Match the repository's existing standalone headless test pattern.

func run() -> void: # Build the minimum live world needed for real villager and player behaviour.
    LootSession.records.clear() # Isolate persistent NPC records from other headless tests.
    var game: Node3D = Node3D.new() # Own the test world and player through ordinary scene composition.
    root.add_child(game) # Enter the tree before instantiating gameplay scenes.
    var world: Node3D = load("res://world/environments/basic_world.tscn").instantiate() as Node3D # Reuse production terrain and collision ownership.
    world.name = "World" # Preserve the standard gameplay hierarchy name.
    game.add_child(world) # Make world-space and group queries authoritative.
    world.set_process(false) # Avoid unrelated environment simulation during deterministic assertions.
    var terrain: InfiniteTerrain = world.get_node("Terrain") as InfiniteTerrain # Resolve the production terrain used by villagers.
    terrain.set_process(false) # Keep generation state stable during the focused test.
    var entities: Node3D = Node3D.new() # Reproduce the player's ordinary container hierarchy.
    entities.name = "DynamicEntities" # Match the production scene path convention.
    game.add_child(entities) # Enter the player container into the live tree.
    var player: FirstPersonPlayer = load("res://actors/player/first_person_player.tscn").instantiate() as FirstPersonPlayer # Use the real player health, group and velocity contracts.
    player.name = "Player" # Preserve the canonical actor identity.
    entities.add_child(player) # Let the player's ready callback register its group membership.
    player.set_physics_process(false) # Keep manual positions deterministic while testing companion services.

    var sampler: VillagerPopulationSampler = VillagerPopulationSampler.new(terrain) # Reuse production deterministic NPC definitions.
    var town: Dictionary = sampler._settlements.find_nearby(Vector2.ZERO, "town") # Resolve the same stable nearby settlement used by existing loot tests.
    var definition: Dictionary = {}
    for candidate: Dictionary in sampler.town(town):
        if String(candidate.role) == "resident" and int(candidate.model) != SettlementWizardPopulation.MODEL_INDEX and String(candidate.get("home", {}).get("business", "")).is_empty():
            definition = candidate
            break
    assert(not definition.is_empty()) # Start from a fully valid routed villager definition.
    var companion: Villager = _spawn_villager(world, terrain, definition) # Instantiate the recruitment candidate through normal composition.
    companion.set_affection(90)
    companion.get_social_record()[NpcAdventureCompanion.ROYAL_ASSIGNMENT_KEY] = true
    assert(not companion.can_adventure_with_player(player), "Royal assignment must not lower the threshold for ordinary residents")
    companion.get_social_record().erase(NpcAdventureCompanion.ROYAL_ASSIGNMENT_KEY)
    var shadow_definition: Dictionary = definition.duplicate(true)
    shadow_definition.model = 12
    shadow_definition.role = "city_shadow"
    shadow_definition.seed = 998877
    var shadow: Villager = _spawn_villager(world, terrain, shadow_definition)
    shadow.set_affection(90)
    assert(not shadow.can_adventure_with_player(player), "Unassigned shadows keep normal recruitment rules")
    shadow.get_social_record()[NpcAdventureCompanion.ROYAL_ASSIGNMENT_KEY] = true
    shadow.set_affection(90)
    assert(not shadow.can_adventure_with_player(player), "Assignment must not bypass the normal affection gate")
    shadow.set_affection(NpcAdventureCompanion.AFFECTION_THRESHOLD)
    assert(not shadow.can_adventure_with_player(player))
    shadow.set_affection(NpcAdventureCompanion.AFFECTION_THRESHOLD + 1.0)
    assert(shadow.can_adventure_with_player(player))
    shadow.set_affection(90)
    shadow.free()
    shadow = _spawn_villager(world, terrain, shadow_definition)
    assert(shadow.get_affection() == NpcAdventureCompanion.AFFECTION_THRESHOLD + 1.0)
    assert(shadow.get_social_record()[NpcAdventureCompanion.ROYAL_RECRUITMENT_UPDATED])
    shadow.set_affection(100)
    shadow.free()
    shadow = _spawn_villager(world, terrain, shadow_definition)
    assert(shadow.get_affection() == 100 and not shadow.can_adventure_with_player(player), "Migration must not undo later affection loss")
    shadow.get_social_record().erase(NpcAdventureCompanion.ROYAL_RECRUITMENT_UPDATED)
    shadow.set_affection(190)
    NpcAdventureCompanion.update_royal_recruitment(shadow, shadow.get_social_record())
    assert(shadow.get_affection() == 190, "Assignment must not lower stronger affection")
    shadow.free()
    companion.set_affection(NpcAdventureCompanion.AFFECTION_THRESHOLD) # Place affection exactly on the requested boundary.
    assert(not companion.can_adventure_with_player(player), "Affection exactly at the threshold must not unlock recruitment") # Enforce the strict greater-than requirement.
    companion.set_affection(NpcAdventureCompanion.AFFECTION_THRESHOLD + 1.0) # Move just above the recruitment gate.
    assert(companion.can_adventure_with_player(player), "Affection above the threshold must unlock recruitment") # Verify the public dialogue eligibility contract.
    assert(companion.start_adventuring_with_player(player), "An eligible NPC must be able to join the player party") # Persist and activate membership through the actor API.
    assert(companion.is_adventuring_with_player(), "Joining must activate persistent companion state") # Confirm the actor reports its active membership.
    assert(companion.is_in_group(NpcAdventureCompanion.PARTY_GROUP), "A recruited NPC must join the runtime player party group") # Confirm shared party discovery.
    assert(companion.get_social_record().get(NpcAdventureCompanion.RECORD_KEY, false), "Party membership must live in the save-backed NPC record") # Confirm save persistence ownership.
    assert(companion.combat._protected_actor == player, "A recruited NPC must protect the player through existing combat targeting") # Confirm the combat composition receives its defended ally.

    companion.global_position = Vector3.ZERO # Put the companion at a deterministic test origin.
    companion.world_position = terrain.local_to_world_position(companion.global_position) # Keep authoritative world coordinates aligned with the test transform.
    player.global_position = Vector3(0.0, 0.0, 4.0) # Place the protected player behind the threat from the companion's perspective.
    var enemy_definition: Dictionary = definition.duplicate(true) # Reuse valid routing while creating a separate persistent actor identity.
    enemy_definition["seed"] = int(definition.seed) + 100003 # Ensure the enemy owns an independent social and inventory record.
    var enemy: Villager = _spawn_villager(world, terrain, enemy_definition) # Instantiate a live NPC threat through normal composition.
    enemy.global_position = Vector3(0.0, 0.0, 2.5) # Keep the threat inside perception range and direct line of sight.
    enemy.world_position = terrain.local_to_world_position(enemy.global_position) # Align the enemy's authoritative world coordinates.
    enemy.combat.target = player # Model an enemy that has committed to attacking the protected player.
    NearbyActorIndex.invalidate() # Rebuild the shared spatial snapshot after deterministic test repositioning.
    companion.combat.select_target() # Ask the existing combat component to choose among nearby eligible threats.
    assert(companion.combat.target == enemy, "A companion must target an NPC that is threatening the player") # Verify protection takes priority without mutating relationship scores.

    var corpse_definition: Dictionary = definition.duplicate(true) # Create a third independent actor for corpse-looting behaviour.
    corpse_definition["seed"] = int(definition.seed) + 200003 # Keep corpse persistence separate from companion and enemy records.
    var corpse: Villager = _spawn_villager(world, terrain, corpse_definition) # Instantiate a normal living NPC before creating its corpse.
    corpse.global_position = Vector3(1.0, 0.0, 0.0) # Place the corpse inside automatic looting radius.
    corpse.world_position = terrain.local_to_world_position(corpse.global_position) # Align persistent location before death.
    var relic_id: StringName = &"companion_test_relic" # Use a unique item so transfer assertions cannot collide with generated loot.
    assert(corpse.get_inventory().try_add_item(relic_id, "Companion Test Relic", 0.1, 1), "The corpse test item must be inserted before death") # Seed one unmistakable transferable stack.
    var lethal_hit: EquipmentHit = EquipmentHit.new() # Use the production damage path to unlock corpse inventory.
    lethal_hit.damage = 10000.0 # Guarantee death independently from generated NPC health state.
    corpse.receive_equipment_hit(lethal_hit) # Convert the actor into a searchable corpse using normal health callbacks.
    assert(corpse.get_loot_inventory() != null, "The killed NPC must expose its corpse inventory") # Confirm the source is eligible for automatic looting.
    NearbyActorIndex.invalidate() # Include the newly dead nearby actor in the next shared spatial query.
    companion.combat.cancel() # Leave combat inactive so the companion may perform peaceful corpse looting.
    companion.combat.target = null # Remove the manually selected threat from the focused looting phase.
    companion.adventure.tick(NpcAdventureCompanion.LOOT_SCAN_INTERVAL) # Advance exactly one bounded corpse-looting interval.
    assert(_quantity(companion.get_inventory(), relic_id) == 1, "A companion must collect items from nearby corpses into its own inventory") # Verify destination ownership.
    assert(_quantity(corpse.get_loot_inventory(), relic_id) == 0, "Automatic looting must remove transferred items from the corpse") # Verify transfer remains atomic rather than duplicating loot.

    var persistent_record: Dictionary = companion.get_social_record() # Retain the save-backed record across actor streaming reconstruction.
    companion.free() # Simulate the current villager instance leaving the streamed world.
    var restored: Villager = _spawn_villager(world, terrain, definition) # Recreate the same deterministic NPC identity from LootSession.
    assert(restored.get_social_record() == persistent_record, "Streaming reconstruction must reuse the same persistent NPC record") # Confirm the membership source survived instance replacement.
    assert(restored.is_adventuring_with_player(), "A living recruited NPC must restore party membership after streaming") # Verify persistent recruitment restoration.
    assert(restored.is_in_group(NpcAdventureCompanion.PARTY_GROUP), "Restored companions must rejoin the runtime party group") # Verify runtime discovery repair.
    assert(restored.combat._protected_actor == player, "Restored companions must resume protecting the player") # Verify protection is reconnected after reconstruction.
    restored.stop_adventuring_with_player() # Exercise the public dismissal path used by dialogue.
    assert(not restored.is_adventuring_with_player(), "Dismissal must clear persistent companion state") # Confirm membership removal.
    assert(not restored.is_in_group(NpcAdventureCompanion.PARTY_GROUP), "Dismissal must remove runtime party membership") # Confirm group cleanup.
    assert(not bool(persistent_record.get(NpcAdventureCompanion.RECORD_KEY, false)), "Dismissal must update the save-backed record") # Confirm save state cleanup.

    restored.free() # Remove the living instance before simulating a stale dead save record.
    persistent_record[NpcAdventureCompanion.RECORD_KEY] = true # Simulate legacy or interrupted persistence claiming the dead NPC is still recruited.
    (persistent_record.health as HealthState).apply_damage(10000.0) # Mark the persistent actor dead before reconstruction.
    var dead_restored: Villager = _spawn_villager(world, terrain, definition) # Recreate the same NPC directly from dead persistent state.
    assert(not dead_restored.is_adventuring_with_player(), "A dead NPC must never restore into the player party") # Verify load-time stale-state repair.
    assert(not bool(persistent_record.get(NpcAdventureCompanion.RECORD_KEY, false)), "Loading a dead saved companion must clear stale membership persistence") # Confirm the repaired record will save cleanly.

    game.free() # Release all test actors and production scene resources.
    LootSession.records.clear() # Leave static persistence clean for later headless scripts.
    print("PASS: strict affection recruitment, persistent party membership, player protection, nearby corpse looting, streaming restoration, dismissal, and dead-save cleanup.") # Report focused companion coverage.
    quit() # End the standalone headless test successfully.

func _spawn_villager(parent: Node3D, terrain: InfiniteTerrain, definition: Dictionary) -> Villager: # Instantiate a production villager while keeping autonomous movement deterministic.
    var npc: Villager = Villager.new() # Use the real actor script and composed gameplay components.
    npc.configure(terrain, definition) # Bind persistent identity, route and affection before entering the scene tree.
    parent.add_child(npc) # Trigger normal ready-time combat, equipment and companion composition.
    npc.set_physics_process(false) # Prevent patrol movement from changing manually controlled test positions.
    npc.set_process(false) # Avoid animation work that is irrelevant to behavioural assertions.
    return npc # Supply the fully composed actor to the current assertion phase.

func _quantity(storage: LootStorage, item_id: StringName) -> int: # Read one item quantity without exposing LootStorage internals to test assertions.
    if storage == null: # Treat unavailable storage as empty for clear failure output.
        return 0 # Keep callers simple and deterministic.
    for index: int in range(storage.get_stack_count()): # Search the public stack interface only.
        var stack: InventoryStack = storage.get_stack_at(index) # Resolve each live inventory stack.
        if stack != null and stack.get_item_id() == item_id: # Match the requested item identity.
            return stack.get_quantity() # Return the canonical stack quantity.
    return 0 # Report absence when no matching stack remains.

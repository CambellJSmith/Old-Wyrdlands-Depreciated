extends SceneTree # Verify magic in the actual game, native interfaces and persistent NPC lifecycle.
const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve full gameplay composition before typed integration checks.
var _folder: String = "user://magic-game-test-" + str(Time.get_ticks_usec()) # Isolate complete save and load checks from player saves.

func _initialize() -> void: # Start integrated checks after the scene tree is available.
    run.call_deferred() # Permit actual game loading and physics synchronization.

func spawn() -> Node3D: # Load the actual game with an isolated persistent save folder.
    var game: Node3D = GAME.instantiate() # Instantiate the complete authored player and UI composition.
    (game.get_node("SaveSystem") as SaveSystem).folder = _folder # Keep actual save worker transactions in an isolated fixture folder.
    root.add_child(game) # Execute the production startup and restoration lifecycle.
    while not (game.get_node("SaveSystem") as SaveSystem).ready_to_save: await physics_frame # Wait for collision-backed player placement and save readiness.
    return game # Supply the actual ready gameplay scene.

func count(inventory: PlayerInventory, id: StringName) -> int: # Inspect actual owned physical item quantities.
    for index: int in range(inventory.get_stack_count()): # Visit authoritative inventory stacks.
        var stack: InventoryStack = inventory.get_stack_at(index) # Read one actual owned stack.
        if stack.get_item_id() == id: return stack.get_quantity() # Return only the supported actual physical quantity.
    return 0 # Report no stock without allocating an item placeholder.

func choose(tree: Tree, id: StringName) -> void: # Select a real native table row by canonical metadata.
    var row: TreeItem = tree.get_root().get_first_child() # Begin at the actual first displayed row.
    while row != null: # Search the bounded native authored catalogue or inventory view.
        if StringName(str(row.get_metadata(0))) == id: # Match actual row identity rather than its display position.
            row.select(0) # Exercise native selection state.
            tree.item_selected.emit() # Apply the real scene-authored selection callback.
            return # Keep exactly one selected row for subsequent native button activation.
        row = row.get_next() # Continue through real displayed entries.
    assert(false, "Native Spell Or Inventory Row Missing") # Reject missing actual row composition before an action can run.

func npc(space: Node3D) -> Villager: # Compose a real wizard whose identity survives full game save restoration.
    var wizard: Villager = Villager.new() # Instantiate the real rig, combat, health and magic composition.
    var route: Array[Vector2] = [Vector2.ZERO, Vector2(0, 3)] # Supply a short controlled interior-space patrol route.
    wizard.configure_space(space, {"model": 7, "role": "magic_test", "seed": 971003, "route": route}) # Reuse the actual persistent actor key and species.
    space.add_child(wizard) # Execute production health and shared magic composition.
    wizard.set_physics_process(false) # Keep unrelated patrol and physics work outside persistence assertions.
    wizard.set_process(false) # Keep rig animation outside the controlled lifecycle checks.
    return wizard # Supply the actually composed saved NPC.

func run() -> void: # Verify learnable loot, player controls, native learning and full actor persistence.
    var reached: Dictionary[StringName, bool] = {} # Track real functional tome reward reachability.
    for seed_value: int in range(2000): # Exercise bounded deterministic magical reward generation.
        var loot: LootStorage = LootStorage.new() # Start with a genuinely fresh container reward model.
        MagicLoot.populate(loot, seed_value, false) # Use the production isolated spell book random sequence.
        assert(loot.get_stack_count() <= 1) # Keep added magical reward work bounded per fresh container.
        for stack: InventoryStack in loot.stacks: # Inspect actual generated physical book stock.
            var id: StringName = SpellCatalogue.spell_from_tome(stack.get_item_id()) # Resolve functional abilities through canonical book identities.
            assert(not id.is_empty() and stack.get_category() == InventoryCategory.Type.BOOKS) # Require real learnable books in the correct category.
            reached[id] = true # Count actual reward reachability without combinatorial claims.
    assert(reached.size() == SpellCatalogue.get_ids().size()) # Require every authored ability to be obtainable from actual seeded rewards.
    var game: Node3D = await spawn() # Start an actual new game with collision-backed placement.
    var player: FirstPersonPlayer = game.get_node("DynamicEntities/Player") # Resolve actual player input and health composition.
    var caster: MagicCaster = player.get_node("MagicCaster") # Resolve the actual composed player magic service.
    var vitals: PlayerVitals = player.get_node("PlayerVitals") # Resolve the actual shared resource and HUD model.
    var inventory: PlayerInventory = player.get_node("PlayerInventory") # Resolve authoritative physical inventory ownership.
    assert(caster.knows(&"fire_bolt") and caster.knows(&"mend") and caster.get_known().size() == 2) # Require innate player magic to bind correctly before parent-ready caches exist.
    assert(inventory.get_stack_count() == 1 and count(inventory, &"mysterious_locket") == 1) # Preserve the locket-only physical starting inventory.
    assert(not caster.is_physics_processing()) # Keep full-resource inactive player magic out of per-frame simulation.
    var ui: MagicInterface = game.get_node("MagicInterface") # Resolve the authored native spellbook interface.
    assert(caster.select(&"mend") and caster.request_cast(&"mend")) # Start actual unfinished player preparation before opening a menu.
    ui.set_open(true) # Exercise actual modal spellbook ownership.
    assert(ui.is_open() and not player._gameplay_input_enabled and not caster.is_casting()) # Cancel unfinished preparation and give the spellbook exclusive input.
    assert(caster.get_mana() == 100.0 and not caster.request_cast(&"fire_bolt")) # Prevent menu casting without spending mana for interruption.
    var frost_book: StringName = SpellCatalogue.tome_id(&"frost_shard") # Resolve a canonical newly learnable physical tome.
    assert(inventory.try_add_item(frost_book, "Spell Tome: Frost Shard", 0.45, 2, InventoryCategory.Type.BOOKS)) # Grant actual owned fixture books through production inventory rules.
    ui._process(0.2) # Refresh real owned-tome rows at the production bounded interface cadence.
    var tree: Tree = ui.get_node("Shade/Margin/Panel/Content/Spells") # Resolve the scene-authored native spell table.
    choose(tree, &"frost_shard") # Select the actual newly learnable ability row.
    var learn: Button = ui.get_node("Shade/Margin/Panel/Content/Actions/Learn") # Resolve the native learning action.
    assert(not learn.disabled) # Require learning only when an actual owned unlearned book exists.
    learn.pressed.emit() # Exercise production native button signal wiring.
    assert(caster.knows(&"frost_shard") and count(inventory, frost_book) == 1) # Learn permanently while consuming exactly one actual book.
    learn.pressed.emit() # Attempt duplicate activation through the same native action.
    assert(count(inventory, frost_book) == 1) # Preserve spare books when the spell is already learned.
    var assign: Button = ui.get_node("Shade/Margin/Panel/Content/Actions/Assign") # Resolve native assignment action.
    assign.pressed.emit() # Assign the actually selected learned travelling ability.
    assert(caster.get_primary() == &"frost_shard" and (player.get_node("PlayerEquipment") as PlayerEquipment).get_equipped_spell_id() == &"frost_shard") # Retain the native selection in the authoritative caster slot.
    await process_frame # Allow actual native containers to complete layout.
    assert(tree.size.x > 0 and tree.size.y > 0) # Require an actual usable scene-authored spell table layout.
    ui.set_open(false) # Restore gameplay before opening the separate inventory interface.
    var ward_book: StringName = SpellCatalogue.tome_id(&"ward") # Resolve a canonical personal spell learning item.
    assert(inventory.try_add_item(ward_book, "Spell Tome: Ward", 0.45, 1, InventoryCategory.Type.BOOKS)) # Supply a real book for inventory activation coverage.
    var inventory_ui: PlayerInventoryUi = game.get_node("PlayerInventoryUi") # Resolve the actual existing categorized inventory interface.
    inventory_ui._set_inventory_open(true) # Exercise inventory-owned learning rather than bypassing its native rows.
    inventory_ui._category_tabs.current_tab = InventoryCategory.Type.BOOKS # Present the actual physical tome category.
    inventory_ui._refresh_inventory() # Build current native book rows.
    choose(inventory_ui._item_tree, ward_book) # Select the actual owned physical book entry.
    inventory_ui._item_tree.item_activated.emit() # Exercise the existing inventory's production native activation path.
    assert(caster.knows(&"ward") and count(inventory, ward_book) == 0) # Consume the owned book and grant the actual personal spell.
    inventory_ui._set_inventory_open(false) # Restore gameplay before actual casting validation.
    assert(caster.select(&"ward") and caster.request_cast(&"ward")) # Select and prepare the actually learned personal protection spell.
    caster._physics_process(0.36) # Complete actual shared preparation and personal impact delivery.
    caster.set_physics_process(false) # Keep exact persistence checks independent from subsequent simulation time.
    assert(caster.get_mana() == 75.0 and caster.get_effects().get_power(&"ward") == 45.0) # Spend actual player mana and attach actual actor-local protection.
    assert(vitals.apply_damage(20.0) == 0.0 and caster.get_effects().get_power(&"ward") == 25.0) # Protect damage arriving through ordinary player vitals as well as spell hits.
    var space: Node3D = Node3D.new() # Compose a controlled NPC space within the actual saved game.
    space.name = "MagicFixtureSpace" # Keep the actor's controlled lifecycle ownership discoverable.
    space.position = Vector3(12000, 100, 0) # Keep controlled NPC fixtures clear of actual streamed gameplay geometry.
    game.add_child(space) # Retain the fixture under actual game save ownership.
    var wizard: Villager = npc(space) # Compose a real magic-capable NPC with persistent actor identity.
    var npc_magic: MagicCaster = wizard.magic # Resolve the same actual spell component used by the player.
    assert(npc_magic.knows(&"fire_bolt") and npc_magic.knows(&"mend") and npc_magic.get_mana() == 100.0) # Require coherent finite innate NPC casting resources.
    wizard.health.set_health(40.0) # Create meaningful personal recovery need for actual NPC decisions.
    wizard.set_physics_process(true) # Permit real shared casting eligibility during the controlled synchronous decision.
    assert(NpcMagicStrategy.try_cast(npc_magic, player)) # Let the production NPC strategy select actual personal healing under threat.
    npc_magic._physics_process(0.46) # Complete the same actual preparation and impact rules as the player.
    wizard.set_physics_process(false) # Freeze unrelated actor movement and resource timing after delivery.
    npc_magic.set_physics_process(false) # Keep the exact saved NPC magic fixture deterministic.
    assert(wizard.health.get_health() == 75.0 and npc_magic.get_mana() == 82.0) # Require actual NPC healing and finite shared mana spending.
    npc_magic.learn(&"sun_lance") # Acquire an authored NPC ability through the same permanent learned state API.
    npc_magic.get_effects().apply(&"ward", 25.0, 12.0, wizard) # Preserve a real NPC lasting effect through actor streaming and saves.
    npc_magic.set_physics_process(false) # Freeze controlled NPC status timing before snapshots.
    caster.get_effects().apply(&"poison", 4.0, 7.0, wizard) # Preserve actual caster attribution on a player's periodic hostile status.
    caster.get_effects().advance(0.4) # Preserve fractional periodic phase before persistence.
    vitals.set_mana(30.0) # Save a genuinely depleted actual player resource pool.
    caster.set_physics_process(false) # Keep actual player timing stable before capturing a complete save.
    var expected_player: Dictionary = caster.snapshot() # Freeze exact shared player magic state before saving.
    var expected_npc: Dictionary = npc_magic.snapshot() # Freeze exact shared NPC magic state before saving.
    var key: String = wizard.get_social_record().npc_id # Retain the actual actor identity used by streaming and saves.
    var saves: SaveSystem = game.get_node("SaveSystem") # Resolve the actual atomic game persistence service.
    assert(saves.save_slot()) # Save through the production full-game worker and semantic validator.
    var saved: Dictionary = saves.read_slot("current") # Decode and validate actual installed persistent state.
    assert(saved.magic == expected_player and saved.loot[key].magic == expected_npc) # Preserve exact player and NPC mana, selections, knowledge and status phase in the full envelope.
    game.free() # Remove actor and interface instances before restoring the actual installed save.
    game = await spawn() # Execute actual game loading into fresh scene instances.
    player = game.get_node("DynamicEntities/Player") # Resolve the restored player instance.
    caster = player.get_node("MagicCaster") # Resolve restored shared actor magic.
    caster.set_physics_process(false) # Hold the restored actor state while inspecting it.
    inventory = player.get_node("PlayerInventory") # Resolve actual restored physical book stock.
    assert(caster.knows(&"frost_shard") and caster.knows(&"ward") and caster.get_primary() == &"frost_shard" and caster.get_self_spell() == &"ward") # Preserve actual learned and selected player abilities through reload.
    assert(count(inventory, frost_book) == 1 and caster.get_mana() == 30.0) # Preserve consumed book stock and depleted shared player mana.
    assert(caster.get_effects().get_power(&"ward") == 25.0 and caster.get_effects().has_effect(&"poison")) # Restore actual beneficial and hostile player statuses without replaying impacts.
    assert(absf(caster.get_effects().get_remaining(&"poison") - float(expected_player.effects.poison[1])) < 0.1) # Allow only actual post-load simulation time rather than refreshing status duration.
    space = Node3D.new() # Compose a fresh controlled NPC space for streamed replacement validation.
    space.position = Vector3(12000, 100, 0) # Preserve isolated physical fixture placement.
    game.add_child(space) # Let the restored game own its replacement actor lifecycle.
    wizard = npc(space) # Recreate the real actor from its actual saved stable identity.
    npc_magic = wizard.magic # Resolve restored NPC casting and status composition.
    npc_magic.set_physics_process(false) # Hold replacement NPC timing while inspecting actual restored values.
    assert(npc_magic.knows(&"sun_lance") and npc_magic.get_mana() == 82.0 and npc_magic.get_effects().get_power(&"ward") == 25.0) # Preserve acquired NPC abilities, finite mana and lasting effects through streaming replacement.
    assert(wizard.health.get_health() == 75.0) # Keep actual persisted NPC health independent from magic restoration.
    assert((player.get_node("PlayerEquipment") as PlayerEquipment).get_equipped_spell_id() == &"ward") # Restore the saved exclusively equipped personal ability.
    var equipment: PlayerEquipment = player.get_node("PlayerEquipment") # Resolve the existing physical weapon controller.
    assert(inventory.try_add_item(&"iron_sword", "Iron Sword", 3.0, 1, InventoryCategory.Type.WEAPONS_TOOLS)) # Supply real existing weapon stock through shared inventory ownership.
    assert(equipment.equip_item(&"iron_sword") and equipment.get_equipped_spell_id().is_empty()) # Replace the saved spell with physical equipment.
    assert(not caster.request_cast(&"ward") and not caster.request_cast(&"frost_shard")) # Prevent casting either remembered spell while a sword is equipped.
    game.free() # Release actor filters, projectiles, UI and saved instance references together.
    print("PASS all learnable tome rewards, locket-only inventory, native spellbook and inventory learning, spell assignment, menu interruption, actual player mana/protection, real NPC healing, full magic save restoration, streamed NPC state and exclusive weapon and spell equipment") # Report verified integrated player and NPC magic behaviour.
    quit() # Finish the headless integrated regression successfully.

extends SceneTree # Validate new goods through production loot, inventory, save and interface contracts.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve integrated equipment and actor dependencies before isolated item checks.

func _initialize() -> void: # Wait for project autoload initialization.
    run.call_deferred() # Exercise catalogue consumers in a controlled live scene.

func run() -> void: # Check every authored item and important persistent inventory behaviours.
    assert(GAME != null) # Require the integrated game composition to compile.
    var ids: Array[StringName] = FantasyItemCatalogue.get_ids() # Read the public authored collection.
    assert(ids.size() == 512) # Require the complete promised item expansion.
    var storage: LootStorage = LootStorage.new() # Exercise canonical metadata through the real storage model.
    var seen: Dictionary[StringName, bool] = {} # Detect collisions between new authored identities.
    var format: RegEx = RegEx.new() # Validate identifiers independently of readable titles.
    assert(format.compile("^[a-z][a-z0-9_]*$") == OK) # Require save-safe lowercase underscore identifiers.
    for id: StringName in ids: # Inspect every authored definition rather than a small sample.
        assert(not seen.has(id) and format.search(String(id)) != null) # Reject duplicate or malformed item identities.
        seen[id] = true # Reserve this authored identity for later collision checks.
        assert(id not in [&"coins", &"bread", &"linen"] and EquipmentCatalog.get_definition(id) == null) # Preserve existing currency, goods and equippable identities.
        var definition: FantasyItemDefinition = FantasyItemCatalogue.get_definition(id) # Resolve the typed canonical metadata.
        assert(definition.get_id() == id and not definition.get_title().is_empty() and not definition.get_description().is_empty()) # Require complete readable worldbuilding metadata.
        assert(is_finite(definition.get_weight()) and definition.get_weight() > 0.0 and InventoryCategory.is_valid(definition.get_category())) # Preserve sensible weights and supported inventory tabs.
        assert(definition.get_maximum_quantity() > 0 and definition.create_stack(0) == null) # Reject empty stock while keeping bounded initial quantities.
        var item: InventoryStack = definition.create_stack(2) # Exercise the public stack composition API.
        assert(item.get_item_id() == id and item.get_quantity() == 2 and item.get_display_name() == definition.get_title()) # Preserve authored identity and quantities through stack creation.
        assert(storage.try_add_item(id, item.get_display_name(), item.get_unit_weight(), item.get_quantity(), item.get_category())) # Install every new item through the shared storage rules.
        var encounter: InventoryStack = RadiantItemCatalogue.item(id) # Exercise the canonical encounter metadata adapter.
        assert(encounter.get_unit_weight() == item.get_unit_weight() and encounter.get_category() == item.get_category()) # Prevent random loot and future trades from disagreeing on item metadata.
    ids.clear() # Try mutating the returned public identity collection.
    assert(FantasyItemCatalogue.get_ids().size() == 512 and FantasyItemCatalogue.get_definition(&"unknown") == null) # Keep cached metadata encapsulated and unknown IDs unsupported.
    assert(FantasyItemCatalogue.get_definition(&"red_apple").get_category() == InventoryCategory.Type.FOOD) # Keep authored food out of the non-food Ingredients category.
    assert(FantasyItemCatalogue.get_definition(&"sage_leaves").get_category() == InventoryCategory.Type.INGREDIENTS) # Keep ordinary gathered materials in the Ingredients category.
    assert(InventoryCategory.get_tab_category(InventoryCategory.get_tab_index(InventoryCategory.Type.FOOD)) == InventoryCategory.Type.FOOD) # Require Food to have its own stable visible tab mapping.
    assert(InventoryCategory.get_tab_category(InventoryCategory.get_tab_index(InventoryCategory.Type.INGREDIENTS)) == InventoryCategory.Type.INGREDIENTS) # Require Ingredients to have a separate stable visible tab mapping.
    var encoded: Variant = SaveCodec.encode(storage) # Serialize all new items through the actual save codec.
    assert(SaveCodec.valid(encoded)) # Require the expanded collection to produce a valid save payload.
    var restored: LootStorage = SaveCodec.decode(encoded) # Restore typed inventory goods from serialized primitives.
    assert(SaveCodec.encode(restored) == encoded) # Preserve every title, category, weight and quantity across saves.
    var legacy_food_data: Dictionary = {"type":"stack", "value":["red_apple", "Red Apple", 0.18, 1, InventoryCategory.Type.INGREDIENTS]} # Reproduce a food stack saved before the dedicated Food category existed.
    assert(SaveCodec.valid(legacy_food_data)) # Require the historical stack representation to remain accepted by save validation.
    var migrated_food: InventoryStack = SaveCodec.decode(legacy_food_data) # Restore the historical food stack through production migration logic.
    assert(migrated_food.get_category() == InventoryCategory.Type.FOOD) # Move existing saved food into the new Food tab automatically.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Exercise weighted random reachability independently of scene generation.
    rng.seed = 81927 # Keep statistical validation reproducible.
    var draws: Dictionary[StringName, int] = {} # Count observed weighted picks for authored rarity checks.
    for _draw: int in range(50000): # Cover the entire reward pool with a deterministic large sample.
        var id: StringName = FantasyItemCatalogue.random_definition(rng).get_id() # Use the production constant-time weighted selection.
        draws[id] = int(draws.get(id, 0)) + 1 # Count actual selected goods rather than inferred pool entries.
    assert(draws.size() == 512 and draws[&"red_apple"] > draws[&"meteorite_chip"] * 4) # Keep every item discoverable while common food remains more frequent than rare curios.
    LootSession.records.clear() # Isolate initial loot checks from preceding gameplay records.
    for seed_value: int in range(100): # Exercise both NPC belongings and container stock variation.
        for person: bool in [false, true]: # Validate both persistent record types.
            var record: Dictionary = LootSession.get_record("items:%d:%s" % [seed_value, person], seed_value, person) # Create actual seeded gameplay loot records.
            var count: int = 0 # Count the new ordinary item types in this record.
            for item: InventoryStack in record.inventory.stacks: # Inspect real initial stock through its saved storage model.
                var definition: FantasyItemDefinition = FantasyItemCatalogue.get_definition(item.get_item_id()) # Distinguish new goods from legacy currency, food and equipment.
                if definition != null: # Inspect authored ordinary reward quantities.
                    count += 1 # Count distinct new item stacks.
                    assert(item.get_quantity() <= definition.get_maximum_quantity()) # Bound initial bundles for food, ingredients and objects.
            assert(count >= (2 if person else 4) and count <= (4 if person else 7)) # Keep initial rewards varied without unbounded clutter.
            var copy: LootStorage = LootStorage.new() # Compare independent fresh generation for the same seed.
            MundaneLoot.populate(copy, seed_value, person) # Reconstruct the added goods through their isolated seed stream.
            for item: InventoryStack in copy.stacks: # Compare every independently rolled ordinary stack.
                var original: InventoryStack = RadiantOfferService.find_item(record.inventory, item.get_item_id()) # Resolve the real persistent counterpart.
                assert(original != null and original.get_quantity() == item.get_quantity()) # Preserve initial loot determinism without altering legacy reward rolls.
    var old: Dictionary = LootSession.get_record("existing", 4) # Retain one previously created gameplay record.
    old.inventory.remove_item(&"coins", 1) # Simulate a persisted withdrawal.
    var snapshot: Variant = SaveCodec.encode(old.inventory) # Snapshot the changed stock before another lookup.
    assert(LootSession.get_record("existing", 999).inventory == old.inventory and SaveCodec.encode(old.inventory) == snapshot) # Keep existing records unchanged rather than rerolling or refilling new goods.
    assert(_check_interfaces()) # Verify actual native inventory and loot controls display item descriptions.
    LootSession.records.clear() # Leave no test rewards in the current session.
    print("PASS all fantasy item metadata, food/ingredient tab separation, save migration, weighted reachability, canonical encounter goods, complete save round trip, bounded deterministic loot, existing-record retention and native description tooltips") # Report verified integration across inventory category separation and ordinary item systems.
    quit() # Finish the bounded content regression.

func _check_interfaces() -> bool: # Validate descriptions and transfers in composed native game controls.
    var game: Node3D = Node3D.new() # Own controlled player and interface dependencies without terrain streaming.
    root.add_child(game) # Activate ordinary scene ownership for native UI checks.
    var entities: Node3D = Node3D.new() # Match the production player container path.
    entities.name = "DynamicEntities" # Resolve the existing UI dependency path.
    game.add_child(entities) # Install the player container before interface composition.
    var player: FirstPersonPlayer = load("res://actors/player/first_person_player.tscn").instantiate() # Use the real player-owned inventory and vitals composition.
    player.name = "Player" # Match the existing inventory interface dependency path.
    entities.add_child(player) # Activate player inventory initialization.
    player.set_physics_process(false) # Keep movement outside the item presentation checks.
    var inventory: PlayerInventory = player.get_node("PlayerInventory") # Resolve the actual capacity-enforcing player storage.
    var apple: FantasyItemDefinition = FantasyItemCatalogue.get_definition(&"red_apple") # Select a concrete food item for presentation and transfer.
    var chest: LootChest = LootChest.new() # Compose the existing searchable reward container.
    chest.loot_key = "item-ui" # Give the test container an isolated persistent identity.
    chest.seed_value = 27 # Initialize actual base and ordinary loot stock.
    game.add_child(chest) # Activate the chest's saved inventory interface.
    var source: LootStorage = chest.get_loot_inventory() # Resolve its actual storage rather than fabricated UI rows.
    assert(source.try_add_item(apple.get_id(), apple.get_title(), apple.get_weight(), 2, apple.get_category())) # Ensure the tested descriptive item is present.
    assert(LootStorage.transfer(source, inventory, apple.get_id(), 1)) # Verify ordinary items enter the real player inventory.
    var ui: PlayerInventoryUi = load("res://application/ui/player_inventory_ui.tscn").instantiate() # Use the authored native inventory scene.
    game.add_child(ui) # Resolve player and inventory dependencies through ordinary composition.
    ui._category_tabs.current_tab = InventoryCategory.get_tab_index(InventoryCategory.Type.FOOD) # Select the dedicated Food tab through the shared category-to-tab mapping.
    ui._refresh_inventory() # Render the actual inventory row for the selected item.
    assert(ui._item_tree.get_root().get_first_child().get_tooltip_text(0).begins_with(apple.get_description() + "\n\nHealth +")) # Show flavour and the timed effect in the native inventory tooltip.
    var loot_ui: LootUI = LootUI.new() # Use the existing two-sided native loot interface.
    game.add_child(loot_ui) # Resolve its real player inventory dependencies.
    loot_ui.set_process(false) # Keep interaction-ray scanning outside presentation checks.
    loot_ui.open_loot(chest) # Render the actual persistent container stock.
    var shown: bool = false # Track the descriptive food row in the loot list.
    for index: int in range(loot_ui._lists[0].item_count): # Inspect real displayed container rows.
        if loot_ui._lists[0].get_item_metadata(index) == apple.get_id(): # Resolve the tested food row by stable identity.
            shown = loot_ui._lists[0].get_item_tooltip(index) == apple.get_description() # Verify the same canonical description appears while looting.
    assert(shown) # Require loot and inventory descriptions to agree.
    loot_ui.close_loot() # Restore ordinary player input ownership.
    var vitals: PlayerVitals = player.get_node("PlayerVitals") # Resolve the live carrying-limit source.
    vitals.set_maximum_stamina(0.01) # Reproduce a player unable to carry another item.
    var revision: int = source.get_revision() # Snapshot container state before a rejected transfer.
    assert(not LootStorage.transfer(source, inventory, apple.get_id(), 1) and source.get_revision() == revision) # Preserve stock when ordinary item weight exceeds capacity.
    game.free() # Release every controlled player, chest and UI node.
    return true # Report complete native presentation and transfer validation.

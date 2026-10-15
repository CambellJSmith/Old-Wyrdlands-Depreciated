extends SceneTree # Verify Food and Ingredients remain distinct game-facing inventory categories.

const GAME: PackedScene = preload("res://application/game/game.tscn")

func _initialize() -> void: # Wait until global classes and authored catalogues are available.
    _run.call_deferred() # Start the focused inventory-category validation after scene initialization.

func _run() -> void: # Validate category stability, visible tab ordering, and canonical catalogue separation.
    assert(InventoryCategory.Type.WEAPONS_TOOLS == 0) # Preserve the original Weapons/Tools persisted category identifier.
    assert(InventoryCategory.Type.ARMOUR == 1) # Preserve the original Armour persisted category identifier.
    assert(InventoryCategory.Type.POTIONS == 2) # Preserve the original Potions persisted category identifier.
    assert(InventoryCategory.Type.BOOKS == 3) # Preserve the original Books persisted category identifier.
    assert(InventoryCategory.Type.INGREDIENTS == 4) # Preserve the original Ingredients persisted category identifier.
    assert(InventoryCategory.Type.MISC == 5) # Preserve the original Misc persisted category identifier.
    assert(InventoryCategory.Type.FOOD == 6) # Require Food to use only the newly appended persisted category identifier.
    assert(InventoryCategory.get_tab_count() == 7) # Require one visible tab per supported category.
    assert(InventoryCategory.get_tab_category(4) == InventoryCategory.Type.FOOD) # Present Food immediately before Ingredients in the menu.
    assert(InventoryCategory.get_tab_category(5) == InventoryCategory.Type.INGREDIENTS) # Keep Ingredients as its own neighboring menu tab.
    assert(FantasyFoodCatalogue.CATEGORY == InventoryCategory.Type.FOOD) # Keep all authored food routed to the dedicated Food tab.
    assert(IngredientCatalogue.CATEGORY == InventoryCategory.Type.INGREDIENTS) # Keep every non-food ingredient routed to Ingredients.
    var legacy_food_data: Dictionary = {"type":"stack", "value":["red_apple", "Red Apple", 0.18, 1, InventoryCategory.Type.INGREDIENTS]} # Reproduce food saved before the category split.
    var migrated_food: InventoryStack = SaveCodec.decode(legacy_food_data) # Restore the old stack through production migration logic.
    assert(migrated_food.get_category() == InventoryCategory.Type.FOOD) # Move old saved food into Food automatically.
    _verify_reviewed_lists() # Check every reviewed consumable and its saved inventory category.
    print("PASS reviewed Food and Ingredients lists, canonical loot categories, legacy save migration and stable category identifiers") # Report the focused category contract.
    quit() # End the focused validation.

func _verify_reviewed_lists() -> void: # Verify the complete consumable partition and explicit content decisions.
    var food_rows: Array[Array] = FantasyFoodCatalogue.get_rows() # Read the reviewed ready-to-eat food list.
    var ingredient_rows: Array[Array] = IngredientCatalogue.get_rows() # Read the reviewed cooking, crafting and alchemy ingredient list.
    assert(food_rows.size() == 73 and ingredient_rows.size() == 311) # Require the audited lists to preserve every authored consumable.
    var seen: Dictionary[StringName, bool] = {} # Reject duplicate membership across both logical lists.
    for category: int in [InventoryCategory.Type.FOOD, InventoryCategory.Type.INGREDIENTS]: # Check each logical list against authoritative gameplay metadata.
        var rows: Array[Array] = food_rows if category == InventoryCategory.Type.FOOD else ingredient_rows # Resolve the matching reviewed list.
        for row: Array in rows: # Verify every consumable rather than just representative names.
            var id: StringName = StringName(row[0]) # Retain the stable inventory identity.
            assert(not seen.has(id)) # Keep Food and Ingredients mutually exclusive.
            seen[id] = true # Record the reviewed membership.
            var definition: FantasyItemDefinition = FantasyItemCatalogue.get_definition(id) # Resolve ordinary loot and reward metadata.
            assert(definition != null and definition.get_category() == category) # Require loot registration to match reviewed list membership.
            assert(definition.create_stack().get_category() == category) # Require newly created inventory stacks to use the same tab.
            assert(not IngredientStatBoosts.get_effect(id).is_empty()) # Preserve the item's existing timed boost.
            var legacy: Dictionary = {"type": "stack", "value": [String(id), row[1], row[2], 2, InventoryCategory.Type.INGREDIENTS if category == InventoryCategory.Type.FOOD else InventoryCategory.Type.FOOD]} # Reproduce a saved consumable assigned to the opposite tab.
            var restored: InventoryStack = SaveCodec.decode(legacy) # Run production save migration.
            assert(restored.get_item_id() == id and restored.get_quantity() == 2 and restored.get_category() == category) # Preserve stock while correcting its saved category.
    assert(seen.size() == 384) # Preserve the complete authored food and ingredient union.
    for id: StringName in [&"blueberries", &"hazelnuts", &"starlight_berries", &"cloudberries", &"blackcurrants", &"pomegranate", &"prickly_pear", &"comet_fig", &"mistmelon"]: # Require whole fruit and shelled snack nuts to appear as food.
        assert(FantasyItemCatalogue.get_definition(id).get_category() == InventoryCategory.Type.FOOD) # Keep reviewed ready-to-eat produce out of Ingredients.
    for id: StringName in [&"salted_butter", &"turnip", &"carrot", &"cabbage", &"onion", &"garlic_bulb", &"sea_salt", &"peppercorns"]: # Require cooking supplies to appear as ingredients.
        assert(FantasyItemCatalogue.get_definition(id).get_category() == InventoryCategory.Type.INGREDIENTS) # Keep raw recipe components and seasonings out of Food.
    for id: StringName in [&"rosehip_tea", &"roasted_chestnuts", &"pumpkin_seeds", &"country_bread", &"mooncap_risotto"]: # Keep prepared drinks, cooked snacks and meals in Food.
        assert(FantasyItemCatalogue.get_definition(id).get_category() == InventoryCategory.Type.FOOD) # Preserve prepared consumable classification.
    for id: StringName in [&"silverleaf_tea", &"sunflower_seeds", &"elderberries", &"mooncap_mushroom", &"rock_salt", &"dragon_scale_dust"]: # Keep dry brewing leaves, raw components and alchemy materials in Ingredients.
        assert(FantasyItemCatalogue.get_definition(id).get_category() == InventoryCategory.Type.INGREDIENTS) # Distinguish raw materials from prepared food with related names.
    var bread: InventoryStack = SaveCodec.decode({"type": "stack", "value": ["bread", "Bread", 0.25, 3, InventoryCategory.Type.INGREDIENTS]}) # Reproduce legacy bread outside the ordinary authored catalogue.
    assert(bread.get_category() == InventoryCategory.Type.FOOD and bread.get_quantity() == 3) # Move saved legacy bread to Food without losing stock.
    assert(RadiantItemCatalogue.item(&"bread").get_category() == InventoryCategory.Type.FOOD) # Keep encounter bread rewards consistent with migrated inventory.
    var external: InventoryStack = SaveCodec.decode({"type": "stack", "value": ["external_item", "External Item", 0.1, 1, InventoryCategory.Type.MISC]}) # Reproduce an unknown external stack.
    assert(external.get_category() == InventoryCategory.Type.MISC) # Preserve categories outside the reviewed authored identities.

extends SceneTree # Verify Food and Ingredients remain distinct game-facing inventory categories.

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
    print("PASS Food and Ingredients are separate inventory tabs with stable save identifiers") # Report the focused category contract.
    quit() # End the focused validation.

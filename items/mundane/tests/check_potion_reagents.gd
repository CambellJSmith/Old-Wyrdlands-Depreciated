extends SceneTree # Verifies that potion reagents enter inventory loot and timed effects with unique identities.

func _initialize() -> void: # Waits until global classes are available.
    _run.call_deferred() # Starts validation after scene tree initialization.

func _run() -> void: # Checks the complete expanded reagent catalogue.
    var families: Array[Array] = [PotionHerbCatalogue.ROWS, PotionFlowerCatalogue.ROWS, PotionRootCatalogue.ROWS, PotionFungusCatalogue.ROWS, PotionMineralCatalogue.ROWS, PotionCreatureCatalogue.ROWS] # Lists all focused potion reagent families.
    var seen: Dictionary[StringName, bool] = {} # Tracks stable identities across all new families.
    var total: int = 0 # Counts all authored potion materials.
    for rows: Array in families: # Visits each authored family.
        assert(rows.size() == 40) # Requires the complete intended family size.
        for row: Array in rows: # Inspects every registered potion reagent.
            var item_id: StringName = StringName(row[0]) # Reads its permanent inventory identity.
            assert(not seen.has(item_id)) # Prevents one reagent from replacing another.
            seen[item_id] = true # Records the unique identity.
            var definition: FantasyItemDefinition = FantasyItemCatalogue.get_definition(item_id) # Resolves its ordinary loot metadata.
            assert(definition != null) # Requires registration in the item catalogue.
            assert(definition.get_category() == InventoryCategory.Type.INGREDIENTS) # Keeps every reagent in the Ingredients tab.
            var effect: Dictionary = IngredientStatBoosts.get_effect(item_id) # Resolves its timed maximum-stat effect.
            assert(not effect.is_empty()) # Requires every reagent to remain usable from inventory.
            assert(float(effect["duration"]) >= 300.0) # Requires a multi-minute effect.
            total += 1 # Counts this registered identity.
    assert(total == 240) # Requires the complete new potion ingredient collection.
    print("PASS 240 unique potion reagents have loot definitions and timed effects") # Reports success for headless runs.
    quit() # Ends the focused validation.

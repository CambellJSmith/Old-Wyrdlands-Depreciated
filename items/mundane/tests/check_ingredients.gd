extends SceneTree # Verify every non-food ingredient enters loot and timed effects through one canonical concept.

const EXPECTED_INGREDIENT_COUNT: int = 312 # Lock the current unified non-food ingredient collection size.
const EXPECTED_EXPANDED_COUNT: int = 240 # Lock the expanded ingredient contribution formerly authored as potion reagents.

func _initialize() -> void: # Wait until global classes are available.
    _run.call_deferred() # Start validation after scene tree initialization.

func _run() -> void: # Check the complete unified ingredient catalogue and its separation from actual food.
    var rows: Array[Array] = IngredientCatalogue.get_rows() # Resolve every non-food ingredient through the canonical catalogue interface.
    var expanded_rows: Array[Array] = IngredientCatalogue.get_expanded_rows() # Resolve the later authored ingredient families through the same concept.
    var seen: Dictionary[StringName, bool] = {} # Track stable identities across the complete ingredient collection.
    var food_ids: Dictionary[StringName, bool] = {} # Track actual food separately so it cannot leak into the unified ingredient collection.
    assert(rows.size() == EXPECTED_INGREDIENT_COUNT) # Require the original ingredients and all expanded ingredient families.
    assert(expanded_rows.size() == EXPECTED_EXPANDED_COUNT) # Require every formerly separate reagent entry to remain represented.
    for food_row: Array in FantasyFoodCatalogue.ROWS: # Visit each actual food definition independently from ingredients.
        food_ids[StringName(food_row[0])] = true # Record its stable identity for separation checks.
    for row: Array in rows: # Inspect every canonical non-food ingredient.
        var item_id: StringName = StringName(row[0]) # Read its permanent inventory identity.
        assert(not seen.has(item_id)) # Prevent one ingredient from replacing another.
        assert(not food_ids.has(item_id)) # Keep actual foods outside the unified non-food ingredient collection.
        seen[item_id] = true # Record this ingredient identity after uniqueness checks.
        var definition: FantasyItemDefinition = FantasyItemCatalogue.get_definition(item_id) # Resolve its ordinary loot metadata through production registration.
        assert(definition != null) # Require every ingredient to remain registered for gameplay.
        assert(definition.get_category() == InventoryCategory.Type.INGREDIENTS) # Keep every non-food ingredient in the Ingredients tab.
        var effect: Dictionary = IngredientStatBoosts.get_effect(item_id) # Resolve its existing timed maximum-stat effect.
        assert(not effect.is_empty()) # Require every ingredient to remain usable from inventory.
        assert(float(effect["duration"]) >= 300.0) # Preserve the established multi-minute effect duration contract.
    print("PASS 312 unique non-food ingredients share one catalogue concept while food remains separately authored") # Report successful unification without calling any subset potion reagents.
    quit() # End the focused validation.

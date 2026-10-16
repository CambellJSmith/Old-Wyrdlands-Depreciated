extends RefCounted # Defines timed maximum-stat bonuses for every authored consumable food or ingredient.
class_name IngredientStatBoosts # Provides consistent effects to player vitals and inventory presentation.

const ORIGINAL_FOOD_COUNT: int = 32 # Preserves the initial food positions used to assign existing boosts.
const ORIGINAL_INGREDIENT_COUNT: int = 32 # Preserves the initial gathered-ingredient positions used to assign existing boosts.
const PREVIOUS_FOOD_COUNT: int = 48 # Preserves the second food batch before adding further entries.
const PREVIOUS_INGREDIENT_COUNT: int = 48 # Preserves the second ingredient batch before adding further entries.
static var _effects: Dictionary[StringName, Dictionary] = {} # Caches immutable effect definitions keyed by stable item identity.

static func get_effect(item_id: StringName) -> Dictionary: # Returns the authored boost for a consumable food or ingredient.
    if _effects.is_empty(): # Builds definitions once for constant-time inventory lookups.
        _prepare() # Populates food and ingredient effects.
    return _effects.get(item_id, {}) # Leaves unknown item identities inert.

static func _prepare() -> void: # Assigns each consumable a duration and one or more resource bonuses.
    var rows: Array[Array] = [] # Builds a stable effect order independently from loot registration details.
    var base_ingredient_rows: Array[Array] = IngredientCatalogue.get_base_rows() # Resolves the historical non-food ingredient cohort through the unified catalogue.
    rows.append_array(FantasyFoodCatalogue.ROWS.slice(0, ORIGINAL_FOOD_COUNT)) # Keeps the original food bonuses at their previous positions.
    rows.append_array(base_ingredient_rows.slice(0, ORIGINAL_INGREDIENT_COUNT)) # Keeps the original ingredient bonuses at their previous positions.
    rows.append_array(FantasyFoodCatalogue.ROWS.slice(ORIGINAL_FOOD_COUNT, PREVIOUS_FOOD_COUNT)) # Retains the previous food cohort's boost positions.
    rows.append_array(base_ingredient_rows.slice(ORIGINAL_INGREDIENT_COUNT, PREVIOUS_INGREDIENT_COUNT)) # Retains the previous ingredient cohort's boost positions.
    rows.append_array(FantasyFoodCatalogue.ROWS.slice(PREVIOUS_FOOD_COUNT)) # Assigns effects to later prepared foods after existing identities.
    rows.append_array(base_ingredient_rows.slice(PREVIOUS_INGREDIENT_COUNT)) # Assigns effects to later base ingredients after existing identities.
    rows.append_array(IngredientCatalogue.get_expanded_rows()) # Appends every expanded ingredient family through the same canonical ingredient concept.
    for index: int in range(rows.size()): # Visits each stable catalogue definition once.
        var item_id: StringName = StringName(rows[index][0]) # Uses the actual inventory identity for refresh and stacking.
        var health: float = 0.0 # Tracks this item's health maximum increase.
        var stamina: float = 0.0 # Tracks this item's stamina maximum increase.
        var mana: float = 0.0 # Tracks this item's mana maximum increase.
        match index % 7: # Distributes single, paired, and triple resource effects across the catalogue.
            0: health = 8.0 + float(index % 4) * 2.0 # Gives this item a health effect.
            1: stamina = 8.0 + float(index % 4) * 2.0 # Gives this item a stamina effect.
            2: mana = 8.0 + float(index % 4) * 2.0 # Gives this item a mana effect.
            3: # Combines health and stamina on one item.
                health = 6.0 + float(index % 3) * 2.0 # Supplies its health bonus.
                stamina = 6.0 + float(index % 3) * 2.0 # Supplies its stamina bonus.
            4: # Combines health and mana on one item.
                health = 6.0 + float(index % 3) * 2.0 # Supplies its health bonus.
                mana = 6.0 + float(index % 3) * 2.0 # Supplies its mana bonus.
            5: # Combines stamina and mana on one item.
                stamina = 6.0 + float(index % 3) * 2.0 # Supplies its stamina bonus.
                mana = 6.0 + float(index % 3) * 2.0 # Supplies its mana bonus.
            6: # Gives this item an effect on every maximum.
                health = 5.0 + float(index % 3) # Supplies its health bonus.
                stamina = 5.0 + float(index % 3) # Supplies its stamina bonus.
                mana = 5.0 + float(index % 3) # Supplies its mana bonus.
        _effects[item_id] = {"health": health, "stamina": stamina, "mana": mana, "duration": float(300 + (index % 5) * 60)} # Keeps each item's magnitude and multi-minute duration stable.
    # Legacy bakery stock, loot and encounter rewards are ordinary edible bread.
    _effects[&"bread"] = _effects[&"country_bread"].duplicate()

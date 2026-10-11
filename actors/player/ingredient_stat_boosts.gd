extends RefCounted # Defines timed maximum-stat bonuses for every authored ingredient.
class_name IngredientStatBoosts # Provides consistent ingredient effects to player vitals and inventory presentation.

const ORIGINAL_FOOD_COUNT: int = 32 # Preserves the initial food positions used to assign existing boosts.
const ORIGINAL_INGREDIENT_COUNT: int = 32 # Preserves the initial gathered-ingredient positions used to assign existing boosts.
const PREVIOUS_FOOD_COUNT: int = 48 # Preserves the second food batch before adding further entries.
const PREVIOUS_INGREDIENT_COUNT: int = 48 # Preserves the second foraged batch before adding further entries.
static var _effects: Dictionary[StringName, Dictionary] = {} # Caches immutable effect definitions keyed by stable item identity.

static func get_effect(item_id: StringName) -> Dictionary: # Returns the authored boost for an ingredient.
    if _effects.is_empty(): # Builds definitions once for constant-time inventory lookups.
        _prepare() # Populates food and raw ingredient effects.
    return _effects.get(item_id, {}) # Leaves unknown and legacy item identities inert.

static func _prepare() -> void: # Assigns each ingredient a duration and one or more resource bonuses.
    var rows: Array[Array] = [] # Builds a stable effect order independently from the expanded loot catalogues.
    rows.append_array(FantasyFoodCatalogue.ROWS.slice(0, ORIGINAL_FOOD_COUNT)) # Keeps the original food bonuses at their previous positions.
    rows.append_array(FantasyIngredientCatalogue.ROWS.slice(0, ORIGINAL_INGREDIENT_COUNT)) # Keeps the original gathered bonuses at their previous positions.
    rows.append_array(FantasyFoodCatalogue.ROWS.slice(ORIGINAL_FOOD_COUNT, PREVIOUS_FOOD_COUNT)) # Retains the previous food cohort's boost positions.
    rows.append_array(FantasyIngredientCatalogue.ROWS.slice(ORIGINAL_INGREDIENT_COUNT, PREVIOUS_INGREDIENT_COUNT)) # Retains the previous forage cohort's boost positions.
    rows.append_array(FantasyFoodCatalogue.ROWS.slice(PREVIOUS_FOOD_COUNT)) # Assigns effects to new prepared foods after existing identities.
    rows.append_array(FantasyIngredientCatalogue.ROWS.slice(PREVIOUS_INGREDIENT_COUNT)) # Assigns effects to new forage after existing identities.
    rows.append_array(PotionHerbCatalogue.ROWS) # Adds herbs and leaves after every established ingredient effect.
    rows.append_array(PotionFlowerCatalogue.ROWS) # Adds flowers and seeds after every established ingredient effect.
    rows.append_array(PotionRootCatalogue.ROWS) # Adds roots and barks after every established ingredient effect.
    rows.append_array(PotionFungusCatalogue.ROWS) # Adds fungi and mosses after every established ingredient effect.
    rows.append_array(PotionMineralCatalogue.ROWS) # Adds minerals and salts after every established ingredient effect.
    rows.append_array(PotionCreatureCatalogue.ROWS) # Adds creature reagents after every established ingredient effect.
    for index: int in range(rows.size()): # Visits each stable catalogue definition once.
        var item_id: StringName = StringName(rows[index][0]) # Uses the actual inventory identity for refresh and stacking.
        var health: float = 0.0 # Tracks this ingredient's health maximum increase.
        var stamina: float = 0.0 # Tracks this ingredient's stamina maximum increase.
        var mana: float = 0.0 # Tracks this ingredient's mana maximum increase.
        match index % 7: # Distributes single, paired, and triple resource effects across the catalogue.
            0: health = 8.0 + float(index % 4) * 2.0 # Gives this ingredient a health effect.
            1: stamina = 8.0 + float(index % 4) * 2.0 # Gives this ingredient a stamina effect.
            2: mana = 8.0 + float(index % 4) * 2.0 # Gives this ingredient a mana effect.
            3: # Combines health and stamina on one ingredient.
                health = 6.0 + float(index % 3) * 2.0 # Supplies its health bonus.
                stamina = 6.0 + float(index % 3) * 2.0 # Supplies its stamina bonus.
            4: # Combines health and mana on one ingredient.
                health = 6.0 + float(index % 3) * 2.0 # Supplies its health bonus.
                mana = 6.0 + float(index % 3) * 2.0 # Supplies its mana bonus.
            5: # Combines stamina and mana on one ingredient.
                stamina = 6.0 + float(index % 3) * 2.0 # Supplies its stamina bonus.
                mana = 6.0 + float(index % 3) * 2.0 # Supplies its mana bonus.
            6: # Gives this ingredient an effect on every maximum.
                health = 5.0 + float(index % 3) # Supplies its health bonus.
                stamina = 5.0 + float(index % 3) # Supplies its stamina bonus.
                mana = 5.0 + float(index % 3) # Supplies its mana bonus.
        _effects[item_id] = {"health": health, "stamina": stamina, "mana": mana, "duration": float(300 + (index % 5) * 60)} # Keeps each item's magnitude and multi-minute duration stable.

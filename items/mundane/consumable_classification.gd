extends RefCounted # Classify consumables by use while preserving historical loot and boost ordering.
class_name ConsumableClassification # Share reviewed item categories across catalogue lists and legacy save migration.

const CATEGORY_OVERRIDES: Dictionary[StringName, int] = { # Record explicit decisions for items whose historical cohort differs from their purpose.
    &"salted_butter": InventoryCategory.Type.INGREDIENTS, # Keep cooking fat with recipe supplies.
    &"turnip": InventoryCategory.Type.INGREDIENTS, # Keep an unprepared root vegetable with recipe components.
    &"carrot": InventoryCategory.Type.INGREDIENTS, # Classify raw garden vegetables consistently with other cooking roots.
    &"cabbage": InventoryCategory.Type.INGREDIENTS, # Keep an unprepared cabbage with recipe vegetables.
    &"onion": InventoryCategory.Type.INGREDIENTS, # Keep an aromatic cooking bulb with other recipe components.
    &"garlic_bulb": InventoryCategory.Type.INGREDIENTS, # Keep a seasoning bulb with herbs and spices.
    &"sea_salt": InventoryCategory.Type.INGREDIENTS, # Keep seasoning crystals with other culinary and mineral salts.
    &"peppercorns": InventoryCategory.Type.INGREDIENTS, # Keep whole spices with other cooking seasonings.
    &"blueberries": InventoryCategory.Type.FOOD, # Keep ordinary ready-to-eat berries with orchard fruit.
    &"hazelnuts": InventoryCategory.Type.FOOD, # Keep shelled snack nuts with ready-to-eat foods.
    &"starlight_berries": InventoryCategory.Type.FOOD, # Treat whole fantasy fruit consistently with ordinary berries.
    &"cloudberries": InventoryCategory.Type.FOOD, # Keep whole moorland fruit with other edible berries.
    &"blackcurrants": InventoryCategory.Type.FOOD, # Keep whole edible fruit with other berries.
    &"pomegranate": InventoryCategory.Type.FOOD, # Keep whole orchard fruit with ready-to-eat produce.
    &"prickly_pear": InventoryCategory.Type.FOOD, # Keep the prepared whole desert fruit with other edible fruit.
    &"comet_fig": InventoryCategory.Type.FOOD, # Keep whole fantasy figs with ordinary fruit and dried figs.
    &"mistmelon": InventoryCategory.Type.FOOD, # Keep whole fantasy melons with ready-to-eat fruit.
    &"bread": InventoryCategory.Type.FOOD, # Keep legacy baked bread rewards in the same tab as authored loaves.
} # Finish the reviewed exceptions without altering stable item identities.

static func resolve_category(item_id: StringName, authored_category: int) -> int: # Resolve reviewed classification with a safe fallback for unchanged and external items.
    return CATEGORY_OVERRIDES.get(item_id, authored_category) # Keep category lookup constant-time after catalogue registration.

static func rows_in_category(rows: Array[Array], authored_category: int, wanted_category: int) -> Array[Array]: # Select actual food or ingredient rows without moving historical source cohorts.
    var result: Array[Array] = [] # Return a caller-owned classification view.
    for row: Array in rows: # Inspect each authored identity once while composing a catalogue list.
        if resolve_category(StringName(row[0]), authored_category) == wanted_category: result.append(row) # Include only items that belong in the requested inventory category.
    return result # Preserve source row positions that determine existing timed boosts and seeded loot.

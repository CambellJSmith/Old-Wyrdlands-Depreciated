extends RefCounted # Defines the stable inventory categories shared by stored item stacks and inventory interfaces.
class_name InventoryCategory # Exposes category identifiers without coupling the inventory UI to concrete item implementations.

enum Type { WEAPONS_TOOLS, ARMOUR, POTIONS, BOOKS, INGREDIENTS, MISC, FOOD } # Appends Food so every previously saved category integer keeps its original meaning.

const DISPLAY_NAMES: PackedStringArray = ["Weapons/Tools", "Armour", "Potions", "Books", "Ingredients", "Misc", "Food"] # Stores one exact user-facing label for every stable category identifier.
const TAB_ORDER: PackedInt32Array = [Type.WEAPONS_TOOLS, Type.ARMOUR, Type.POTIONS, Type.BOOKS, Type.FOOD, Type.INGREDIENTS, Type.MISC] # Presents Food beside Ingredients without changing persisted category identifiers.

static func get_count() -> int: # Reports the number of supported inventory categories.
    return DISPLAY_NAMES.size() # Uses the category-name table as the single source of category count.

static func get_tab_count() -> int: # Reports the number of inventory tabs shown by the interface.
    return TAB_ORDER.size() # Keeps tab presentation independent from persisted category numbering.

static func is_valid(category: int) -> bool: # Reports whether an integer is a supported inventory category.
    return category >= 0 and category < get_count() # Restricts category values to the stable enum-backed display table.

static func get_display_name(category: int) -> String: # Returns the user-facing label for one category.
    if not is_valid(category): # Detects malformed or future category values not understood by this build.
        return DISPLAY_NAMES[Type.MISC] # Falls back to Misc so interfaces always have a safe readable label.
    return DISPLAY_NAMES[category] # Returns the exact label matching the stable category identifier.

static func get_tab_category(tab_index: int) -> int: # Resolves one visible tab position to its stable inventory category identifier.
    if tab_index < 0 or tab_index >= TAB_ORDER.size(): # Rejects invalid or temporarily deselected TabBar positions.
        return Type.WEAPONS_TOOLS # Falls back to the first visible category.
    return int(TAB_ORDER[tab_index]) # Returns the stable category represented by this visible tab.

static func get_tab_index(category: int) -> int: # Resolves one stable category identifier to its visible tab position.
    for tab_index: int in range(TAB_ORDER.size()): # Visits the small fixed tab-order table without allocating a lookup dictionary.
        if int(TAB_ORDER[tab_index]) == category: # Detects the tab that represents the requested stable category.
            return tab_index # Returns its visible TabBar index.
    return 0 # Falls back to Weapons/Tools for malformed or unsupported categories.

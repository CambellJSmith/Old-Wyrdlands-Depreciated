extends RefCounted # Unify every non-food ingredient family behind one canonical catalogue interface.
class_name IngredientCatalogue # Hide authored family boundaries from inventory, loot and effect consumers.

const CATEGORY: int = InventoryCategory.Type.INGREDIENTS # Keep every non-food ingredient in the existing Ingredients inventory category.
const FAMILY_COUNT: int = 7 # Track the base ingredient family plus six expanded authored ingredient families.
const BASE_FAMILY_INDEX: int = 0 # Identify the original ingredient rows whose loot weighting differs from later families.
const BASE_FAMILY_FREQUENCY: int = 3 # Preserve the original ingredient family's relative ordinary-loot frequency.
const EXPANDED_FAMILY_FREQUENCY: int = 1 # Preserve the expanded ingredient families' existing relative ordinary-loot frequency.

static func get_family_count() -> int: # Report how many authored non-food ingredient families compose the unified catalogue.
    return FAMILY_COUNT # Return the stable family count used by catalogue registration.

static func get_family_rows(family_index: int) -> Array[Array]: # Resolve one authored ingredient family's rows without exposing family concepts to consumers.
    match family_index: # Map the stable family index to its authored data shard.
        0: return FantasyIngredientCatalogue.ROWS # Return the original gathered and material ingredient rows.
        1: return IngredientHerbCatalogue.ROWS # Return herb and leaf ingredient rows from the expanded data shard.
        2: return IngredientFlowerCatalogue.ROWS # Return flower and seed ingredient rows from the expanded data shard.
        3: return IngredientRootCatalogue.ROWS # Return root and bark ingredient rows from the expanded data shard.
        4: return IngredientFungusCatalogue.ROWS # Return fungus and moss ingredient rows from the expanded data shard.
        5: return IngredientMineralCatalogue.ROWS # Return mineral and salt ingredient rows from the expanded data shard.
        6: return IngredientCreatureCatalogue.ROWS # Return creature-derived ingredient rows from the expanded data shard.
    var empty_rows: Array[Array] = [] # Provide a strongly typed empty result for invalid family indices.
    return empty_rows # Keep invalid family requests safe without inventing catalogue data.

static func get_family_maximum_quantity(family_index: int) -> int: # Preserve each authored family's existing random-loot bundle limit.
    match family_index: # Resolve the quantity rule from the same stable family ordering as the rows.
        0: return FantasyIngredientCatalogue.MAXIMUM_QUANTITY # Preserve the original ingredient bundle limit.
        1: return IngredientHerbCatalogue.MAXIMUM_QUANTITY # Preserve herb and leaf bundle limits.
        2: return IngredientFlowerCatalogue.MAXIMUM_QUANTITY # Preserve flower and seed bundle limits.
        3: return IngredientRootCatalogue.MAXIMUM_QUANTITY # Preserve root and bark bundle limits.
        4: return IngredientFungusCatalogue.MAXIMUM_QUANTITY # Preserve fungus and moss bundle limits.
        5: return IngredientMineralCatalogue.MAXIMUM_QUANTITY # Preserve mineral and salt bundle limits.
        6: return IngredientCreatureCatalogue.MAXIMUM_QUANTITY # Preserve creature-derived bundle limits.
    return 0 # Reject invalid family indices with an unusable quantity rather than silently changing loot behavior.

static func get_family_frequency(family_index: int) -> int: # Preserve authored ordinary-loot weighting while registering ingredients through one concept.
    if family_index == BASE_FAMILY_INDEX: # Detect the historically more-common base ingredient family.
        return BASE_FAMILY_FREQUENCY # Keep its established relative weighting unchanged.
    if family_index > BASE_FAMILY_INDEX and family_index < FAMILY_COUNT: # Detect one of the expanded ingredient families.
        return EXPANDED_FAMILY_FREQUENCY # Keep expanded ingredients at their established relative weighting.
    return 0 # Reject invalid family indices without adding malformed weighted choices.

static func get_base_rows() -> Array[Array]: # Expose the original ingredient cohort for backwards-compatible effect ordering.
    return FantasyIngredientCatalogue.ROWS # Preserve historical stat-effect positions without exposing later family names.

static func get_expanded_rows() -> Array[Array]: # Combine every later ingredient family in stable authored order.
    var rows: Array[Array] = [] # Build one caller-owned collection so source arrays remain immutable by convention.
    for family_index: int in range(1, FAMILY_COUNT): # Visit every expanded ingredient family after the original cohort.
        rows.append_array(get_family_rows(family_index)) # Append that family's rows without changing their internal ordering.
    return rows # Return the unified expanded ingredient sequence.

static func get_rows() -> Array[Array]: # Return actual cooking, crafting and alchemy ingredients as one reviewed collection.
    var rows: Array[Array] = ConsumableClassification.rows_in_category(FantasyFoodCatalogue.ROWS, FantasyFoodCatalogue.CATEGORY, CATEGORY) # Include cooking components from the historical food cohort.
    for family_index: int in range(FAMILY_COUNT): # Visit every historical ingredient family without changing effect or loot ordering.
        rows.append_array(ConsumableClassification.rows_in_category(get_family_rows(family_index), CATEGORY, CATEGORY)) # Exclude whole fruit and shelled snack nuts from the logical ingredient list.
    return rows # Supply the same Ingredients membership used by canonical inventory definitions.

extends RefCounted # Cache ordinary fantasy item metadata once for inventory, loot and encounter consumers.
class_name FantasyItemCatalogue # Keep descriptive goods independent of the equippable weapon catalogue.

static var _definitions: Dictionary[StringName, FantasyItemDefinition] = {} # Retain one canonical definition per stable item identity.
static var _ids: Array[StringName] = [] # Retain stable catalogue ordering without scanning dictionary values.
static var _loot_pool: Array[StringName] = [] # Cache weighted identifiers for constant-time random selection.

static func _prepare() -> void: # Build metadata and the weighted reward pool only on first use.
    if not _definitions.is_empty(): # Detect an already initialized immutable catalogue.
        return # Avoid recreating definitions during inventory refreshes or cave visits.
    _register(FantasyFoodCatalogue.ROWS, FantasyFoodCatalogue.CATEGORY, FantasyFoodCatalogue.MAXIMUM_QUANTITY, 4) # Make everyday food a frequent find.
    _register(FantasyIngredientCatalogue.ROWS, FantasyIngredientCatalogue.CATEGORY, FantasyIngredientCatalogue.MAXIMUM_QUANTITY, 3) # Supply herbs and raw materials regularly.
    _register(PotionHerbCatalogue.ROWS, PotionHerbCatalogue.CATEGORY, PotionHerbCatalogue.MAXIMUM_QUANTITY, 1) # Adds herbs and leaves to the ordinary reagent loot pool.
    _register(PotionFlowerCatalogue.ROWS, PotionFlowerCatalogue.CATEGORY, PotionFlowerCatalogue.MAXIMUM_QUANTITY, 1) # Adds flowers and seeds to the ordinary reagent loot pool.
    _register(PotionRootCatalogue.ROWS, PotionRootCatalogue.CATEGORY, PotionRootCatalogue.MAXIMUM_QUANTITY, 1) # Adds roots and barks to the ordinary reagent loot pool.
    _register(PotionFungusCatalogue.ROWS, PotionFungusCatalogue.CATEGORY, PotionFungusCatalogue.MAXIMUM_QUANTITY, 1) # Adds fungi and mosses to the ordinary reagent loot pool.
    _register(PotionMineralCatalogue.ROWS, PotionMineralCatalogue.CATEGORY, PotionMineralCatalogue.MAXIMUM_QUANTITY, 1) # Adds minerals and salts to the ordinary reagent loot pool.
    _register(PotionCreatureCatalogue.ROWS, PotionCreatureCatalogue.CATEGORY, PotionCreatureCatalogue.MAXIMUM_QUANTITY, 1) # Adds creature reagents to the ordinary reagent loot pool.
    _register(FantasyHouseholdCatalogue.ROWS, FantasyHouseholdCatalogue.CATEGORY, FantasyHouseholdCatalogue.MAXIMUM_QUANTITY, 3) # Supply ordinary household clutter regularly.
    _register(FantasySupplyCatalogue.ROWS, FantasySupplyCatalogue.CATEGORY, FantasySupplyCatalogue.MAXIMUM_QUANTITY, 2) # Mix in practical travel and workshop supplies.
    _register(FantasyCurioCatalogue.ROWS, FantasyCurioCatalogue.CATEGORY, FantasyCurioCatalogue.MAXIMUM_QUANTITY, 1) # Keep unusual keepsakes less frequent than everyday goods.
    _register(FantasyBookCatalogue.ROWS, FantasyBookCatalogue.CATEGORY, FantasyBookCatalogue.MAXIMUM_QUANTITY, 1) # Mix occasional written objects into the reward pool.

static func _register(rows: Array[Array], category: int, maximum_quantity: int, family_frequency: int) -> void: # Convert one authored family into cached typed definitions and weighted choices.
    for row: Array in rows: # Visit each authored item once during initialization.
        var id: StringName = StringName(row[0]) # Resolve the explicit authored save identifier.
        assert(not _definitions.has(id)) # Reject duplicate identities instead of silently overwriting item metadata.
        _definitions[id] = FantasyItemDefinition.new(id, String(row[1]), float(row[2]), category, String(row[3]), maximum_quantity) # Compose canonical typed metadata from the authored row.
        _ids.append(id) # Preserve stable authoring order for tools and validation.
        for _entry: int in range(int(row[4]) * family_frequency): # Encode relative frequency in a small cached lookup pool.
            _loot_pool.append(id) # Make each random loot pick a single indexed lookup.

static func get_definition(id: StringName) -> FantasyItemDefinition: # Resolve canonical metadata for a known ordinary item.
    _prepare() # Initialize shared metadata lazily before lookup.
    return _definitions.get(id) # Report unknown equipment or legacy IDs without inventing a replacement.

static func get_ids() -> Array[StringName]: # Expose catalogue identities for tools and content validation.
    _prepare() # Initialize the authored collection before exposing its ordering.
    return _ids.duplicate() # Prevent callers from altering cached catalogue or loot order.

static func get_description(id: StringName) -> String: # Resolve optional flavour text for existing inventory interfaces.
    var definition: FantasyItemDefinition = get_definition(id) # Resolve one cached definition without scanning the catalogue.
    return definition.get_description() if definition != null else "" # Leave existing equipment and legacy stacks compatible.

static func random_definition(rng: RandomNumberGenerator) -> FantasyItemDefinition: # Select weighted ordinary goods using the caller's isolated seeded stream.
    _prepare() # Ensure weighted metadata exists before indexed selection.
    return _definitions[_loot_pool[rng.randi_range(0, _loot_pool.size() - 1)]] # Resolve the selected cached item in constant time.

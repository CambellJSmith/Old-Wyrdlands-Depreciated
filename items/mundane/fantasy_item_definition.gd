extends RefCounted # Store descriptive inventory goods without allocating world meshes or active behaviours.
class_name FantasyItemDefinition # Expose canonical item metadata through read-only accessors.

var _id: StringName # Retain the stable stack and save identifier.
var _title: String # Retain the user-facing item title.
var _weight: float # Retain the weight contributed by one carried unit.
var _category: int # Retain the existing inventory classification.
var _description: String # Retain the authored flavour text shown in item tooltips.
var _maximum_quantity: int # Bound quantities produced by an initial loot roll.

func _init(id: StringName, title: String, weight: float, category: int, description: String, maximum_quantity: int) -> void: # Construct one canonical definition during catalogue initialization.
    _id = id # Preserve the authored identifier without regenerating it at runtime.
    _title = title # Preserve the readable title independently of the identifier.
    _weight = weight # Preserve the authored carried mass for transfers and saves.
    _category = category # Preserve stable inventory tab ordering.
    _description = description # Preserve the item's worldbuilding text.
    _maximum_quantity = maximum_quantity # Preserve the family-specific initial stack bound.

func get_id() -> StringName: # Resolve this definition's stable identity.
    return _id # Expose identity without providing a mutation path.

func get_title() -> String: # Resolve the title used by inventory rows.
    return _title # Expose the authored readable item name.

func get_weight() -> float: # Resolve carried mass for one unit.
    return _weight # Expose the canonical transfer weight.

func get_category() -> int: # Resolve the stable inventory classification.
    return _category # Expose the existing tab identifier.

func get_description() -> String: # Resolve worldbuilding text for interface tooltips.
    return _description # Expose descriptive metadata without claiming gameplay effects.

func get_maximum_quantity() -> int: # Resolve the bounded initial loot quantity.
    return _maximum_quantity # Keep random stock generation consistent across consumers.

func create_stack(quantity: int = 1) -> InventoryStack: # Compose the existing inventory model from canonical metadata.
    return InventoryStack.new(_id, _title, _weight, quantity, _category) if quantity > 0 else null # Reject empty requested stacks while preserving ordinary stack rules.

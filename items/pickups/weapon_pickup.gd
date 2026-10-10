extends Area3D # Provide ray-targeted weapon collection without adding a movement blocker.
class_name WeaponPickup # Compose an existing weapon definition with persistent world pickup state.

const INTERACTION_LAYER: int = 1 << 8 # Match the existing nonblocking camp interaction layer.
var _loot_key: String # Retain the unique camp and stump identity across streaming.
var _definition: EquipmentDefinition # Retain the canonical equippable weapon metadata.
var _world_model: PackedScene # Retain the visual model without instantiating held-weapon behaviour.
var _storage: LootStorage # Retain one persistent source stack independent of the scene lifetime.

func configure(loot_key: String, definition: EquipmentDefinition, world_model: PackedScene) -> void: # Bind immutable pickup dependencies before scene activation.
    _loot_key = loot_key # Preserve the authored persistent world identity.
    _definition = definition # Share exact item metadata with equipment and inventory.
    _world_model = world_model # Share the existing weapon appearance with the world pickup.

func _ready() -> void: # Restore saved stock before creating world visuals and interaction collision.
    collision_layer = INTERACTION_LAYER # Expose the pickup to ordinary area-aware interaction rays.
    collision_mask = 0 # Avoid unnecessary overlap checks against world bodies.
    monitoring = false # Keep this static pickup free of overlap monitoring work.
    assert(not _loot_key.is_empty() and _definition != null and _world_model != null) # Require configured canonical weapon dependencies.
    if not LootSession.records.has(_loot_key): # Initialize only a previously unseen world pickup.
        var storage: LootStorage = LootStorage.new() # Create the persistent single-weapon source inventory.
        storage.try_add_item(_definition.item_id, _definition.display_name, _definition.unit_weight, 1, InventoryCategory.Type.WEAPONS_TOOLS) # Install the canonical equippable item without random chest loot.
        LootSession.records[_loot_key] = {"inventory": storage, "health": HealthState.new()} # Reuse the existing saved loot-record contract.
    _storage = LootSession.records[_loot_key].inventory # Restore changed or empty stock from the current saved session.
    if _storage.get_stack_count() == 0: # Detect an axe already collected on an earlier visit.
        _remove_from_world() # Keep the stump while suppressing its removed weapon and interaction area.
        return # Avoid allocating a model or collision shape for an empty pickup.
    var model: Node3D = _world_model.instantiate() # Instantiate only the shared passive weapon model.
    add_child(model) # Place the model beneath the embedded pickup transform.
    var bounds: AABB = _model_bounds(model, model.transform) # Derive interaction bounds from the actual weapon geometry once.
    var collider: CollisionShape3D = CollisionShape3D.new() # Own the pickup interaction shape directly under its area.
    var shape: BoxShape3D = BoxShape3D.new() # Use cheap box collision for the stationary ray target.
    shape.size = bounds.size + Vector3.ONE * 0.05 # Give the thin visible weapon a small targeting margin.
    collider.shape = shape # Install the geometry-derived interaction bounds.
    collider.position = bounds.get_center() # Align the target with the existing model rather than a guessed origin.
    add_child(collider) # Register the passive searchable weapon area.

func get_loot_inventory() -> LootStorage: # Expose availability through the existing loot-ray target contract.
    return _storage if is_visible_in_tree() and _storage != null and _storage.get_stack_count() > 0 else null # Keep collected weapons outside interaction targeting.

func get_loot_title() -> String: # Resolve the canonical weapon title for the interaction prompt.
    return _definition.display_name # Match the inventory and equipment title exactly.

func try_take(inventory: PlayerInventory) -> bool: # Collect the real weapon atomically through ordinary inventory rules.
    if inventory == null or not is_inside_tree() or not can_process() or get_loot_inventory() == null: # Reject unavailable or already collected world weapons.
        return false # Preserve pickup state when collection cannot begin.
    if not LootStorage.transfer(_storage, inventory, _definition.item_id, 1): # Respect carrying capacity, quantity and matching metadata before removal.
        return false # Leave the weapon visible and saved stock unchanged on failure.
    _remove_from_world() # Remove the collected visual and interaction target after a successful transfer.
    return true # Report a completed pickup without forcing an equipment change.

func _remove_from_world() -> void: # Disable a collected weapon without destroying its persistent inventory record.
    hide() # Remove the weapon model from rendering immediately.
    collision_layer = 0 # Remove the area from subsequent interaction rays immediately.
    for child: Node in get_children(): # Inspect only this pickup's owned runtime children.
        if child is CollisionShape3D: # Disable any installed interaction shape after collection.
            (child as CollisionShape3D).set_deferred("disabled", true) # Apply the shape change safely outside physics query flushing.

func _model_bounds(node: Node3D, local_transform: Transform3D) -> AABB: # Compute static interaction bounds from composed weapon meshes.
    var bounds: AABB = local_transform * (node as MeshInstance3D).get_aabb() if node is MeshInstance3D else AABB() # Include this node's geometry in pickup-local coordinates.
    for child: Node in node.get_children(): # Visit the passive model hierarchy once at initialization.
        if child is Node3D: # Traverse only spatial children that can contribute visible geometry.
            var spatial: Node3D = child as Node3D # Retain a typed transform owner.
            var child_bounds: AABB = _model_bounds(spatial, local_transform * spatial.transform) # Accumulate each mesh transform relative to the pickup.
            if child_bounds.size != Vector3.ZERO: # Ignore empty spatial grouping nodes.
                bounds = child_bounds if bounds.size == Vector3.ZERO else bounds.merge(child_bounds) # Enclose every visible weapon part in one cheap target shape.
    return bounds # Return the complete static weapon interaction bounds.

extends Node3D # Mount inventory-owned weapons on an animated NPC hand.
class_name NpcEquipment # Keep weapon selection and grip composition separate from combat.
const RigMap = preload("res://actors/npcs/villagers/authoring/rig_map.gd") # Resolve anatomical hands across imported rigs.
var inventory: LootStorage # Retain the authoritative inventory shared with corpse loot.
var weapon: EquipmentDefinition # Retain the currently selected canonical weapon.
var _rig: Skeleton3D # Retain the animated hand pose source.
var _hand: int = -1 # Retain the resolved anatomical hand index.
var _grip_basis: Basis = Basis.IDENTITY # Calibrate imported hand axes against the grounded idle pose.
var _model: Node3D # Own only the passive weapon visual.
var _model_transform: Transform3D = Transform3D.IDENTITY # Preserve authored cutting-plane alignment and model proportions.
var _revision: int = -1 # Avoid rescanning an unchanged inventory.

func configure(body: Node3D, rig: Skeleton3D, storage: LootStorage) -> void: # Bind the actor, animated rig and authoritative inventory.
    inventory = storage # Share ownership with persistent NPC loot.
    _rig = rig # Retain the animated skeleton.
    _hand = RigMap.find_target_bone(rig,&"RightHand") # Resolve the right-hand grip bone.
    assert(_hand >= 0,"NPC weapon grip requires the right hand") # Require a supported anatomical grip.
    var hand_basis: Basis = (_rig.global_basis*_rig.get_bone_global_pose(_hand).basis).orthonormalized() # Remove imported scale before calibrating hand orientation.
    _grip_basis = hand_basis.inverse()*body.global_basis.orthonormalized() # Keep the shaft upright relative to the actor in the idle pose.
    sync_inventory() # Resolve the current weapon after grip calibration.

func sync_inventory() -> void: # Select the strongest weapon only when inventory changes.
    if inventory == null or _revision == inventory.get_revision(): return # Skip unavailable or unchanged inventory state.
    _revision = inventory.get_revision() # Remember the observed inventory revision.
    var best: EquipmentDefinition # Track the strongest eligible owned weapon.
    for stack: InventoryStack in inventory.stacks: # Inspect each owned item once.
        var definition: EquipmentDefinition = EquipmentCatalog.get_definition(stack.get_item_id()) # Resolve canonical weapon metadata.
        if definition == null or definition.category != EquipmentDefinition.Category.WEAPON or stack.get_quantity() <= 0: continue # Exclude tools, unknown items and empty stacks.
        if best == null or definition.damage > best.damage: best = definition # Prefer stronger weapons while keeping ties stable.
    if best == weapon: return # Keep an unchanged weapon visual.
    weapon = best # Publish the current canonical weapon choice.
    if is_instance_valid(_model): # Detect a previous passive visual.
        remove_child(_model) # Detach the obsolete weapon immediately.
        _model.queue_free() # Release the obsolete visual safely.
        _model = null # Clear the obsolete model reference.
    if weapon == null: return # Leave the grip empty after disarming.
    var held: Node3D = weapon.held_scene.instantiate() as Node3D # Resolve the passive model without activating player behaviour.
    _model = held.get_node("Model") # Extract the canonical reusable model.
    _model_transform = _model.transform # Capture model alignment independently from first-person root transforms.
    held.remove_child(_model) # Transfer ownership out of the inactive held scene.
    held.free() # Discard first-person mounting and input behaviour.
    add_child(_model) # Install the passive NPC weapon visual.
    _model.name = "HeldWeapon" # Assign a stable runtime visual name.
    _model.top_level = true # Keep actor import scale outside the weapon grip.
    update_pose() # Place the selected model on the animated hand.

func update_pose() -> void: # Follow animated hand motion while preserving model alignment.
    if not is_instance_valid(_model) or _hand < 0: return # Skip empty or unresolved grips.
    var hand: Transform3D = _rig.global_transform*_rig.get_bone_global_pose(_hand) # Resolve the current animated world-space hand pose.
    var basis: Basis = hand.basis.orthonormalized()*_grip_basis # Retain animated orientation without inherited rig scale.
    _model.global_transform = Transform3D(basis,hand.origin+basis.y*.08) * _model_transform # Compose the animated grip with the authored model rotation and scale.

func get_attack_action() -> String: # Select armed animation from canonical weapon metadata.
    if weapon == null: return "" # Leave armed animation selection inactive when disarmed.
    if "axe" in weapon.tool_tags: return "weapon_chop" # Use overhead attacks for chopping heads.
    if "knife" in weapon.tool_tags or "dagger" in weapon.tool_tags or weapon.item_id == &"duelist_rapier": return "weapon_stab" # Use point-first attacks for knives, daggers and rapiers.
    return "weapon_slash" # Use cutting attacks for remaining swords.

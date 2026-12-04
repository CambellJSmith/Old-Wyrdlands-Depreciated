extends EquippedItem # Provides reusable first-person melee behaviour for 3D weapons and tools.
class_name MeleeEquipment # Exposes the melee runtime type for authored held-item scenes.

enum MotionProfile { SLASH, CHOP, STAB } # Select the authored melee motion family.
@export var motion_profile: MotionProfile = MotionProfile.SLASH # Retain the held scene's editor-authored attack selection.

const RECEIVER_SEARCH_DEPTH: int = 4 # Bounds parent traversal when locating an equipment-hit receiver.

var _rest_position: Vector3 = Vector3.ZERO # Stores the authored held-item position used after each swing.
var _rest_rotation: Vector3 = Vector3.ZERO # Stores the authored held-item rotation used after each swing.
var _swing_tween: Tween # Owns the active staged swing animation so it can be replaced safely.

func _ready() -> void: # Captures the authored pose before runtime swing motion begins.
    _rest_position = position # Preserves the scene-defined held-item position.
    _rest_rotation = rotation # Preserves the scene-defined held-item rotation.

func on_unequipped() -> void: # Cancel pending contact before removing or replacing the weapon.
    if _swing_tween != null and _swing_tween.is_valid(): # Detect an active staged attack.
        _swing_tween.kill() # Prevent a removed weapon from applying its scheduled hit.
    position = _rest_position # Restore the authored grip position.
    rotation = _rest_rotation # Restore the authored ready orientation.

func _perform_primary_use() -> bool: # Starts a staged melee swing when the required equipment dependencies are available.
    if _definition == null or _player == null or _camera == null: # Rejects use when equipment initialization is incomplete.
        return false # Prevents animation and hit work without valid dependencies.
    if _player.stealth != null: _player.stealth.begin_attack()
    _play_use_motion() # Runs the appropriate weapon or tool swing and schedules contact at the strike phase.
    return true # Reports that the primary action was accepted.

func _apply_melee_hit() -> void: # Resolves the melee ray exactly when the animated strike reaches its contact pose.
    if _definition == null or _player == null or _camera == null: # Revalidates dependencies because impact happens after the input frame.
        return # Stops safely if the equipped item was invalidated before contact.
    var ray_origin: Vector3 = _camera.global_position # Starts the interaction ray at the active first-person camera.
    var ray_direction: Vector3 = -_camera.global_transform.basis.z.normalized() # Aims the interaction ray through the current view direction.
    var ray_end: Vector3 = ray_origin + ray_direction * _definition.reach # Limits the interaction ray to the equipped definition's reach.
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_origin, ray_end) # Builds a strongly typed 3D ray query for the melee contact.
    var excluded_bodies: Array[RID] = [_player.get_rid()] # Excludes the player body so the held item cannot strike its owner.
    query.exclude = excluded_bodies # Applies the player exclusion list to the ray query.
    query.collide_with_bodies = true # Allows ordinary physics bodies to receive melee contact.
    query.collide_with_areas = true # Allows interaction areas to receive melee contact.
    var result: Dictionary = _camera.get_world_3d().direct_space_state.intersect_ray(query) # Executes the contact test against the current physics world.
    if result.is_empty(): # Detects a swing that did not intersect an eligible collider.
        return # Ends the contact phase without creating a hit payload.
    var collider: Object = result.get("collider") # Retrieves the collider returned by the physics query.
    var receiver: Object = _find_hit_receiver(collider) # Resolves the collider or nearby parent responsible for equipment hits.
    if receiver == null: # Detects world geometry that does not implement equipment-hit handling.
        if collider is PhysicsBody3D: _clink_rumble() # The edge jars against solid scenery.
        return # Leaves non-interactive geometry unaffected.
    var hit_position: Vector3 = result.get("position", ray_end) # Reads the exact world-space contact position with a safe ray-end fallback.
    var hit_normal: Vector3 = result.get("normal", Vector3.UP) # Reads the world-space contact normal with a stable fallback.
    var hit: EquipmentHit = EquipmentHit.create(_player, _definition, hit_position, hit_normal) # Packages equipment, source, and contact data for the target.
    var ambush: float = 1.0
    if receiver is Node3D and _player.stealth != null:
        ambush = _player.stealth.melee_multiplier(receiver as Node3D)
        hit.damage *= ambush
    var health: HealthState = MagicImpact.health_of(MagicImpact.actor_from(receiver))
    var before: float = health.get_health() if health != null else 0.0
    receiver.call("receive_equipment_hit", hit) # Delivers the strongly structured hit to the resolved receiver.
    if health != null and health.get_health() < before: _contact_rumble(ambush > 1.0)
    else: _clink_rumble() # Corpses, wards and objects ring instead of giving way.

func _heft() -> float: # Scales vibration by the authored weapon weight.
    return clampf(_definition.unit_weight / 5.0, 0.0, 1.0) if _definition != null else 0.0

func _is_chop() -> bool:
    return _definition.category == EquipmentDefinition.Category.TOOL or motion_profile == MotionProfile.CHOP

func _swing_rumble() -> void: # Air resistance of the active stroke, distinct per weapon family and weight.
    if _definition == null: return
    var heft: float = _heft()
    if _is_chop(): OddityHaptics.pulse(0.14, 0.18 + 0.35 * heft, 0.12)
    elif motion_profile == MotionProfile.STAB: OddityHaptics.pulse(0.3 + 0.1 * heft, 0.03, 0.045)
    else: OddityHaptics.pulse(0.24 + 0.12 * heft, 0.06 + 0.22 * heft, 0.09)

func _contact_rumble(ambush: bool) -> void: # The blade biting into a living target.
    if ambush:
        OddityHaptics.pattern([[1.0, 0.4, 0.05], [0.0, 0.0, 0.04], [0.8, 1.0, 0.25]])
        return
    var power: float = clampf(_definition.damage / 48.0, 0.0, 1.0)
    if _is_chop(): OddityHaptics.pulse(0.45 + 0.3 * power, 0.6 + 0.4 * power, 0.14 + 0.12 * power)
    elif motion_profile == MotionProfile.STAB: OddityHaptics.pattern([[0.9, 0.25 + 0.4 * power, 0.06], [0.3, 0.2, 0.07]])
    else: OddityHaptics.pulse(0.6 + 0.25 * power, 0.35 + 0.5 * power, 0.1 + 0.1 * power)

func _clink_rumble() -> void: # A hard, dry ring from stone, wood or protection.
    OddityHaptics.pattern([[0.9, 0.15 + 0.35 * _heft(), 0.045], [0.0, 0.0, 0.03], [0.35, 0.0, 0.05]])

func _find_hit_receiver(collider: Object) -> Object: # Searches the collider ancestry for the nearest equipment-hit receiver.
    var current: Object = collider # Begins receiver lookup at the actual object struck by the ray.
    var depth: int = 0 # Tracks bounded ancestry traversal without walking arbitrary scene depth.
    while current != null and depth <= RECEIVER_SEARCH_DEPTH: # Visits the collider and a limited number of parent nodes.
        if current.has_method("receive_equipment_hit"): # Detects the interaction contract without coupling to a concrete target class.
            return current # Uses the nearest object that explicitly accepts equipment hits.
        if current is Node: # Checks whether ancestry traversal is valid for the current object.
            current = (current as Node).get_parent() # Continues lookup at the current node's parent.
        else: # Handles non-node colliders that cannot expose a scene-tree parent.
            break # Stops ancestry traversal when no parent relationship is available.
        depth += 1 # Advances the bounded receiver-search depth.
    return null # Reports that the struck object has no compatible equipment-hit receiver.

func _play_use_motion() -> void: # Selects a swing profile that matches the equipped item's authored category.
    if _swing_tween != null and _swing_tween.is_valid(): # Detects an existing runtime swing animation.
        _swing_tween.kill() # Prevents overlapping tweens from fighting over the same held-item transform.
    position = _rest_position # Resets the item to its authored translation before beginning a new swing.
    rotation = _rest_rotation # Resets the item to its authored rotation before beginning a new swing.
    if _definition.category == EquipmentDefinition.Category.TOOL or motion_profile == MotionProfile.CHOP: # Select overhead working and axe motion.
        _play_tool_swing() # Drive the forward-facing cutting head downward.
    elif motion_profile == MotionProfile.STAB: # Select knife and rapier thrusting motion.
        _play_knife_thrust() # Drive the point along camera forward.
    else: # Select ordinary sword cutting motion.
        _play_weapon_swing() # Drive a diagonal cutting arc.

func _play_weapon_swing() -> void: # Animates windup, diagonal strike, follow-through, and recovery for a melee weapon.
    var windup_position: Vector3 = _rest_position + Vector3(0.055, 0.035, 0.045) # Moves the weapon slightly back toward the ready shoulder before the cut.
    var windup_rotation: Vector3 = _rest_rotation + Vector3(deg_to_rad(-12.0), deg_to_rad(-24.0), deg_to_rad(34.0)) # Cocks the weapon into a diagonal preparation pose.
    var strike_position: Vector3 = _rest_position + Vector3(-0.095, -0.055, -0.035) # Drives the weapon across and forward through the visible strike path.
    var strike_rotation: Vector3 = _rest_rotation + Vector3(deg_to_rad(18.0), deg_to_rad(32.0), deg_to_rad(-46.0)) # Rotates the weapon through a broad diagonal cutting arc.
    var follow_position: Vector3 = _rest_position + Vector3(-0.12, -0.075, 0.02) # Carries momentum slightly beyond the actual impact position.
    var follow_rotation: Vector3 = _rest_rotation + Vector3(deg_to_rad(24.0), deg_to_rad(38.0), deg_to_rad(-55.0)) # Continues the blade rotation after contact instead of stopping abruptly.
    _swing_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS) # Creates a node-bound tween that is discarded automatically with the equipped item.
    _swing_tween.set_trans(Tween.TRANS_QUAD) # Uses smooth acceleration curves across the staged weapon motion.
    _swing_tween.set_ease(Tween.EASE_IN_OUT) # Blends each weapon stage without mechanical linear movement.
    _swing_tween.tween_property(self, "position", windup_position, 0.09) # Pulls the weapon into the short anticipatory windup.
    _swing_tween.parallel().tween_property(self, "rotation", windup_rotation, 0.09) # Rotates into the windup at the same time as the translation.
    _swing_tween.tween_callback(_swing_rumble)
    _swing_tween.tween_property(self, "position", strike_position, 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN) # Accelerates quickly through the active cutting stroke.
    _swing_tween.parallel().tween_property(self, "rotation", strike_rotation, 0.10).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN) # Drives the visual blade arc through the same strike interval.
    _swing_tween.tween_callback(_apply_melee_hit) # Applies gameplay contact when the visible weapon reaches its strike pose.
    _swing_tween.tween_property(self, "position", follow_position, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT) # Lets the weapon continue naturally after contact.
    _swing_tween.parallel().tween_property(self, "rotation", follow_rotation, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT) # Carries rotational momentum through the follow-through.
    _swing_tween.tween_property(self, "position", _rest_position, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) # Returns the weapon smoothly to the ready position.
    _swing_tween.parallel().tween_property(self, "rotation", _rest_rotation, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) # Settles the weapon back into its authored ready angle.

func _play_tool_swing() -> void: # Animates a heavier overhead work swing for pickaxes and similar tools.
    var windup_position: Vector3 = _rest_position + Vector3(0.02, 0.085, 0.055) # Raises the tool and pulls it back before the downward stroke.
    var windup_rotation: Vector3 = _rest_rotation + Vector3(deg_to_rad(40.0), 0.0, deg_to_rad(10.0)) # Rotates the tool into a high overhead preparation pose.
    var strike_position: Vector3 = _rest_position + Vector3(-0.025, 0.30, -0.045) # Extends the grip so the forward-rotating cutting head stays visible through contact.
    var strike_rotation: Vector3 = Vector3(deg_to_rad(-75.0), 0.0, deg_to_rad(-5.0)) # Rotates the tool through a forceful downward working arc.
    var follow_position: Vector3 = _rest_position + Vector3(-0.03, 0.15, 0.015) # Lowers the grip after contact while retaining visible follow-through.
    var follow_rotation: Vector3 = Vector3(deg_to_rad(-90.0), 0.0, deg_to_rad(-5.0)) # Continues the tool rotation briefly after impact.
    _swing_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS) # Creates a node-bound tween for the complete staged tool motion.
    _swing_tween.set_trans(Tween.TRANS_QUAD) # Uses smooth acceleration curves while retaining a weighty feel.
    _swing_tween.set_ease(Tween.EASE_IN_OUT) # Blends preparation and recovery without abrupt transform changes.
    _swing_tween.tween_property(self, "position", windup_position, 0.15) # Raises the tool into a visibly heavier windup.
    _swing_tween.parallel().tween_property(self, "rotation", windup_rotation, 0.15) # Rotates overhead throughout the windup translation.
    _swing_tween.tween_callback(_swing_rumble)
    _swing_tween.tween_property(self, "position", strike_position, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN) # Accelerates the tool down through the active impact stroke.
    _swing_tween.parallel().tween_property(self, "rotation", strike_rotation, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN) # Rotates through the heavy impact arc alongside the translation.
    _swing_tween.tween_callback(_apply_melee_hit) # Applies gameplay contact only when the visible tool reaches impact.
    _swing_tween.tween_property(self, "position", follow_position, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT) # Lets the tool sink slightly through the contact before recovery.
    _swing_tween.parallel().tween_property(self, "rotation", follow_rotation, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT) # Preserves rotational follow-through after the strike.
    _swing_tween.tween_property(self, "position", _rest_position, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) # Returns the heavier tool to its ready position at a slower rate.
    _swing_tween.parallel().tween_property(self, "rotation", _rest_rotation, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT) # Settles the tool back into its authored ready angle.

func _play_knife_thrust() -> void: # Drive the authored upright blade tip straight forward at contact.
    var windup: Vector3 = _rest_position + Vector3(0.035, -0.015, 0.08) # Pull the grip back before the thrust.
    var strike: Vector3 = _rest_position + Vector3(-0.20, 0.06, -0.24) # Extend the grip forward and toward the aiming line.
    var strike_rotation: Vector3 = Vector3(-PI * 0.5, 0.0, 0.0) # Align the blade's upward model axis with camera forward.
    var windup_rotation: Vector3 = _rest_rotation.lerp(strike_rotation, 0.35) # Prepare the blade without reversing its tip.
    _swing_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS) # Keep visual contact and the ray query on physics frames.
    _swing_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT) # Smooth the preparation and recovery stages.
    _swing_tween.tween_property(self, "position", windup, 0.07) # Retract the grip during preparation.
    _swing_tween.parallel().tween_property(self, "rotation", windup_rotation, 0.07) # Aim the blade during preparation.
    _swing_tween.tween_callback(_swing_rumble)
    _swing_tween.tween_property(self, "position", strike, 0.08).set_ease(Tween.EASE_IN) # Accelerate the grip into contact.
    _swing_tween.parallel().tween_property(self, "rotation", strike_rotation, 0.08) # Finish aiming the tip along the thrust.
    _swing_tween.tween_callback(_apply_melee_hit) # Deliver one hit at the visible contact pose.
    _swing_tween.tween_interval(0.05) # Briefly retain extension before recovery.
    _swing_tween.tween_property(self, "position", _rest_position, 0.15).set_ease(Tween.EASE_OUT) # Recover the authored grip position.
    _swing_tween.parallel().tween_property(self, "rotation", _rest_rotation, 0.15) # Recover the authored upright ready angle.

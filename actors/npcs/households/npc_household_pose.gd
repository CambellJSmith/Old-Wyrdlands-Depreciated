extends RefCounted # Apply reversible household poses without replacing an NPC's model or animation library.
class_name NpcHouseholdPose # Keep furniture-use presentation separate from routine decisions and physical navigation.

const MAPPER: GDScript = preload("res://actors/npcs/villagers/authoring/rig_map.gd") # Reuse the existing cross-model semantic bone lookup.
var activity: String = "" # Retain the active reversible furniture pose.
var _base: Transform3D = Transform3D.IDENTITY # Retain the imported visual transform before using furniture.
var _elapsed: float = 0.0 # Advance subtle working hand motion independently from schedule timing.
var _bones: Dictionary[String, int] = {} # Cache semantic bone indexes once per actor model.
var _joint_poses: Dictionary[int, Quaternion] = {} # Retain the ordinary joint poses before adding household gestures.
var _visual_id: int = 0 # Detect imported visual replacement without retaining the old model.

func set_activity(actor: Villager, value: String) -> void: # Begin or release a household pose while preserving imported scale.
    if activity == value: return # Avoid resetting a stable pose on every routine tick.
    restore(actor) # Release the preceding visual pose before taking new ownership.
    activity = value # Retain the new furniture-use intention.
    if actor._visual != null: _base = actor._visual.transform # Preserve this model's ordinary grounded visual frame.
    _elapsed = 0.0 # Restart bounded hand motion for the new task.

func restore(actor: Villager) -> void: # Return visual ownership to ordinary animation before moving or fighting.
    before_animation(actor) # Release additive joint ownership as well as visual orientation.
    if actor._visual != null and not activity.is_empty(): actor._visual.transform = _base # Preserve the original imported model scale and offset.
    activity = "" # Release furniture presentation ownership.

func apply(actor: Villager, delta: float) -> void: # Apply household presentation after the ordinary idle pose has advanced.
    if activity.is_empty() or actor._visual == null: return # Leave ordinary animation and missing-model fixtures untouched.
    _elapsed += delta # Retain continuous low-frequency working motion.
    if _visual_id != actor._visual.get_instance_id(): # Resolve semantic bones only when the imported model changes.
        _visual_id = actor._visual.get_instance_id() # Remember the active visual identity.
        _bones.clear() # Release preceding model indexes.
        if actor._rig != null: # Support model-free behavior fixtures safely.
            for semantic: String in ["RightArm", "RightForeArm", "LeftArm", "LeftForeArm", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg"]: _bones[semantic] = MAPPER.find_target_bone(actor._rig, semantic) # Cache existing rig mapping rather than searching every frame.
    actor._visual.transform = _base # Begin from the same unmodified imported frame.
    if activity == "sleep": # Lay the idle body along the actual bed's long axis.
        actor._visual.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * _base.basis, Basis(Vector3.RIGHT, PI * 0.5) * _base.origin) # Preserve proportions while turning the standing frame into a lying frame.
    elif activity in ["eat", "sit"]: # Settle the body onto its stool or upholstered bench.
        actor._visual.position.y -= 0.35 # Lower the hips toward the actual seat.
        for side: String in ["Left", "Right"]: # Bend both legs into a seated resting pose.
            _bend(actor, side + "UpLeg", -1.0) # Bring the thighs forward toward the seat.
            _bend(actor, side + "Leg", 1.35) # Let lower legs hang beneath the knees.
        if activity == "eat": _bend(actor, "RightForeArm", -0.6 + sin(_elapsed * 1.8) * 0.12) # Give meals a restrained hand-to-table motion.
    elif activity in ["cook", "work", "tidy", "relax"]: # Show actual hand activity instead of playing combat attacks at furniture.
        _bend(actor, "RightArm", -0.55) # Raise the working arm toward the surface.
        _bend(actor, "RightForeArm", -0.45 + sin(_elapsed * (2.2 if activity == "cook" else 1.3)) * 0.12) # Give cooking, writing and sorting a subtle repeated gesture.
        if activity in ["work", "relax"]: _bend(actor, "LeftForeArm", -0.35) # Support books and writing with the other arm.

func _bend(actor: Villager, semantic: String, angle: float) -> void: # Add a small semantic joint rotation to the freshly evaluated idle pose.
    var bone: int = int(_bones.get(semantic, -1)) # Resolve the cached imported joint.
    if bone < 0 or actor._rig == null: return # Leave unsupported model joints unchanged.
    _joint_poses[bone] = actor._rig.get_bone_pose_rotation(bone) # Retain the unmodified imported joint pose for the next frame.
    actor._rig.set_bone_pose_rotation(bone, _joint_poses[bone] * Quaternion(Vector3.RIGHT, angle)) # Keep the current animation pose as the gesture's starting point.

func before_animation(actor: Villager) -> void: # Remove preceding additive joint offsets before evaluating another imported pose.
    if actor._rig != null and actor._visual != null and _visual_id == actor._visual.get_instance_id(): # Restore only the same live imported skeleton.
        for bone: int in _joint_poses: actor._rig.set_bone_pose_rotation(bone, _joint_poses[bone]) # Prevent additive hand and seated rotations from accumulating across frames.
    _joint_poses.clear() # Release preceding pose ownership before the next animation evaluation.

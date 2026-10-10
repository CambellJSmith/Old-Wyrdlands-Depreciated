extends RefCounted # Builds a bounded articulated skeleton from the existing humanoid anatomy map.

const RIG_MAP: Script = preload("res://actors/npcs/villagers/authoring/rig_map.gd") # Shares anatomy across imported Mixamo and numbered monster rigs.
const SEGMENTS: Dictionary[StringName, StringName] = { # Selects substantial body parts while leaving fingers and helper bones inherited.
    &"Hips": &"Spine", &"Spine": &"Spine1", &"Spine1": &"Spine2", &"Spine2": &"Neck", # Connects the pelvis and flexible torso.
    &"Neck": &"Head", &"Head": &"HeadTop_End", # Connects the neck and head.
    &"LeftArm": &"LeftForeArm", &"LeftForeArm": &"LeftHand", &"LeftHand": &"LeftHandMiddle1", # Connects the left arm and hand.
    &"RightArm": &"RightForeArm", &"RightForeArm": &"RightHand", &"RightHand": &"RightHandMiddle1", # Connects the right arm and hand.
    &"LeftUpLeg": &"LeftLeg", &"LeftLeg": &"LeftFoot", &"LeftFoot": &"LeftToeBase", # Connects the left leg and foot.
    &"RightUpLeg": &"RightLeg", &"RightLeg": &"RightFoot", &"RightFoot": &"RightToeBase", # Connects the right leg and foot.
} # Ends the simulated anatomy selection.

static func build(skeleton: Skeleton3D, loot_target: Node3D) -> PhysicalBoneSimulator3D: # Attaches every body to the simulator that owns its bone mapping.
    var simulator: PhysicalBoneSimulator3D = PhysicalBoneSimulator3D.new() # Owns the complete physics-to-skeleton handoff.
    simulator.name = "FullSkeletonSimulator" # Provides a stable inspection path.
    skeleton.add_child(simulator) # Resolves the owning skeleton before adding physical bones.
    var bones: Dictionary[int, StringName] = {} # Keeps anatomical selection in skeleton hierarchy order.
    for semantic: StringName in SEGMENTS: # Resolves each substantial body part once at death.
        var index: int = RIG_MAP.find_target_bone(skeleton, semantic) # Supports every current imported humanoid naming scheme.
        if index >= 0: # Skips optional anatomy absent from a particular rig.
            bones[index] = semantic # Retains the semantic for shape sizing.
    var indexes: Array[int] = [] # Stores sorted bone identifiers for parent-first creation.
    indexes.assign(bones.keys()) # Copies the small selected bone set.
    indexes.sort() # Ensures ancestor physics bodies exist before their joints are created.
    for index: int in indexes: # Builds only selected bones rather than every finger and helper.
        _add_body(skeleton, simulator, index, bones[index], loot_target) # Measures colliders in world units and connects the nearest simulated ancestor.
    var bodies: Array[Node] = simulator.get_children() # Captures the bounded completed body set.
    for first: int in range(bodies.size()): # Prevents a corpse's overlapping adjacent shapes from fighting its joints.
        for second: int in range(first + 1, bodies.size()): # Adds each within-corpse collision exception once.
            (bodies[first] as PhysicalBone3D).add_collision_exception_with(bodies[second] as PhysicalBone3D) # Retains collisions with terrain and other actors.
            (bodies[second] as PhysicalBone3D).add_collision_exception_with(bodies[first] as PhysicalBone3D) # Excludes the same pair in both collision directions.
    return simulator # Leaves activation to the corpse after the complete rig exists.

static func _add_body(skeleton: Skeleton3D, simulator: PhysicalBoneSimulator3D, index: int, semantic: StringName, loot_target: Node3D) -> void: # Places each collider between anatomical landmarks in the death pose.
    var bone_pose: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(index) # Includes imported scale and the actor's current facing.
    var endpoint_index: int = RIG_MAP.find_target_bone(skeleton, SEGMENTS[semantic]) # Finds the distal anatomical landmark.
    var endpoint: Vector3 = bone_pose.origin + bone_pose.basis.orthonormalized().y * 0.15 # Gives terminal bones a small usable fallback volume.
    if endpoint_index >= 0: # Uses actual proportions wherever the rig supplies a landmark.
        endpoint = (skeleton.global_transform * skeleton.get_bone_global_pose(endpoint_index)).origin # Measures the complete current-pose segment.
    var length: float = maxf(bone_pose.origin.distance_to(endpoint), 0.06) # Prevents degenerate capsules on short spine segments.
    var direction: Vector3 = (endpoint - bone_pose.origin).normalized() # Aligns the collider to the actual segment instead of assumed bone axes.
    if direction.is_zero_approx(): # Handles coincident helper landmarks safely.
        direction = Vector3.UP # Supplies a valid capsule orientation.
    var body_pose: Transform3D = Transform3D(Basis(Quaternion(Vector3.UP, direction)), bone_pose.origin.lerp(endpoint, 0.5)) # Centers a unit-scale capsule along the visible limb.
    var body: PhysicalBone3D = PhysicalBone3D.new() # Creates one independently moving piece of the connected ragdoll.
    body.name = "Ragdoll_%s" % semantic # Exposes readable anatomical body names.
    body.set("bone_name", skeleton.get_bone_name(index)) # Binds the body to the imported skeleton's actual bone name.
    body.body_offset = bone_pose.affine_inverse() * body_pose # Cancels imported units so physical shapes remain at their measured world size.
    body.collision_layer = 4 # Keeps the body visible to existing actor and loot raycasts.
    body.collision_mask = 1 | 4 # Collides with terrain, structures and other actors.
    body.mass = 4.0 if semantic in [&"Hips", &"Spine", &"Spine1", &"Spine2"] else 1.0 # Gives the torso weight without extreme connected-body mass ratios.
    body.linear_damp = 0.05 # Preserves falling momentum with slight resistance.
    body.angular_damp = 0.15 # Allows loose rotation without perpetual jitter.
    body.friction = 0.65 # Lets the collapsed body settle on the ground.
    if is_instance_valid(loot_target): # Keeps every physical hit connected to the existing inventory owner.
        body.set_meta("loot_target", loot_target) # Avoids relying on the depth of imported scene nesting.
    var shape: CollisionShape3D = CollisionShape3D.new() # Owns this limb's collision volume.
    var capsule: CapsuleShape3D = CapsuleShape3D.new() # Provides rounded contacts during tumbling.
    capsule.radius = clampf(length * 0.24, 0.035, 0.12) # Scales limb thickness to its actual anatomical length.
    capsule.height = maxf(length, capsule.radius * 2.0) # Covers the segment while respecting capsule geometry.
    shape.shape = capsule # Installs the measured collider.
    body.add_child(shape) # Keeps shape and simulated body together.
    simulator.add_child(body) # Registers the physical bone with the active simulator rather than the Skeleton3D directly.

static func connect_joints(simulator: PhysicalBoneSimulator3D) -> void: # Binds pivots after simulation has copied the final animated pose into its bone cache.
    for child: Node in simulator.get_children(): # Connects only the bounded physical body selection.
        var body: PhysicalBone3D = child as PhysicalBone3D # Resolves this anatomical body.
        if body == null or body.name == &"Ragdoll_Hips": # Leaves the pelvis free and skips non-body helpers.
            continue # Avoids anchoring the root to an unrelated body.
        body.joint_type = PhysicalBone3D.JOINT_TYPE_PIN # Keeps anatomical pivots connected while allowing completely passive, floppy rotation.
        body.set("joint_constraints/damping", 1.0) # Damps pivot separation without adding an angular motor or a standing target pose.

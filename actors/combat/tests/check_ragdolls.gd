extends SceneTree # Exercises the real imported NPC models through death and sustained physics simulation.

const RIG_MAP: Script = preload("res://actors/npcs/villagers/authoring/rig_map.gd") # Resolves anatomical landmarks across every supported rig.
var _npcs: Array[Villager] = [] # Retains the current live-actor fixtures.
var _starts: Array[Vector3] = [] # Records pelvis positions before the physics fall.
var _arm_poses: Array[Basis] = [] # Records arm orientation relative to the torso at death.
var _death_poses: Array[Array] = [] # Stores the evaluated bone poses before animation relinquishes control.
var _skin_positions: Dictionary[int, Vector3] = {} # Captures the final visible pelvis pose after skeleton modifiers run.
var _torso_lengths: Array[float] = []
var _anchors: Array[Dictionary] = [] # Records parent-local joint anchors to detect detached limbs.

func _initialize() -> void: # Starts fixtures after the tree is available.
    run.call_deferred() # Allows production scene dependencies to load first through the regression runner.

func run() -> void: # Verifies activation, collapse, articulation, contacts, loot metadata and lifetime.
    LootSession.records.clear() # Gives each model independent persistent health and inventory.
    var world: Node3D = Node3D.new() # Owns an isolated physics arena without terrain generation.
    root.add_child(world) # Activates the test physics space.
    var floor_body: StaticBody3D = StaticBody3D.new() # Provides a real floor for all corpses.
    var floor_shape: CollisionShape3D = CollisionShape3D.new() # Owns the floor's contact shape.
    var box: BoxShape3D = BoxShape3D.new() # Covers the complete separated model lineup.
    box.size = Vector3(80.0, 1.0, 20.0) # Leaves enough space for each body to collapse independently.
    floor_shape.shape = box # Installs the arena collider.
    floor_body.add_child(floor_shape) # Attaches contact geometry to the static world.
    floor_body.position = Vector3(26.0, -0.5, 0.0) # Places the upper floor surface at the standing level.
    world.add_child(floor_body) # Enables ground contacts before spawning the characters.
    for model: int in range(Villager.MODEL_PATHS.size()): # Exercises all current humanoid and monster imports.
        var npc: Villager = Villager.new() # Uses the actual health and corpse handoff implementation.
        npc.configure_space(world, {"role": "ragdoll_test", "model": model, "seed": 87000 + model, "route": [Vector2(model * 4.0, 0.0), Vector2(model * 4.0, 1.0)]}) # Supplies deterministic isolated population state.
        world.add_child(npc) # Loads the real model, idle pose, health and equipment components.
        npc.set_physics_process(false) # Stops patrol queries in the minimal arena.
        npc.set_process(false) # Evaluates visual ownership explicitly in this regression.
        npc.rotation.y = 0.4 # Exercises a nontrivial world orientation during the handoff.
        npc._animation.play("Quaternius/" + ["Idle_Loop", "Walk_Loop", "Punch_Jab"][model % 3]) # Covers idle, moving and attacking death poses across the lineup.
        npc._animation.advance(0.3) # Evaluates a nonzero point in the selected production animation.
        npc._ground_feet() # Applies the normal live-character grounding before death.
        var bone_poses: Array[Transform3D] = [] # Captures the actual animated skeleton in world space.
        for bone_index: int in range(npc._rig.get_bone_count()): # Retains each imported bone without assuming a naming scheme.
            bone_poses.append(npc._rig.global_transform * npc._rig.get_bone_global_pose(bone_index)) # Records the world pose that physics must inherit.
        _death_poses.append(bone_poses) # Keeps the pre-death pose independent from simulator updates.
        var visual_pose: Transform3D = npc._visual.global_transform # Records imported grounding and facing before reparenting.
        npc._rig.skeleton_updated.connect(_capture_skin_pose.bind(npc)) # Observes the same final pose sent to the visible mesh.
        npc.health.set_health(0.0) # Triggers the real health-to-ragdoll signal path.
        assert(npc._visual.global_transform.is_equal_approx(visual_pose), "Death Changed The Imported Visual Transform") # Rejects scale, facing or foot-offset snaps.
        assert(npc.collision_layer == 0 and npc.collision_mask == 0, "Dead Standing Capsule Still Collides") # Prevents the old controller from holding the corpse upright.
        _npcs.append(npc) # Retains the actor for multi-frame physics checks.
    await process_frame # Allows deferred simulator construction to complete.
    for npc: Villager in _npcs: # Inspects each complete production ragdoll.
        var corpse: RagdollCorpse = npc._ragdoll # Resolves the newly constructed corpse controller.
        var bones: Array[PhysicalBone3D] = corpse._bones # Reads the bounded physical skeleton for runtime assertions.
        assert(bones.size() == 18, "Missing Physical Anatomy For Model %d" % npc.model_index) # Requires the complete selected body on every shipped model.
        assert(corpse._simulator.is_simulating_physics() and corpse.freeze, "Corpse Simulation Did Not Start") # Reproduces the original frozen-container failure when bones are inactive.
        var chest: PhysicalBone3D = corpse._simulator.get_node("Ragdoll_Spine2") as PhysicalBone3D
        _torso_lengths.append(bones[0].global_position.distance_to(chest.global_position))
        _starts.append(bones[0].global_position) # Captures the initial hip height.
        var arm: PhysicalBone3D = corpse._simulator.get_node("Ragdoll_LeftForeArm") as PhysicalBone3D # Selects a distal limb for independent-motion checks.
        _arm_poses.append(bones[0].global_basis.inverse() * arm.global_basis) # Records relative articulation instead of whole-body rotation.
        var anchors: Dictionary = {} # Collects original parent-local pivot positions.
        for bone: PhysicalBone3D in bones: # Checks binding, activation and loot routing on every physical collider.
            assert(bone.get_parent() == corpse._simulator and bone.get_bone_id() >= 0 and bone.is_simulating_physics(), "Unbound Or Inactive Physical Bone") # Requires actual simulator ownership.
            var death_pose: Transform3D = _death_poses[npc.model_index][bone.get_bone_id()] # Recovers this body's last animated world pose.
            var inherited_pose: Transform3D = bone.global_transform * bone.body_offset.affine_inverse() # Resolves the physical body's actual skeleton pivot.
            assert(death_pose.origin.distance_to(inherited_pose.origin) < 0.06, "Ragdoll Snapped Away From The Death Pose") # Rejects activation in a reset or rest pose.
            assert(bone.get_meta("loot_target") == npc, "Physical Limb Lost Its Loot Owner") # Keeps ray-selected limbs connected to inventory.
            assert(bone.global_basis.get_scale().is_equal_approx(Vector3.ONE), "Imported Scale Leaked Into A Physics Body") # Protects world-sized contacts from rig unit conversions.
            var parent_index: int = npc._rig.get_bone_parent(bone.get_bone_id()) # Searches the skeleton's nearest selected ancestor.
            var parent_body: PhysicalBone3D = null # Resolves the physical parent used by Godot's joint binding.
            while parent_index >= 0 and parent_body == null: # Skips unsimulated shoulders and helper nodes.
                for candidate: PhysicalBone3D in bones: # Searches the small bounded physical skeleton.
                    if candidate.get_bone_id() == parent_index: # Matches the nearest simulated ancestor.
                        parent_body = candidate # Retains the joint's parent body.
                        break # Stops once its physical parent is found.
                parent_index = npc._rig.get_bone_parent(parent_index) # Continues through any skipped skeleton helpers.
            if parent_body != null: # Records connected limbs while leaving the pelvis unconstrained.
                assert(bone.joint_type != PhysicalBone3D.JOINT_TYPE_NONE, "Disconnected Ragdoll Limb") # Rejects bodies that would fall apart independently.
                anchors[bone] = [parent_body, parent_body.to_local(bone.global_transform * bone.joint_offset.origin), parent_body.global_basis.inverse() * bone.global_basis * bone.joint_offset.basis] # Stores the parent-local point that must remain attached.
        _anchors.append(anchors) # Keeps anatomical joint checks independent of later body motion.
    for frame: int in range(240): # Lets gravity, contacts and passive joints produce a complete collapse.
        if frame == 45:
            for npc: Villager in _npcs:
                var hand: PhysicalBone3D = npc._ragdoll._simulator.get_node("Ragdoll_LeftHand") as PhysicalBone3D
                hand.apply_central_impulse(Vector3(0.6, 0.4, -0.6) * hand.mass) # Stress attachment and rotation limits during the fall.
        await physics_frame # Advances actual engine physics rather than calling implementation methods directly.
    await process_frame # Completes the final visible skeleton update after the last physics step.
    for index: int in range(_npcs.size()): # Verifies the outcome for every real imported rig.
        var npc: Villager = _npcs[index] # Resolves the corresponding model fixture.
        var corpse: RagdollCorpse = npc._ragdoll # Reads its surviving physical skeleton.
        var hips: PhysicalBone3D = corpse._bones[0] # Measures fall height at the physical pelvis.
        var arm: PhysicalBone3D = corpse._simulator.get_node("Ragdoll_LeftForeArm") as PhysicalBone3D # Measures an independently moving limb.
        var rotation_change: float = _arm_poses[index].get_rotation_quaternion().angle_to((hips.global_basis.inverse() * arm.global_basis).get_rotation_quaternion()) # Separates articulation from rotating the whole model rigidly.
        print("RAGDOLL model=", npc.model_index, " start=", _starts[index].y, " final=", hips.global_position.y, " articulation=", rotation_change) # Reports observable collapse for each imported character.
        assert(hips.global_position.y < _starts[index].y - 0.3, "Dead NPC Stayed Upright") # Requires an actual gravity-driven fall.
        var visible_hip: Vector3 = (hips.global_transform * hips.body_offset.affine_inverse()).origin # Resolves the simulated bone pivot from its collider center.
        assert(_skin_positions.has(npc.model_index) and _skin_positions[npc.model_index].distance_to(visible_hip) < 0.05, "Visible Mesh Did Not Follow The Physical Skeleton") # Rejects physics-only motion beneath a frozen rendered NPC.
        assert(rotation_change > 0.15, "Corpse Fell As One Rigid Statue") # Requires loose relative limb rotation.
        var chest: PhysicalBone3D = corpse._simulator.get_node("Ragdoll_Spine2") as PhysicalBone3D
        assert(hips.global_position.distance_to(chest.global_position) >= _torso_lengths[index] * 0.65, "Torso Crumpled Into Its Pelvis")
        for bone: PhysicalBone3D in corpse._bones: # Checks finite positions and real floor support.
            assert(bone.global_position.is_finite() and bone.global_position.y > -0.25 and bone.global_position.y < 2.0, "Ragdoll Exploded Or Fell Through The Floor") # Rejects unstable joints and missing contacts.
        for bone: PhysicalBone3D in _anchors[index]: # Verifies that limp limbs remain attached after impact.
            var anchor: Array = _anchors[index][bone] # Reads the original parent-local pivot.
            var parent: PhysicalBone3D = anchor[0] as PhysicalBone3D # Resolves the moving joint parent.
            assert(parent.to_global(anchor[1]).distance_to(bone.global_transform * bone.joint_offset.origin) < 0.15, "Ragdoll Limb Detached")
            var parent_frame: Basis = parent.global_basis * (anchor[2] as Basis)
            var child_frame: Basis = bone.global_basis * bone.joint_offset.basis
            var angles: Vector3 = (child_frame.inverse() * parent_frame).get_euler(EULER_ORDER_XYZ) # Match the solver's child-to-parent joint frame.
            for axis: int in range(3):
                var property: String = "joint_constraints/" + ["x", "y", "z"][axis]
                var upper: float = deg_to_rad(float(bone.get(property + "/angular_limit_upper")))
                var lower: float = deg_to_rad(float(bone.get(property + "/angular_limit_lower")))
                assert(angles[axis] >= lower - 0.2 and angles[axis] <= upper + 0.2, "Joint Exceeded Its Angular Limit: %s %d %.3f not in %.3f..%.3f" % [bone.name, axis, angles[axis], lower, upper]) # Allow small solver compliance after impact.
        npc._process(1.0) # Updates persistent corpse location through the normal actor process path.
        assert(npc.global_position.distance_to(hips.global_position) < 0.01, "Loot Owner Did Not Follow The Corpse") # Keeps loot reach and streaming tied to the fallen body.
        var old_body: Vector3 = hips.global_position # Records the body before rebasing.
        var shift: Vector3 = Vector3(100.0, 0.0, -60.0) # Exercises a translated floating-origin correction.
        corpse.shift_origin(shift) # Rebases both container and top-level physics bodies.
        assert(hips.global_position.is_equal_approx(old_body + shift), "Origin Shift Lost The Physical Corpse") # Requires an exact pose-preserving translation.
        corpse.shift_origin(-shift) # Restores the fixture to its arena before revival.
        npc.health.restore_full_health() # Exercises animation ownership returning to a living character.
        assert(npc._ragdoll == null and npc._visual.get_parent() == npc and npc._rig.find_child("FullSkeletonSimulator", true, false) == null, "Revival Left Physics Controlling The Model") # Requires complete physical handoff cleanup.
        npc.health.set_health(0.0) # Exercises a second death without duplicate physical skeletons.
    await process_frame # Completes the second deferred ragdoll startup.
    var corpses: Array[RagdollCorpse] = [] # Retains sibling corpse references to verify streaming cleanup.
    for npc: Villager in _npcs: # Removes the owning population actors.
        corpses.append(npc._ragdoll) # Tracks the independently parented visual lifetime.
        npc.queue_free() # Uses the same lifetime path as streaming unload.
    await process_frame # Releases actors and queues their sibling corpses.
    await process_frame # Completes deferred corpse deletion.
    for corpse: RagdollCorpse in corpses: # Verifies no orphan physics bodies survive the actor.
        assert(not is_instance_valid(corpse), "Streaming Left An Orphan Corpse") # Rejects leaked simulation and duplicated visuals on reload.
    world.queue_free() # Releases the isolated arena.
    await process_frame # Completes fixture cleanup before exit.
    print("PASS All NPC Rigs Collapse, Articulate, Stay Connected, Collide, Remain Lootable, Rebase, Revive And Unload") # Reports the completed behavioural regression.
    quit() # Returns success to the command-line runner.

func _capture_skin_pose(npc: Villager) -> void: # Reads the final modifier pose during the signal where Godot exposes it.
    var hips: int = RIG_MAP.find_target_bone(npc._rig, &"Hips") # Resolves the imported model's pelvis.
    _skin_positions[npc.model_index] = (npc._rig.global_transform * npc._rig.get_bone_global_pose(hips)).origin # Records the actual skinning pose in world coordinates.

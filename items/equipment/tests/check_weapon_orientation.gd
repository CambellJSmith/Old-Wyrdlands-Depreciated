extends SceneTree # Audit every authored melee scene through deterministic attack and grip checks.

class MotionProbe extends MeleeEquipment: # Observe production motion without delivering damage to a gameplay actor.
    var contacts: int = 0 # Count scheduled strike callbacks.
    var contact_transform: Transform3D # Retain the actual animated strike pose.
    func _apply_melee_hit() -> void: # Observe the same contact callback used by production attacks.
        contacts += 1 # Count each contact once.
        contact_transform = transform # Capture the root pose at the contact instant.

func _initialize() -> void: # Wait for global class registration and scene initialization.
    _run.call_deferred() # Run the bounded catalogue audit after startup.

func _run() -> void: # Validate every weapon and tool rather than representative samples.
    var seen: Dictionary[StringName, bool] = {} # Detect duplicate catalogue identities.
    for definition: EquipmentDefinition in EquipmentCatalog.get_all_definitions(): # Visit the complete canonical collection.
        assert(definition.is_valid() and not seen.has(definition.item_id)) # Require a unique usable held scene.
        seen[definition.item_id] = true # Record the validated identity.
        assert(is_finite(definition.reach) and definition.reach > 0.0) # Require a usable bounded hit distance.
        assert(is_finite(definition.damage) and definition.damage > 0.0) # Require effective melee damage.
        assert(is_finite(definition.primary_cooldown) and definition.primary_cooldown > 0.0) # Require a usable attack cooldown.
        _check_motion(definition) # Audit ready pose, strike direction, recovery and cancellation.
        _check_npc_grip(definition) # Audit model-local transforms on differently oriented and scaled rigs.
    assert(seen.size() == 17) # Require the complete current equipment collection.
    print("PASS all 17 equipment definitions, upright ready poses, forward cutting planes and thrusts, one contact per attack, cooldown-safe recovery, cancellation and scaled NPC grips") # Report the complete audit.
    quit() # Finish the bounded regression.

func _check_motion(definition: EquipmentDefinition) -> void: # Advance real production tweens without depending on rendered frame timing.
    var item: MeleeEquipment = definition.held_scene.instantiate() as MeleeEquipment # Load the canonical held scene and its real model.
    assert(item != null) # Require the reusable melee runtime.
    var authored_profile: MeleeEquipment.MotionProfile = item.motion_profile # Retain the held scene's exported profile before replacing its script.
    item.set_script(MotionProbe) # Replace only contact delivery with the observing subclass.
    var probe: MotionProbe = item as MotionProbe # Retain strongly typed contact observations.
    probe.motion_profile = authored_profile # Restore the authored profile on the contact observer.
    root.add_child(probe) # Capture the authored ready transform through production initialization.
    probe._definition = definition # Supply canonical motion and cooldown metadata.
    var ready_pose: Transform3D = probe.transform # Retain authored scale, position and orientation.
    var model: Node3D = probe.get_node("Model") as Node3D # Resolve the actual visual alignment.
    assert((ready_pose.basis * model.basis).y.normalized().dot(Vector3.UP) > 0.9) # Keep every blade and shaft upright in its ready pose.
    var chop: bool = definition.category == EquipmentDefinition.Category.TOOL or "axe" in definition.tool_tags # Identify tools and axe heads.
    var stab: bool = "knife" in definition.tool_tags or definition.item_id == &"duelist_rapier" # Identify point-first attacks.
    if chop: # Audit the cutting head before any animation begins.
        assert(probe.motion_profile == MeleeEquipment.MotionProfile.CHOP) # Require a matching overhead animation.
        assert((ready_pose.basis * model.basis).x.normalized().dot(Vector3.FORWARD) > 0.9) # Face the cutting edge forward rather than sideways.
    elif stab: # Audit knife and rapier profile selection.
        assert(probe.motion_profile == MeleeEquipment.MotionProfile.STAB) # Require a matching thrust animation.
    else: # Audit the remaining sword profile selection.
        assert(probe.motion_profile == MeleeEquipment.MotionProfile.SLASH) # Require a matching cutting animation.
    probe._play_use_motion() # Start the actual shared attack implementation.
    probe._swing_tween.pause() # Advance motion explicitly for reproducible contact timing.
    for step: int in range(1000): # Sample the complete attack and recovery at bounded intervals.
        probe._swing_tween.custom_step(0.001) # Advance the production tween including its contact callback.
    assert(probe.contacts == 1) # Require exactly one contact during a complete attack.
    assert(probe.transform.is_equal_approx(ready_pose)) # Recover authored position, rotation and scale.
    if stab: # Audit the blade direction at actual contact.
        assert((probe.contact_transform.basis * model.basis).y.normalized().dot(Vector3.FORWARD) > 0.999) # Drive the knife or rapier tip along camera forward.
    elif chop: # Audit shaft extension and cutting direction at actual contact.
        var contact_basis: Basis = probe.contact_transform.basis * model.basis # Resolve the full visual orientation at contact.
        assert(contact_basis.y.normalized().dot(Vector3.FORWARD) > 0.95) # Extend the shaft into the forward stroke.
        assert(contact_basis.x.normalized().dot(Vector3.DOWN) > 0.95) # Drive the cutting head downward through contact.
        var head_name: String = "CurvedIronHead" if definition.category == EquipmentDefinition.Category.TOOL else "BevelledAxeHead" # Resolve the authored cutting-head geometry.
        var head: MeshInstance3D = model.get_node(head_name) as MeshInstance3D # Inspect the actual cutting head rather than the shaft origin.
        var mount: Transform3D = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.55), Vector3(0.12, -0.28, -0.55)) # Match the composed two-handed camera mount.
        var head_center: Vector3 = mount * probe.contact_transform * model.transform * head.transform * head.get_aabb().get_center() # Project the actual head center through every authored transform.
        assert(head_center.z < -0.05 and absf(head_center.y / head_center.z) < tan(deg_to_rad(37.5))) # Keep the cutting head within the first-person vertical view at contact.
    probe._play_use_motion() # Begin another attack to check recovery against its canonical cooldown.
    probe._swing_tween.pause() # Retain deterministic time advancement.
    probe._swing_tween.custom_step(definition.primary_cooldown) # Advance only the time allowed before another primary action.
    assert(probe.transform.is_equal_approx(ready_pose)) # Complete recovery before another attack is available.
    var contacts_before_cancel: int = probe.contacts # Snapshot contact count before an interrupted attack.
    probe._play_use_motion() # Begin a cancellable attack before contact.
    var cancelled_tween: Tween = probe._swing_tween # Retain the pending attack for a late-callback check.
    probe.on_unequipped() # Use the production cancellation path.
    cancelled_tween.custom_step(1.0) # Attempt to advance the cancelled motion beyond contact.
    assert(probe.contacts == contacts_before_cancel and probe.transform.is_equal_approx(ready_pose)) # Prevent removed weapons from hitting or leaving a stale pose.
    probe.free() # Release the held scene and model after validation.

func _check_npc_grip(definition: EquipmentDefinition) -> void: # Check real NPC mounting without importing a particular character asset.
    if definition.category != EquipmentDefinition.Category.WEAPON: # Keep tools outside armed NPC selection.
        return # Leave tool exclusion to the existing NPC combat regression.
    var held: Node3D = definition.held_scene.instantiate() as Node3D # Resolve the authored reusable visual.
    var authored: Transform3D = (held.get_node("Model") as Node3D).transform # Retain its cutting-plane rotation and proportions.
    held.free() # Release the inactive reference scene.
    for rig_scale: float in [0.01, 1.0, 100.0]: # Cover differing imported skeleton unit conventions.
        var body: Node3D = Node3D.new() # Own a synthetic grounded actor.
        root.add_child(body) # Activate world-space transforms.
        body.rotation.y = 0.6 # Exercise actor-facing composition.
        var rig: Skeleton3D = Skeleton3D.new() # Own a controllable animated hand.
        body.add_child(rig) # Match the actor-owned skeleton hierarchy.
        rig.scale = Vector3.ONE * rig_scale # Reproduce imported rig units.
        rig.add_bone("RightHand") # Resolve the same anatomical hand as production.
        rig.set_bone_rest(0, Transform3D(Basis.from_euler(Vector3(0.4, -0.7, 0.2)), Vector3(0.3, 1.0, 0.0))) # Reproduce nontrivial imported hand axes.
        var storage: LootStorage = LootStorage.new() # Own one canonical weapon for this grip fixture.
        assert(storage.try_add_item(definition.item_id, definition.display_name, definition.unit_weight, 1, InventoryCategory.Type.WEAPONS_TOOLS)) # Equip the definition through real inventory metadata.
        var equipment: NpcEquipment = NpcEquipment.new() # Exercise production visual extraction and mounting.
        body.add_child(equipment) # Install the actor-owned mounting component.
        equipment.configure(body, rig, storage) # Calibrate the idle grip and select the weapon.
        assert(equipment.weapon == definition) # Require correct canonical selection.
        assert(equipment._model.global_basis.is_equal_approx(body.global_basis * authored.basis)) # Preserve model alignment and scale while stripping imported rig scale.
        rig.set_bone_pose_rotation(0, Quaternion(Vector3.RIGHT, -0.8)) # Reproduce a rotating animated hand.
        equipment.update_pose() # Apply the changed hand pose through production mounting.
        var hand: Transform3D = rig.global_transform * rig.get_bone_global_pose(0) # Resolve the animated world-space hand.
        var grip_basis: Basis = hand.basis.orthonormalized() * equipment._grip_basis # Resolve the calibrated unit-scale grip.
        var expected: Transform3D = Transform3D(grip_basis, hand.origin + grip_basis.y * 0.08) * authored # Compose expected authored model placement.
        assert(equipment._model.global_transform.is_equal_approx(expected)) # Retain cutting-plane correction and proportions during animation.
        body.free() # Release the complete synthetic actor and passive weapon.

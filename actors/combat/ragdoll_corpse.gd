extends RigidBody3D # Retains a simple-body fallback while articulated corpses use a stationary container.
class_name RagdollCorpse # Owns ragdoll activation, interaction and world-origin translation.

const RIG_BUILDER: Script = preload("res://actors/combat/humanoid_ragdoll.gd") # Separates anatomical collider construction from corpse behaviour.
const GRAB_DISTANCE: float = 3.2 # Bounds corpse interaction from the player's camera.
const PULL_STRENGTH: float = 18.0 # Controls the spring used to pull a grabbed body part.
var _held_by: FirstPersonPlayer # Tracks the player currently pulling this corpse.
var _held_bone: PhysicalBone3D # Pulls the selected limb while leaving the rest of the body loose.
var _simulator: PhysicalBoneSimulator3D # Owns the physical skeleton when the visual has a supported rig.
var _bones: Array[PhysicalBone3D] = [] # Caches substantial body parts without repeated scene searches.
var _terrain: InfiniteTerrain # Reuses the corpse owner's terrain for occupied-water queries.
var _meshes: Array[MeshInstance3D] = [] # Retains skinned meshes whose bounds must follow the displaced bones.
var _bounds_time: float = 0.0 # Limits visibility-bound updates independently of physics simulation.

func _ready() -> void: # Starts simulation after the NPC has transferred its current visual pose.
    _start_full_ragdoll.call_deferred() # Avoids building physics objects during damage collision callbacks.

func _start_full_ragdoll() -> void: # Hands the imported skeleton to connected physical bones.
    if is_queued_for_deletion() or is_instance_valid(_simulator): # Rejects removed corpses and duplicate activation.
        return # Preserves the existing simulation.
    var skeletons: Array[Node] = find_children("*", "Skeleton3D", true, false) # Finds rigs by type regardless of their imported node name.
    if skeletons.is_empty(): # Retains ordinary rigid-body behaviour for visuals without a skeleton.
        return # Leaves the existing fallback collider active.
    var skeleton: Skeleton3D = skeletons[0] as Skeleton3D # Uses the character's imported skinning skeleton.
    for mesh_node: Node in find_children("*", "MeshInstance3D", true, false): # Caches the imported visual's bounded mesh set once.
        _meshes.append(mesh_node as MeshInstance3D) # Allows culling bounds to follow a corpse dragged away from its original pose.
    var initial_velocity: Vector3 = linear_velocity # Captures the actor's movement before disabling the container body.
    var initial_spin: Vector3 = angular_velocity # Captures the gentle collapse bias supplied by the NPC.
    var loot_target: Node3D = get_meta("loot_target", null) as Node3D # Resolves the existing inventory owner.
    _simulator = RIG_BUILDER.build(skeleton, loot_target) # Creates connected colliders in the current death pose.
    for child: Node in _simulator.get_children(): # Caches the small completed physical skeleton.
        if child is PhysicalBone3D: # Ignores any future non-body simulator helpers.
            _bones.append(child as PhysicalBone3D) # Retains typed access to each simulated body.
    if _bones.is_empty(): # Keeps unsupported rigs from becoming frozen invisible physics containers.
        _simulator.queue_free() # Releases the unused modifier.
        _simulator = null # Marks the simple-body fallback as authoritative.
        freeze = false # Allows the fallback corpse to fall.
        return # Avoids disabling its only collider.
    freeze = true # Keeps the scene container from competing with the physical bones.
    collision_layer = 0 # Removes the enclosing capsule from actor and loot collisions.
    collision_mask = 0 # Prevents the enclosing capsule from holding the limbs upright.
    _simulator.physical_bones_start_simulation() # Activates the actual children registered with this simulator.
    RIG_BUILDER.connect_joints(_simulator) # Anchors joints in the actual death pose after the simulator refreshes its cached transforms.
    for bone: PhysicalBone3D in _bones: # Transfers movement only after every connected body is simulating.
        bone.linear_velocity = initial_velocity # Preserves walking, falling and hit momentum across death.
        bone.angular_velocity = initial_spin # Breaks perfectly balanced standing poses into a natural collapse.

func set_terrain(terrain: InfiniteTerrain) -> void: # Supplies water context without requiring a player lookup for every limb.
    _terrain = terrain # Retains the actor's existing world service.

func get_body_position() -> Vector3: # Exposes the moving corpse location for loot distance and streaming persistence.
    return _bones[0].global_position if not _bones.is_empty() else global_position # Follows the pelvis instead of the stationary container.

func shift_origin(offset: Vector3) -> void: # Rebases top-level physics bodies together with the imported visual.
    global_position += offset # Moves the skeleton's coordinate frame with the terrain origin.
    for bone: PhysicalBone3D in _bones: # Physical bones become top-level while simulating and require explicit translation.
        bone.global_position += offset # Preserves the entire pose and all velocities across a world-origin shift.

func stop_ragdoll() -> void: # Releases the modifier before an NPC reclaims its visual during revival.
    _held_by = null # Ends any current drag interaction.
    _held_bone = null # Releases the selected limb.
    if is_instance_valid(_simulator): # Stops only a built articulated rig.
        _simulator.physical_bones_stop_simulation() # Returns skeletal ownership to animation.
        _simulator.get_parent().remove_child(_simulator) # Removes the modifier before reparenting the visual.
        _simulator.queue_free() # Releases physical bodies outside the current callback.
    _simulator = null # Clears the modifier reference.
    _bones.clear() # Drops references to released physics bodies.

func _unhandled_input(event: InputEvent) -> void: # Selects the actual visible body part under the interaction ray.
    if event.is_action_released("Interact") and _held_by != null: # Ends an existing grab on button release.
        _held_by = null # Releases player ownership.
        _held_bone = null # Lets the selected body part continue falling.
        return # Leaves the container frozen for articulated corpses.
    if not event.is_action_pressed("Interact") or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: # Restricts grabbing to active gameplay input.
        return # Leaves menus and unrelated actions untouched.
    var player: FirstPersonPlayer = get_tree().get_first_node_in_group("player") as FirstPersonPlayer # Resolves the interacting player only on demand.
    if player == null or not player.is_physics_processing(): # Rejects unavailable or menu-disabled actors.
        return # Leaves simulation unchanged.
    var camera: Camera3D = player.get_view_camera() # Reads the actual aiming camera.
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * GRAB_DISTANCE) # Tests the aimed limb within reach.
    query.exclude = [player.get_rid()] # Prevents the player's capsule from blocking its own ray.
    var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query) # Honors walls and nearer objects.
    if hit.is_empty(): # Requires contact with an actual corpse collider.
        return # Avoids grabbing through empty space.
    var bone: PhysicalBone3D = hit.collider as PhysicalBone3D # Resolves an articulated body part when present.
    if hit.collider != self and (bone == null or not _bones.has(bone)): # Allows only this corpse to claim the hit.
        return # Leaves another object to handle its interaction.
    _held_by = player # Begins a spring-based pull toward the camera.
    _held_bone = bone # Retains the selected body without freezing its connected neighbours.
    get_viewport().set_input_as_handled() # Prevents another corpse from claiming the same action.

func _physics_process(delta: float) -> void: # Updates interaction and water without moving a frozen skeleton container.
    _bounds_time -= delta # Advances the low-frequency visibility maintenance cadence.
    if not _bones.is_empty() and _bounds_time <= 0.0: # Refreshes bounds only for articulated corpses on the scheduled frame.
        _bounds_time = 0.25 # Restarts the bounded maintenance interval.
        _update_mesh_bounds() # Keeps fallen or dragged limbs visible outside the old standing box.
    if is_instance_valid(_held_by): # Keeps dragging while the player and gameplay input remain available.
        if not Input.is_action_pressed("Interact") or not _held_by.is_physics_processing() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: # Releases stale grabs after menus or focus changes.
            _held_by = null # Restores ordinary passive physics.
            _held_bone = null # Releases the selected limb.
        else: # Applies a damped spring rather than teleporting the whole character.
            var target: Vector3 = _held_by.get_view_camera().global_position - _held_by.get_view_camera().global_basis.z * 2.0 # Chooses a nearby point ahead of the view.
            var body: PhysicsBody3D = _held_bone if is_instance_valid(_held_bone) else self # Supports both articulated and simple-body corpses.
            var speed: Vector3 = _held_bone.linear_velocity if is_instance_valid(_held_bone) else linear_velocity # Measures current body movement for spring damping.
            var body_mass: float = _held_bone.mass if is_instance_valid(_held_bone) else mass # Scales the pull consistently across different body parts.
            var force: Vector3 = ((target - body.global_position) * PULL_STRENGTH - speed * 5.0).limit_length(80.0) * body_mass # Bounds the pull to avoid explosive joint impulses.
            PhysicsServer3D.body_apply_central_force(body.get_rid(), force) # Pulls the selected body while joints let the rest dangle.
    if not is_instance_valid(_terrain): # Supports standalone fallback bodies that were not configured by a villager.
        var player: FirstPersonPlayer = get_tree().get_first_node_in_group("player") as FirstPersonPlayer # Resolves the existing terrain owner when available.
        if player != null: # Avoids accessing a missing player during standalone physics tests.
            _terrain = player.get("_terrain") as InfiniteTerrain # Caches the world service for later frames.
    if not is_instance_valid(_terrain): # Allows interior ragdolls to simulate without overworld water services.
        return # Leaves gravity and contacts entirely with the physics engine.
    if _bones.is_empty(): # Preserves water behaviour for the simple-body fallback.
        _float_fallback(delta) # Samples water at the fallback body's actual location.
        return # Avoids applying articulated forces to an absent skeleton.
    for bone: PhysicalBone3D in _bones: # Samples each substantial body part at its live physics position.
        var world: Vector3 = _terrain.local_to_world_position(bone.global_position) # Converts floating-origin coordinates for the water query.
        var water: Dictionary = _terrain.get_water_sample_at(Vector2(world.x, world.z)) # Resolves the occupied surface and planned flow.
        if not bool(water.present) or world.y > float(water.surface_height): # Leaves airborne limbs under ordinary gravity.
            continue # Avoids floating bodies above a lake.
        var flow: Vector2 = Vector2(water.flow) * 0.45 # Follows the existing river-current convention.
        var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity")) # Matches the world's actual gravity strength.
        var lift: float = gravity * (1.0 + minf(float(water.surface_height) - world.y, 1.0)) - bone.linear_velocity.y * 4.0 # Supports immersed bodies with depth-dependent buoyancy and vertical drag.
        var force: Vector3 = Vector3(flow.x - bone.linear_velocity.x, lift, flow.y - bone.linear_velocity.z) * bone.mass # Applies water forces to limbs rather than the frozen container.
        PhysicsServer3D.body_apply_central_force(bone.get_rid(), force) # Lets joints transmit the buoyancy through the corpse.

func _update_mesh_bounds() -> void: # Tracks the moving physics skeleton without teleporting its stationary scene container.
    var bounds: AABB = AABB(_bones[0].global_position, Vector3.ZERO) # Starts a world-space box around the pelvis.
    for bone: PhysicalBone3D in _bones: # Encloses the complete bounded body selection.
        bounds = bounds.expand(bone.global_position) # Includes displaced hands, feet and the head.
    bounds = bounds.grow(1.0) # Covers collider extents, clothing and movement between scheduled updates.
    for mesh: MeshInstance3D in _meshes: # Updates each imported skin's local visibility box.
        mesh.custom_aabb = mesh.global_transform.affine_inverse() * bounds # Converts world bounds into the mesh's imported coordinate space.

func _float_fallback(delta: float) -> void: # Keeps unrigged corpse water behaviour compatible with existing consumers.
    var world: Vector3 = _terrain.local_to_world_position(global_position) # Locates the fallback in absolute terrain coordinates.
    var water: Dictionary = _terrain.get_water_sample_at(Vector2(world.x, world.z)) # Reads actual water occupancy and current.
    if bool(water.present) and world.y <= float(water.surface_height): # Applies floating only after immersion.
        freeze = false # Allows the fallback body to respond to the current.
        linear_velocity.y = maxf(linear_velocity.y, 0.0) # Stops further downward movement after immersion.
        var current: Vector2 = Vector2(water.flow) * 0.45 # Keeps lakes calm while following river flow.
        linear_velocity.x = lerpf(linear_velocity.x, current.x, delta) # Smooths movement toward the current.
        linear_velocity.z = lerpf(linear_velocity.z, current.y, delta) # Applies the matching horizontal current component.

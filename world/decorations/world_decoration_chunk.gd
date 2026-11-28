extends StaticBody3D # Streams one chunk of faceted trees and boulders with distance LOD and low-overhead nearby collision.
class_name WorldDecorationChunk # Makes decoration chunks available to the independent decoration streamer.

var _candidates: Array[WorldDecorationPlacement] = [] # Retains terrain-valid placements independently of current roads.
var _candidate_visibility: PackedByteArray = PackedByteArray() # Tracks road-dependent membership without resampling placements.
var _world_origin: Vector2 = Vector2.ZERO # Anchors retained candidates to absolute road space.
var _paths_changed: bool = false # Tracks whether candidate filtering changed visible membership.
var _placements: Array[WorldDecorationPlacement] = [] # Retains deterministic object transforms for visual LOD rebuilding and nearby collision.
var _mesh_library: WorldDecorationMeshLibrary # Supplies shared non-cubic meshes and reusable primitive collision resources.
var _visual_batches: DecorationVisualBatches # Retains tree buffers and bounded lazy rock alternatives for this chunk.
var _collision_shape_owners: Array[int] = [] # Stores shape-owner IDs instead of allocating one CollisionShape3D node per dense object.
var _lod_level: int = -1 # Stores the active visual detail tier and forces initial visual construction.
var _collision_ready: bool = false
var _collision_work: Array[WorldDecorationPlacement] = []
var _prepared_collisions: Dictionary[int, bool] = {}
var _collision_player: WeakRef
var _deferred_boulders: Dictionary[int, Dictionary] = {}
var _boulder_shapes: Dictionary[int, ConvexPolygonShape3D] = {}
var _retry_elapsed: float = 0.0
var _collision_active: bool = false # Tracks whether physical interaction is currently installed.

func configure(placements: Array[WorldDecorationPlacement], mesh_library: WorldDecorationMeshLibrary, lod_level: int, world_origin: Vector2 = Vector2.ZERO, road_query: Callable = Callable()) -> void: # Stores generated placements and creates draw-batched visuals at the requested detail tier.
    set_physics_process(false)
    _candidates = placements # Retain expensive terrain and density results across road updates.
    _world_origin = world_origin # Preserve absolute coordinates through scene rebasing.
    _candidate_visibility.resize(placements.size()) # Allocate compact retained membership.
    _candidate_visibility.fill(1) # Begin with every candidate eligible for scenery.
    if road_query.is_valid(): # Apply already completed roads during initial installation.
        var area: Rect2 = Rect2(world_origin, Vector2.ONE * TerrainConfiguration.CHUNK_SIZE) # Cover every candidate owned by this chunk.
        for index: int in range(_candidates.size()): refresh_path_candidate(index, area, road_query) # Filter current road geometry without terrain regeneration.
    _placements = _visible_placements() # Select the initial visible and physical membership.
    _paths_changed = false # Mark initial filtering as consumed before creating visuals.
    _mesh_library = mesh_library # Retains shared resource access without duplicating geometry or primitive shapes per chunk.
    _lod_level = clampi(lod_level, WorldDecorationMeshLibrary.LOD_NEAR, WorldDecorationMeshLibrary.LOD_HIDDEN) # Stores a valid initial distance tier.
    _visual_batches = DecorationVisualBatches.new(self, _mesh_library) # Compose retained rendering separately from chunk physics.
    _visual_batches.set_placements(_placements, _lod_level) # Install initial grouped membership once.

func get_lod_level() -> int: # Reports installed detail without exposing mutable rendering state.
    return _lod_level # Let the streamer skip unchanged queued tiers.

func set_lod_level(lod_level: int) -> void: # Reuses stable draw batches when this chunk enters another distance tier.
    var next_lod: int = clampi(lod_level, WorldDecorationMeshLibrary.LOD_NEAR, WorldDecorationMeshLibrary.LOD_HIDDEN) # Restricts the requested level to authored tiers or hidden.
    if next_lod == _lod_level: # Detects a chunk that remains inside the same distance band.
        return # Avoids reallocating MultiMesh buffers unnecessarily.
    if WorldVisualTransition.instance != null: WorldVisualTransition.instance.retain_lod_visuals(self)
    _lod_level = next_lod # Store the newly requested distance tier.
    _visual_batches.set_lod(_lod_level) # Swap tree meshes and activate retained authored rock alternatives.
    if WorldVisualTransition.instance != null: WorldVisualTransition.instance.reveal_lod_visuals(self)

func set_collision_active(enabled: bool) -> void: # Creates or releases decoration collision according to player distance.
    if enabled == _collision_active and (not enabled or _collision_ready): # Avoids rebuilding collision when the requested state has not changed.
        return # Leaves the current state untouched.
    _collision_active = enabled # Stores the newly requested nearby collision state.
    if _collision_active: # Checks whether physical interaction must now be installed.
        _create_collisions() # Adds shared primitive shapes directly to this body without child-node overhead.
        return # Stops after activating collision.
    _clear_collisions() # Removes every object shape owner while retaining distant visuals.

func begin_collision_install() -> void:
    if _collision_active and _collision_ready: return
    _collision_active = true
    _collision_work = _placements.duplicate()
    _collision_work.reverse()

func install_collision_batch(limit: int) -> bool:
    var count: int = 0
    while not _collision_work.is_empty() and count < limit:
        var placement: WorldDecorationPlacement = _collision_work.pop_back()
        if _placements.has(placement) and not _prepared_collisions.has(placement.get_instance_id()):
            _add_placement_collision(placement)
        count += 1
    _collision_ready = _collision_work.is_empty()
    return _collision_ready

func _create_collisions() -> void:
    if _mesh_library == null: return
    begin_collision_install()
    install_collision_batch(_placements.size())

func _clear_collisions() -> void:
    _collision_ready = false
    _collision_work.clear()
    _prepared_collisions.clear() # Removes all nearby object collision while preserving batched visuals.
    for owner_id: int in _collision_shape_owners: # Visits every currently active tree or rock shape owner.
        remove_shape_owner(owner_id) # Removes its shapes and transform from the physics body immediately.
    _deferred_boulders.clear()
    set_physics_process(false)
    _collision_shape_owners.clear() # Resets the active set for future re-entry into the collision radius.

func candidate_count() -> int: # Expose retained filtering work without mutable placement access.
    return _candidates.size() # Report bounded candidate work for the streamer.

func refresh_path_candidate(index: int, area: Rect2, query: Callable) -> void: # Update one candidate only inside a coalesced road neighborhood.
    var placement: WorldDecorationPlacement = _candidates[index] # Retrieve immutable procedural placement data.
    var position: Vector2 = _world_origin + Vector2(placement.transform.origin.x, placement.transform.origin.z) # Resolve absolute road space independently of scene rebasing.
    if not area.has_point(position): return # Skip unaffected world positions.
    var limit: float = WorldDecorationSampler.TREE_PATH_CLEAR_THRESHOLD if placement.kind == WorldDecorationPlacement.Kind.TREE else WorldDecorationSampler.BOULDER_PATH_CLEAR_THRESHOLD # Preserve each family's original road clearance.
    var enabled: int = int(float(query.call(position)) <= limit) # Determine current road-dependent membership.
    if enabled == _candidate_visibility[index]: return # Avoid rebuilding unchanged scenery.
    _candidate_visibility[index] = enabled # Retain the new road state.
    _paths_changed = true # Request one visual and physical membership update.

func paths_need_commit() -> bool: # Let the streamer avoid engine operations for unchanged road masks.
    return _paths_changed # Report pending visible membership changes.

func _visible_placements() -> Array[WorldDecorationPlacement]: # Derive submitted membership from stable candidates.
    var visible_placements: Array[WorldDecorationPlacement] = [] # Preserve deterministic accepted order.
    for index: int in range(_candidates.size()): # Visit candidates without terrain or density queries.
        if _candidate_visibility[index] != 0: visible_placements.append(_candidates[index]) # Retain only currently road-safe objects.
    return visible_placements # Return matching rendering and collision membership.

func commit_path_visibility() -> void: # Install changed road membership without replacing the chunk or procedural sampling.
    if not _paths_changed: return # Avoid unchanged engine work.
    _placements = _visible_placements() # Keep stable transforms for the surviving scenery.
    _visual_batches.set_placements(_placements, _lod_level) # Update changed group membership while preserving existing nodes and buffers.
    if _collision_active: # Keep physical membership synchronized with road-cleared visuals.
        var retained: Dictionary[int, bool] = {} # Index surviving placements without repeated array searches.
        for placement: WorldDecorationPlacement in _placements: retained[placement.get_instance_id()] = true # Mark surviving collider owners.
        for identity: int in _deferred_boulders.keys():
            if not retained.has(identity): _deferred_boulders.erase(identity)
        for owner_id: int in _collision_shape_owners.duplicate(): # Visit current shape owners without mutating the iterator.
            var placement: WorldDecorationPlacement = shape_owner_get_owner(owner_id) as WorldDecorationPlacement # Recover the stable candidate owning this shape.
            if retained.has(placement.get_instance_id()): continue # Preserve collision resources for unaffected scenery.
            remove_shape_owner(owner_id) # Remove only road-obstructing physical shapes.
            _collision_shape_owners.erase(owner_id) # Keep owner tracking aligned with installed physics.
        var installed: Dictionary[int, bool] = {} # Identify placements that already retain physical shapes.
        for owner_id: int in _collision_shape_owners: installed[shape_owner_get_owner(owner_id).get_instance_id()] = true # Index surviving physical ownership.
        for placement: WorldDecorationPlacement in _placements: # Restore candidates if a changed road mask admits them again.
            if not installed.has(placement.get_instance_id()): _add_placement_collision(placement) # Install only newly admitted collider owners.
    if _deferred_boulders.is_empty(): set_physics_process(false)
    _paths_changed = false # Mark road membership as installed.

func _add_placement_collision(placement: WorldDecorationPlacement) -> void:
    _prepared_collisions[placement.get_instance_id()] = true # Installs physical interaction for one newly visible candidate.
    if placement.kind == WorldDecorationPlacement.Kind.TREE: # Use the shared tree collision parts.
        for part: Dictionary in _mesh_library.get_tree_collision_parts(placement.variant): # Visit authored primitive parts.
            var owner_id: int = create_shape_owner(placement) # Bind each part to its retained placement.
            shape_owner_add_shape(owner_id, part["shape"]) # Reuse authored shared shape resources.
            shape_owner_set_transform(owner_id, placement.transform * part["transform"]) # Match the existing visual transform.
            _collision_shape_owners.append(owner_id) # Retain the installed physical owner.
    else:
        var identity: int = placement.get_instance_id()
        if not _boulder_shapes.has(identity):
            _boulder_shapes[identity] = _mesh_library.create_boulder_collision_shape(placement.variant, placement.transform.basis)
        var shape: ConvexPolygonShape3D = _boulder_shapes[identity]
        var collider_transform := Transform3D(Basis.IDENTITY, placement.transform.origin)
        if _boulder_overlaps_player(shape, collider_transform):
            _deferred_boulders[identity] = {"placement": placement, "shape": shape, "transform": collider_transform}
            set_physics_process(true)
            return
        _deferred_boulders.erase(identity)
        var owner_id: int = create_shape_owner(placement) # Bind collision to the retained rock candidate.
        shape_owner_add_shape(owner_id, shape)
        # Scale and tilt are baked into the convex vertices, never a sphere transform.
        shape_owner_set_transform(owner_id, collider_transform)
        _collision_shape_owners.append(owner_id) # Retain the installed physical owner.

func set_collision_player(player: Node3D) -> void:
    _collision_player = weakref(player) if player != null else null

func _boulder_overlaps_player(shape: ConvexPolygonShape3D, local_transform: Transform3D) -> bool:
    var player: Node3D = _collision_player.get_ref() if _collision_player != null else null
    if player == null: return false
    var collider := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
    if collider == null or not collider.shape is CapsuleShape3D: return false
    var capsule: CapsuleShape3D = collider.shape
    var extent := Vector3(capsule.radius, capsule.height * 0.5, capsule.radius)
    var player_bounds: AABB = collider.global_transform * AABB(-extent, extent * 2.0)
    var points: PackedVector3Array = shape.points
    var bounds := AABB(points[0], Vector3.ZERO)
    for point: Vector3 in points: bounds = bounds.expand(point)
    var rock_bounds: AABB = (global_transform * local_transform) * bounds
    # Conservative bounds let a player walk out before solid collision appears.
    return rock_bounds.grow(0.10).intersects(player_bounds)

func _physics_process(delta: float) -> void:
    _retry_elapsed += delta
    if _retry_elapsed < 0.1: return
    _retry_elapsed = 0.0
    for identity: int in _deferred_boulders.keys():
        var entry: Dictionary = _deferred_boulders[identity]
        if not _placements.has(entry.placement):
            _deferred_boulders.erase(identity)
            continue
        if not _boulder_overlaps_player(entry.shape, entry.transform):
            _deferred_boulders.erase(identity)
            _add_placement_collision(entry.placement)
    if _deferred_boulders.is_empty(): set_physics_process(false)

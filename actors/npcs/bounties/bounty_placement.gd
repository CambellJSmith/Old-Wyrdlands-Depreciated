extends RefCounted # Select bounded local reports and verify loaded encounter collision separately.
class_name BountyPlacement # Keep geography sampling out of dialogue presentation and monster behavior.

var _terrain: InfiniteTerrain # Resolve authoritative absolute terrain and floating-origin conversion.
var _ground: CampSampler # Match actual rendered terrain triangles rather than raw noise height.
var _capsule: CapsuleShape3D = CapsuleShape3D.new() # Reuse native standing-monster clearance.
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new() # Reuse one bounded initial spawn overlap query.

func _init(terrain: InfiniteTerrain) -> void: # Prepare native placement resources for the active game.
    _terrain = terrain # Retain the existing terrain owner.
    _ground = CampSampler.for_terrain(terrain) # Reuse exact triangle interpolation for safe grounding.
    _capsule.radius = 0.35 # Reserve a conservative horizontal monster footprint.
    _capsule.height = 1.7 # Reserve ordinary native actor headroom.
    _query.shape = _capsule # Reuse the immutable clearance shape.
    _query.collision_mask = 1 | 2 | 4 # Respect scenery, the player and other actors.

func propose(origin: Vector2, identity: String) -> Vector3: # Find one reproducible nearby dry report without revealing or generating its map terrain.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Separate quest placement from ordinary NPC and loot random streams.
    rng.seed = hash("bounty-site:%s:%d" % [identity, TerrainHeightSampler.WORLD_SEED]) # Preserve quoted geography across reloads and refusals.
    for attempt: int in range(32): # Bound geography checks to one short deliberate dialogue request.
        var point: Vector2 = origin + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(250.0, 600.0) # Keep the reported monster local while outside immediate conversation range.
        if not _safe(point): continue # Avoid water, lava and unsuitable walking slopes.
        return Vector3(point.x, _ground.ground_height(point) + 0.04, point.y) # Retain an absolute grounded report for maps and later encounters.
    return Vector3(INF, INF, INF) # Leave unsafe reports unavailable rather than inventing an unreachable target.

func _safe(point: Vector2) -> bool: # Verify bounded dry footing around a proposed encounter point.
    var height: float = _ground.ground_height(point) # Resolve the actual local ground triangle.
    for offset: Vector2 in [Vector2.ZERO, Vector2(2.0, 0.0), Vector2(-2.0, 0.0), Vector2(0.0, 2.0), Vector2(0.0, -2.0)]: # Check a small standing and approach neighborhood.
        var sample: Vector2 = point + offset # Resolve the next actual ground probe.
        if _terrain.has_water_at(sample) or BiomeProfile.is_lava(sample) or absf(_ground.ground_height(sample) - height) > 0.5: return false # Reject dangerous terrain and steep local footing.
    return is_finite(height) # Require usable grounded coordinates.

func spawn_point(report: Vector3, player: FirstPersonPlayer) -> Vector3: # Materialize only after real collision has streamed beneath the reached marker.
    var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state # Query the actual current exterior collision space.
    for attempt: int in range(9): # Bound clear-footing retries around the reported site.
        var offset: Vector2 = Vector2.ZERO if attempt == 0 else Vector2.RIGHT.rotated(float(attempt - 1) * TAU / 8.0) * 8.0 # Keep obstruction detours within the marked encounter neighborhood.
        var point: Vector2 = Vector2(report.x, report.z) + offset # Resolve this nearby absolute spawn candidate.
        if not _safe(point): continue # Revalidate current terrain suitability before allocating a monster.
        var actual: Vector3 = _terrain.world_to_local_position(Vector3(point.x, _ground.ground_height(point) + 0.04, point.y)) # Convert only validated absolute coordinates into native scene space.
        var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(actual + Vector3.UP * 2.0, actual - Vector3.UP * 2.0, 1) # Require loaded real ground beneath the actor.
        var hit: Dictionary = space.intersect_ray(ray) # Reject unloaded terrain, overhead roofs and invalid support.
        if hit.is_empty() or absf((hit.position as Vector3).y - actual.y + 0.04) > 0.2 or (hit.normal as Vector3).y < 0.7: continue # Match actual collision to the sampled dry footing.
        _query.transform = Transform3D(Basis.IDENTITY, actual + Vector3.UP * 0.88) # Place the standing clearance volume above the physical floor.
        if not space.intersect_shape(_query, 1).is_empty(): continue # Keep the player, scenery and other actors outside the new monster's initial body.
        return _terrain.local_to_world_position(actual) # Return only collision-backed absolute actor placement.
    return Vector3(INF, INF, INF) # Retry later after streaming or an obstruction clears.

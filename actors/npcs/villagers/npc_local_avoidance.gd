extends RefCounted
class_name NpcLocalAvoidance

const INTERVAL: float = 0.12
const HORIZON: float = 1.1
const CLEARANCE: float = 0.64 # Two 0.24-metre capsules plus personal space.
const MAX_NEIGHBOURS: int = 8
const ANGLES: Array[float] = [0.0,0.35,0.65,1.05,1.45]
var intent := Vector2.ZERO
var _elapsed := INTERVAL
var _angle := 0.0
var _heading := Vector2.ZERO
var _scale := 1.0
var _side := 1.0
var _peer: WeakRef
var _clear_time := 0.0
var _yield_time := 0.0
var _probe: CapsuleShape3D

func reset() -> void:
    intent = Vector2.ZERO
    _elapsed = INTERVAL
    _angle = 0.0
    _heading = Vector2.ZERO
    _scale = 1.0
    _peer = null
    _clear_time = 0.0
    _yield_time = 0.0

func steer(actor: Villager, desired: Vector2, delta: float, allowed: Callable) -> Vector2:
    intent = desired
    if desired.length_squared() < 0.001:
        _elapsed = INTERVAL
        return Vector2.ZERO
    _elapsed += delta
    if _elapsed < INTERVAL:
        if _angle == 0.0 and _scale == 1.0: return desired
        return _heading*desired.length()*_scale # Retain the checked direction through a waypoint turn.
    var elapsed := _elapsed
    _elapsed = 0.0
    var speed := desired.length()
    var forward := desired/speed
    var neighbours: Array[Villager] = []
    for other in NearbyActorIndex.nearby(actor.get_tree(),actor.global_position,clampf(speed*HORIZON+2.0,3.0,6.0)):
        if not other is Villager or other == actor or other.collision_layer & 4 == 0: continue
        if not other.is_physics_processing() or other.health == null or other.health.is_dead(): continue
        if other.get_social_space() != actor.get_social_space() or absf(other.global_position.y-actor.global_position.y)>1.4: continue
        neighbours.append(other)
    neighbours.sort_custom(func(a,b): return actor.global_position.distance_squared_to(a.global_position)<actor.global_position.distance_squared_to(b.global_position))
    if neighbours.size()>MAX_NEIGHBOURS: neighbours.resize(MAX_NEIGHBOURS)
    var blocker: Villager
    for other in neighbours:
        var offset := Vector2(other.global_position.x-actor.global_position.x,other.global_position.z-actor.global_position.z)
        if offset.dot(forward) < -0.4 and other._local_avoidance.intent.normalized().dot(forward) > 0.7: continue # Let the overtaking follower choose its lane.
        if _collision(actor,desired,other): blocker = other; break
    if blocker == null:
        _clear_time += elapsed
        _yield_time = 0.0
        # Return toward the route as soon as the forward corridor is clear.
        # Retain passing preference briefly so adjacent travellers do not zigzag.
        if _clear_time > 0.8: _peer = null
        _angle = 0.0
        _heading = forward
        _scale = 1.0
        return desired
    _clear_time = 0.0
    var previous: Villager = _peer.get_ref() if _peer != null else null
    if previous != blocker:
        _peer = weakref(blocker)
        _side = 1.0 # Everyone initially passes on their own right.
        _yield_time = 0.0
    # Opposing travellers agree on the priority actor's passing preference,
    # including when its right side is obstructed by a wall or bank.
    var opposing := blocker._local_avoidance.intent.dot(desired) < 0.0
    var lower_priority := actor.get_instance_id() > blocker.get_instance_id()
    var committed_peer: bool = blocker._local_avoidance._peer != null and blocker._local_avoidance._peer.get_ref() == actor
    if opposing and lower_priority and committed_peer: _side = blocker._local_avoidance._side
    var options: Array[Dictionary] = []
    for scale_value: float in [1.0,0.45]:
        for side_value: float in [_side,-_side]:
            if opposing and lower_priority and committed_peer and side_value != _side: continue
            for angle_value in ANGLES:
                if angle_value == 0.0 and side_value != _side: continue
                var angle := angle_value*side_value
                var candidate := desired.rotated(angle)*scale_value
                var safe := true
                for other in neighbours:
                    if _collision(actor,candidate,other): safe = false; break
                if not safe: continue
                var score := candidate.dot(forward)-absf(angle)*0.18
                if side_value != _side: score -= speed*0.4
                options.append({"velocity":candidate,"angle":angle,"scale":scale_value,"side":side_value,"score":score})
    options.sort_custom(func(a,b): return a.score>b.score)
    for option in options:
        if not _safe_step(actor,option.velocity,allowed): continue
        _angle = option.angle
        _heading = option.velocity.normalized()
        _scale = option.scale
        _side = option.side
        _yield_time = 0.0
        return option.velocity
    # A narrow pinch may have no passing lane. One stable priority actor holds;
    # the other backs toward open ground without reversing its journey/waypoint.
    _yield_time += elapsed
    if lower_priority and _yield_time >= 0.35:
        var retreat := -forward*minf(speed,1.2)
        var safe := _safe_step(actor,retreat,allowed)
        for other in neighbours:
            if _collision(actor,retreat,other): safe = false; break
        if safe:
            _angle = PI
            _heading = -forward
            _scale = minf(speed,1.2)/speed
            return retreat
    _angle = 0.0
    _scale = 0.0
    return Vector2.ZERO

func _collision(actor: Villager, candidate: Vector2, other: Villager) -> bool:
    var offset := Vector2(other.global_position.x-actor.global_position.x,other.global_position.z-actor.global_position.z)
    var other_velocity := Vector2(other.velocity.x,other.velocity.z)
    var relative := candidate-other_velocity
    if offset.length_squared() < CLEARANCE*CLEARANCE and offset.dot(relative) <= 0.0: return false # Allow existing close pairs to separate.
    var time := clampf(offset.dot(relative)/maxf(relative.length_squared(),0.001),0.0,HORIZON)
    return (offset-relative*time).length_squared() < CLEARANCE*CLEARANCE

func _safe_step(actor: Villager, candidate: Vector2, allowed: Callable) -> bool:
    var distance := clampf(candidate.length()*0.45,0.65,1.25)
    var movement := Vector3(candidate.x,0,candidate.y).normalized()*distance
    var start := actor._to_world(actor.global_position)
    var start_ground := actor._ground_height(Vector2(start.x,start.z))
    var end_ground := start_ground
    # Check the whole short step, including its end, against water, cliffs,
    # bridge decks and the caller's existing walkable-space rules.
    for fraction: float in [0.5,1.0]:
        var world := actor._to_world(actor.global_position+movement*fraction)
        if not allowed.call(Vector2(world.x,world.z)): return false
        end_ground = actor._ground_height(Vector2(world.x,world.z))
    movement.y = end_ground-start_ground # Follow valid ramps rather than sweeping horizontally into their floor.
    if _probe == null:
        _probe = CapsuleShape3D.new()
        _probe.radius = 0.24 # Match the real capsule so a wall contact is not a starting overlap in cast_motion.
        _probe.height = 1.5
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = _probe
    query.transform = Transform3D(Basis.IDENTITY,actor.global_position+Vector3.UP*0.9)
    query.motion = movement
    query.collision_mask = 1
    query.exclude = [actor.get_rid()]
    var sweep := actor.get_world_3d().direct_space_state.cast_motion(query)
    return sweep.size() == 2 and sweep[0] >= 0.99

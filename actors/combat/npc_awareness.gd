extends RefCounted
class_name NpcAwareness

var forced_alert: bool = false
var suspicion: float = 0.0
var search_remaining: float = 0.0
var player: FirstPersonPlayer
var _last_position: Vector3
var _terrain: InfiniteTerrain
var _heard_id: int = -1
var _lost_sight: float = 0.0

func tick(delta: float) -> void:
    suspicion = maxf(0.0, suspicion - delta * 0.12)
    search_remaining = maxf(0.0, search_remaining - delta)

func remember(body: FirstPersonPlayer) -> void:
    player = body
    _terrain = body._terrain
    _last_position = _terrain.local_to_world_position(body.global_position) if _terrain != null else body.global_position
    search_remaining = 7.0

func search_position() -> Vector3:
    return _terrain.world_to_local_position(_last_position) if is_instance_valid(_terrain) else _last_position

func observe(combat: NpcCombat, body: FirstPersonPlayer, delta: float) -> bool:
    player = body
    if forced_alert:
        forced_alert = false
        remember(body)
        suspicion = 1.0
        return true
    var distance: float = combat.actor.global_position.distance_to(body.global_position)
    var clear: bool = combat.line_of_sight_to(body)
    var direction: Vector3 = body.global_position - combat.actor.global_position
    direction.y = 0.0
    var in_front: bool = direction.is_zero_approx() or combat.actor.global_basis.z.dot(direction.normalized()) > 0.15
    var sneaking: bool = body.sneaking != null and body.sneaking.is_sneaking()
    if clear and distance <= combat.notice_distance(body) and (in_front or distance <= (0.9 if sneaking else 2.0)):
        remember(body)
        suspicion = 1.0 if distance <= 2.0 else minf(1.0, suspicion + delta * (0.9 if body.sneaking != null and body.sneaking.is_sneaking() else 1.8))
    var stealth: PlayerStealth = body.get_node_or_null("Stealth") as PlayerStealth
    if stealth != null and stealth.noise_radius > 0.0 and stealth.noise_id != _heard_id:
        var noise: Vector3 = stealth.noise_position()
        var heard_distance: float = combat.actor.global_position.distance_to(noise)
        if heard_distance <= stealth.noise_radius * (1.0 if clear else 0.5):
            _heard_id = stealth.noise_id
            remember(body)
            _last_position = _terrain.local_to_world_position(noise) if _terrain != null else noise
            suspicion = maxf(suspicion, 0.25)
    return suspicion >= 1.0

func track(combat: NpcCombat, body: FirstPersonPlayer, delta: float) -> bool:
    if combat.line_of_sight_to(body):
        remember(body)
        suspicion = 1.0
        _lost_sight = 0.0
    else:
        _lost_sight += delta
    if _lost_sight < 3.0: return true
    _lost_sight = 0.0
    suspicion = 0.5
    search_remaining = 7.0
    return false

func reset() -> void:
    forced_alert = false
    suspicion = 0.0
    search_remaining = 0.0
    player = null
    _lost_sight = 0.0

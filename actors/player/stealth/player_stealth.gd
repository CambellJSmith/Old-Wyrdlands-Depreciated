extends Node
class_name PlayerStealth

const ATTACK_WINDOW: float = 0.45
const SNEAK_DAMAGE: float = 2.0
var ambush_notice: float = 0.0
var noise_radius: float = 0.0
var noise_id: int = 0
var _noise_time: float = 0.0
var _noise_position: Vector3
var _noise_terrain: InfiniteTerrain
var _attack_time: float = 0.0
var _ambush_targets: Dictionary[int, bool] = {}
var _footstep: float = 0.0
var _environment_timer: float = 0.0
var concealment: float = 1.0
var concealment_label: String = ""
var _fall_speed: float = 0.0
var _was_grounded: bool = false
var _player: FirstPersonPlayer

func _ready() -> void:
    _player = get_parent() as FirstPersonPlayer

func tick(delta: float) -> void:
    ambush_notice = maxf(0.0, ambush_notice - delta)
    _noise_time = maxf(0.0, _noise_time - delta)
    if _noise_time == 0.0: noise_radius = 0.0
    _attack_time = maxf(0.0, _attack_time - delta)
    if not _player._gameplay_input_enabled: return
    _environment_timer -= delta
    if _environment_timer <= 0.0:
        _environment_timer = 0.25
        _sample_concealment()
    var speed: float = Vector2(_player.velocity.x, _player.velocity.z).length()
    _footstep -= delta
    if _player.is_on_floor() and speed > 0.5 and _footstep <= 0.0:
        emit_noise(2.0 if _player.sneaking.is_sneaking() else 16.0 if speed > 8.0 else 7.0)
        _footstep = 0.42 if speed > 8.0 else 0.65
    if _player.is_on_floor() and not _was_grounded and _fall_speed < -2.0: emit_noise(12.0)
    _fall_speed = _player.velocity.y if not _player.is_on_floor() else 0.0
    _was_grounded = _player.is_on_floor()

func emit_noise(radius: float) -> void:
    if _noise_time > 0.0 and radius < noise_radius: return
    noise_id += 1
    noise_radius = radius
    _noise_time = 1.0
    _noise_terrain = _player._terrain
    _noise_position = _noise_terrain.local_to_world_position(_player.global_position) if _noise_terrain != null else _player.global_position

func noise_position() -> Vector3:
    return _noise_terrain.world_to_local_position(_noise_position) if is_instance_valid(_noise_terrain) else _noise_position

func begin_attack() -> void:
    _attack_time = ATTACK_WINDOW if _player.sneaking.is_sneaking() else 0.0
    _ambush_targets.clear()
    if _attack_time > 0.0:
        for body: Node3D in NearbyActorIndex.nearby(get_tree(), _player.global_position, 3.5):
            var combat: NpcCombat = body.get_node_or_null("Combat") as NpcCombat
            if combat != null and not combat.active and combat.target == null and combat.awareness.suspicion < 0.6:
                _ambush_targets[body.get_instance_id()] = true
    emit_noise(18.0)
    _player.sneaking._revealed = PlayerSneaking.REVEAL_SECONDS

func melee_multiplier(victim: Node3D) -> float:
    if _attack_time <= 0.0 or not _player.sneaking.crouched: return 1.0
    var combat: NpcCombat = victim.get_node_or_null("Combat") as NpcCombat
    if combat == null or not _ambush_targets.has(victim.get_instance_id()): return 1.0
    var toward_player: Vector3 = _player.global_position - victim.global_position
    toward_player.y = 0.0
    if toward_player.length() > 3.5 or toward_player.is_zero_approx(): return 1.0
    # Imported NPCs face +Z, matching their movement rotation.
    if victim.global_basis.z.dot(toward_player.normalized()) > -0.5: return 1.0
    _attack_time = 0.0 # One reward per accepted swing, never per collider.
    ambush_notice = 2.0
    return SNEAK_DAMAGE

func _sample_concealment() -> void:
    concealment = 1.0
    concealment_label = ""
    var game: Node = _player.get_parent().get_parent()
    if game == null: return
    var tracker: ExplorationTracker = game.get_node_or_null("ExplorationMap") as ExplorationTracker
    if tracker == null or not tracker.exterior_active: return # Outdoor weather and grass do not leak into rooms.
    var cycle: DayNightCycle = get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle
    if cycle != null:
        var hour: float = cycle.get_time_of_day_hours()
        if hour < 6.0 or hour >= 20.0:
            concealment = 0.65
            concealment_label = "Darkness"
    var grass: DenseGroundCoverStreamer = game.get_node_or_null("DenseGroundCover") as DenseGroundCoverStreamer
    if grass != null and grass.has_tall_grass_at(_player.global_position):
        concealment *= 0.6
        concealment_label = "Tall grass" if concealment_label.is_empty() else "Darkness · Tall grass"

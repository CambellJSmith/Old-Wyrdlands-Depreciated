extends Node
## Controller vibration for the local player's body: landings, footsteps, water, climbing,
## ferries, damage, healing, low-health heartbeat, death, weapon changes and level readiness.

const LOW_HEALTH: float = 0.3 # Starts the heartbeat below this health fraction.

var _player: FirstPersonPlayer
var _vitals: PlayerVitals
var _health: HealthState
var _equipment: PlayerEquipment
var _last_health: float = 0.0
var _last_maximum: float = 0.0
var _live_last_frame: bool = false
var _grounded: bool = true
var _fall_speed: float = 0.0
var _swimming: bool = false
var _climbing: bool = false
var _riding: bool = false
var _stride: float = 0.0
var _grip: float = 0.0
var _stroke: float = 0.0
var _beat: float = 0.0
var _exhausted: bool = false
var _level_ready: bool = false
var _equipment_revision: int = 0

func _ready() -> void:
    _player = get_parent() as FirstPersonPlayer
    _vitals = _player.get_node_or_null("PlayerVitals") as PlayerVitals
    _equipment = _player.get_node_or_null("PlayerEquipment") as PlayerEquipment
    if _vitals == null: return
    _health = _vitals.get_health_state()
    _last_health = _health.get_health()
    _last_maximum = _health.get_maximum_health()
    _health.changed.connect(_health_changed)

func _live() -> bool: # Loading, travel and suspended players stay still.
    return _player.is_physics_processing() and _player.can_process()

func _health_changed() -> void:
    var current: float = _health.get_health()
    var maximum: float = _health.get_maximum_health()
    var lost: float = _last_health - current
    var shrunk: bool = maximum < _last_maximum - 0.001 # Expiring food bonuses are not injuries.
    _last_health = current
    _last_maximum = maximum
    if not _live(): return
    if current <= 0.0 and lost > 0.0:
        OddityHaptics.pattern([[1.0, 1.0, 0.3], [0.0, 0.0, 0.1], [0.6, 0.9, 0.25], [0.3, 0.6, 0.3], [0.1, 0.3, 0.4]])
    elif lost > 0.05 and not shrunk:
        if lost < 3.5:
            OddityHaptics.pulse(0.35, 0.2, 0.09) # Burning, poison and other small ticks.
        else:
            var share: float = lost / maximum
            OddityHaptics.pulse(clampf(0.4 + share * 1.5, 0.0, 1.0), clampf(0.4 + share * 2.0, 0.0, 1.0), clampf(0.14 + share * 0.7, 0.0, 0.45))
    elif -lost >= 5.0:
        OddityHaptics.pattern([[0.12, 0.0, 0.08], [0.25, 0.08, 0.1], [0.14, 0.0, 0.1]])

func _resync() -> void: # Adopts the current state without replaying it as events.
    _grounded = true
    _fall_speed = 0.0
    _swimming = _player.is_swimming()
    _climbing = _player.is_climbing()
    _riding = is_instance_valid(_player.water_transport)
    _equipment_revision = _equipment.get_revision() if _equipment != null else 0
    _level_ready = _can_level()
    _exhausted = _vitals != null and _vitals.get_stamina() <= 0.5

func _can_level() -> bool:
    return _vitals is PlayerLevelingVitals and (_vitals as PlayerLevelingVitals).can_level_up()

func _physics_process(delta: float) -> void:
    if not _live():
        _live_last_frame = false
        return
    if not _live_last_frame:
        _live_last_frame = true
        _resync()
        return
    _update_status(delta)
    if _player.is_fly_mode_enabled():
        _resync()
        return
    var riding: bool = is_instance_valid(_player.water_transport)
    if riding != _riding:
        _riding = riding
        OddityHaptics.pulse(0.3, 0.55, 0.18) # Stepping aboard and bumping the far dock.
        _grounded = true
        _fall_speed = 0.0
    if riding:
        _stroke += delta
        var swell: float = 0.5 + 0.5 * sin(_stroke * 2.2)
        OddityHaptics.texture(&"ferry", 0.03 + 0.05 * swell, 0.06 + 0.12 * swell)
        return
    _update_movement(delta)

func _update_movement(delta: float) -> void:
    var velocity: Vector3 = _player.velocity
    var flat: float = Vector2(velocity.x, velocity.z).length()
    var swimming: bool = _player.is_swimming()
    var climbing: bool = _player.is_climbing()
    if swimming != _swimming:
        _swimming = swimming
        if swimming:
            var plunge: float = clampf(maxf(_fall_speed, -velocity.y) / 20.0, 0.0, 1.0)
            OddityHaptics.pattern([[0.35 + 0.5 * plunge, 0.25 + 0.6 * plunge, 0.12], [0.25, 0.1, 0.14], [0.12, 0.0, 0.12]])
        else:
            OddityHaptics.pulse(0.25, 0.1, 0.08)
        _fall_speed = 0.0
    if climbing != _climbing:
        _climbing = climbing
        if climbing: OddityHaptics.pulse(0.4, 0.25, 0.07)
        _fall_speed = 0.0
    if swimming:
        _grounded = true
        if velocity.length() > 1.5:
            _stroke += delta * clampf(velocity.length(), 2.0, 11.0) * 0.8
            var pull: float = maxf(sin(_stroke), 0.0)
            OddityHaptics.texture(&"swim", 0.04 + 0.14 * pull, 0.1 * pull)
        return
    if climbing:
        _grounded = true
        if velocity.length() > 1.0:
            OddityHaptics.texture(&"climb", 0.12, 0.03)
            _grip -= delta
            if _grip <= 0.0:
                _grip = 0.38
                OddityHaptics.pulse(0.15, 0.3, 0.06)
        return
    var grounded: bool = _player.is_on_floor()
    if not grounded:
        _fall_speed = maxf(_fall_speed, -velocity.y)
        if velocity.y < -11.0:
            var rush: float = clampf((-velocity.y - 11.0) / 30.0, 0.0, 1.0)
            OddityHaptics.texture(&"wind", 0.08 + 0.4 * rush, 0.2 * rush)
    else:
        if not _grounded and _fall_speed > 3.0:
            var impact: float = clampf((_fall_speed - 3.0) / 22.0, 0.0, 1.0)
            OddityHaptics.pulse(0.2 + 0.6 * impact, 0.25 + 0.75 * impact, 0.08 + 0.27 * impact)
        _fall_speed = 0.0
        if flat > 1.0:
            _stride += flat * delta
            var sprinting: bool = flat > FirstPersonPlayer.WALK_SPEED + 1.0
            if _stride >= (3.0 if sprinting else 2.6):
                _stride = 0.0
                if sprinting: OddityHaptics.pulse(0.1, 0.2, 0.045)
                elif _player.sneaking != null and _player.sneaking.crouched: OddityHaptics.pulse(0.06, 0.0, 0.025)
                else: OddityHaptics.pulse(0.08, 0.07, 0.035)
    _grounded = grounded

func _update_status(delta: float) -> void:
    if _equipment != null and _equipment.get_revision() != _equipment_revision:
        _equipment_revision = _equipment.get_revision()
        var definition: EquipmentDefinition = _equipment.get_equipped_definition()
        if definition != null:
            var heft: float = clampf(definition.unit_weight / 5.0, 0.0, 1.0)
            OddityHaptics.pulse(0.25, 0.08 + 0.3 * heft, 0.05 + 0.05 * heft)
        elif not _equipment.get_equipped_spell_id().is_empty():
            OddityHaptics.pattern([[0.15, 0.0, 0.05], [0.3, 0.0, 0.07]])
    if _vitals == null: return
    var ready: bool = _can_level()
    if ready and not _level_ready:
        OddityHaptics.pattern([[0.2, 0.1, 0.09], [0.0, 0.0, 0.05], [0.35, 0.25, 0.09], [0.0, 0.0, 0.05], [0.55, 0.45, 0.2]])
    _level_ready = ready
    if _vitals.get_stamina() <= 0.5:
        if not _exhausted: OddityHaptics.pattern([[0.4, 0.15, 0.08], [0.0, 0.0, 0.07], [0.3, 0.1, 0.1]])
        _exhausted = true
    elif _vitals.get_stamina() > 20.0:
        _exhausted = false
    var ratio: float = _health.get_health_ratio()
    if _health.is_dead() or ratio >= LOW_HEALTH or not _player._gameplay_input_enabled:
        _beat = 0.0
        return
    _beat -= delta
    if _beat <= 0.0:
        _beat = lerpf(0.6, 1.2, clampf(ratio / LOW_HEALTH, 0.0, 1.0))
        OddityHaptics.pattern([[0.0, 0.45, 0.08], [0.0, 0.0, 0.1], [0.0, 0.28, 0.08]])

func _exit_tree() -> void:
    OddityHaptics.stop_all() # Scene changes and reloads never leave the pad running.

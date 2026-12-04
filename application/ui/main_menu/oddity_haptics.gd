class_name OddityHaptics
extends Node
## Controller vibration for Oddity games. Call the static functions from anywhere:
##   OddityHaptics.hit()                      one-shot presets: tick tap bump hit heavy explosion
##   OddityHaptics.pulse(0.3, 0.6, 0.2)       custom: weak (fine) motor, strong (heavy) motor, seconds
##   OddityHaptics.pattern([[0.8, 0.0, 0.05], [0.0, 0.0, 0.05], [0.0, 0.9, 0.12]])
##   OddityHaptics.texture(&"engine", 0.1, 0.2)   continuous feel; call every frame while it lasts
## Every call takes an optional joypad device id (-1 = every connected pad); local multiplayer
## should pass the affected player's device. Respects the shared controller_vibration toggle and
## strength, mixes overlapping effects, and falls silent on pause, focus loss and exit.

const TEXTURE_HOLD_MS := 120
const REFRESH_MS := 60
const OUTPUT_SECONDS := 0.2

static var _instance: OddityHaptics

var output: Dictionary = {} # device -> Vector2(weak, strong) currently being driven (readable by tests)
var started: int = 0 # one-shot effects accepted since launch (readable by tests)
var _effects: Array[Dictionary] = []
var _textures: Dictionary = {}
var _sent_ms: Dictionary = {}
var _enabled := true
var _strength := 1.0
var _read_ms := -100000
var _focused := true

static func node() -> OddityHaptics:
	if not is_instance_valid(_instance):
		_instance = OddityHaptics.new()
		_instance.name = "OddityHaptics"
		_instance.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_instance)
	return _instance

## A very light click: menu movement, footsteps, pickups of little value.
static func tick(device: int = -1) -> void:
	pulse(0.18, 0.0, 0.035, device)

## A crisp tap: firing a light weapon, jumping, confirming, placing.
static func tap(device: int = -1) -> void:
	pulse(0.4, 0.1, 0.06, device)

## A soft thud: landing, bumping, collecting something important.
static func bump(device: int = -1) -> void:
	pulse(0.3, 0.4, 0.11, device)

## A solid impact: landing a blow, taking damage.
static func hit(device: int = -1) -> void:
	pulse(0.6, 0.7, 0.18, device)

## A big one: heavy damage, crashes, special attacks.
static func heavy(device: int = -1) -> void:
	pulse(0.7, 1.0, 0.35, device)

## The biggest: explosions, deaths, boss falls.
static func explosion(device: int = -1) -> void:
	pattern([[1.0, 1.0, 0.18], [0.5, 0.9, 0.22], [0.3, 0.5, 0.25]], device)

static func pulse(weak: float, strong: float, seconds: float, device: int = -1, in_menu: bool = false) -> void:
	node()._add(weak, strong, 0.0, seconds, device, in_menu)

## Steps of [weak, strong, seconds] played one after another.
static func pattern(steps: Array, device: int = -1, in_menu: bool = false) -> void:
	var haptics := node()
	var delay := 0.0
	for step: Array in steps:
		haptics._add(float(step[0]), float(step[1]), delay, float(step[2]), device, in_menu)
		delay += float(step[2])

## Continuous feedback such as engines, drifting, rough ground, charging or beams.
## Fades out by itself shortly after the calls stop.
static func texture(id: StringName, weak: float, strong: float, device: int = -1) -> void:
	node()._textures["%s:%d" % [id, device]] = {"weak": weak, "strong": strong, "device": device, "until": Time.get_ticks_msec() + TEXTURE_HOLD_MS}

static func stop_all() -> void:
	if is_instance_valid(_instance):
		_instance._effects.clear()
		_instance._textures.clear()
		_instance._silence()

func _add(weak: float, strong: float, delay: float, seconds: float, device: int, in_menu: bool) -> void:
	_read_settings()
	if not _enabled or _strength <= 0.0 or seconds <= 0.0 or not _focused:
		return
	if is_inside_tree() and get_tree().paused and not in_menu:
		return
	var start := Time.get_ticks_msec() + int(delay * 1000.0)
	_effects.append({"weak": weak, "strong": strong, "start": start, "until": start + int(seconds * 1000.0), "device": device, "menu": in_menu})
	started += 1

func _read_settings() -> void:
	var now := Time.get_ticks_msec()
	if now - _read_ms < 250:
		return
	_read_ms = now
	var settings: Dictionary = SharedSettings.load_settings() # every Oddity menu saves at once
	_enabled = bool(settings.get("controller_vibration", true))
	_strength = clampf(float(settings.get("controller_vibration_strength", 1.0)), 0.0, 1.0)

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	_effects = _effects.filter(func(effect: Dictionary) -> bool: return int(effect["until"]) > now)
	for key: String in _textures.keys():
		if int(_textures[key]["until"]) <= now:
			_textures.erase(key)
	if _effects.is_empty() and _textures.is_empty():
		_silence()
		return
	_read_settings()
	if not _enabled or _strength <= 0.0 or not _focused:
		_silence()
		return
	var paused := get_tree().paused
	if paused:
		_textures.clear()
		_effects = _effects.filter(func(effect: Dictionary) -> bool: return bool(effect["menu"]))
	var active: Array = _textures.values()
	active.append_array(_effects.filter(func(effect: Dictionary) -> bool: return int(effect["start"]) <= now))
	var pads: Array = Input.get_connected_joypads()
	var targets: Array = pads.duplicate()
	for effect: Dictionary in active:
		if not targets.has(effect["device"]) and (int(effect["device"]) >= 0 or pads.is_empty()):
			targets.append(effect["device"])
	var next: Dictionary = {}
	for device: int in targets:
		var weak := 0.0
		var strong := 0.0
		for effect: Dictionary in active:
			if int(effect["device"]) == -1 or int(effect["device"]) == device:
				weak = 1.0 - (1.0 - weak) * (1.0 - clampf(float(effect["weak"]), 0.0, 1.0)) # layers without clipping
				strong = 1.0 - (1.0 - strong) * (1.0 - clampf(float(effect["strong"]), 0.0, 1.0))
		var level := Vector2(weak, strong) * _strength
		if level == Vector2.ZERO:
			continue
		next[device] = level
		if device >= 0 and (output.get(device, Vector2.ZERO) != level or now - int(_sent_ms.get(device, 0)) >= REFRESH_MS):
			Input.start_joy_vibration(device, level.x, level.y, OUTPUT_SECONDS)
			_sent_ms[device] = now
	for device: int in output:
		if device >= 0 and not next.has(device):
			Input.stop_joy_vibration(device)
	output = next

func _silence() -> void:
	for device: int in output:
		if device >= 0:
			Input.stop_joy_vibration(device)
	output = {}

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		_effects.clear()
		_textures.clear()
		_silence()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true

func _exit_tree() -> void:
	_silence()

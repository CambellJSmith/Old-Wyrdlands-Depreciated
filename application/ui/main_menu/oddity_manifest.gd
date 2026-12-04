extends Node
## Owns the Oddity shared settings: startup apply, live changes, focus behaviour,
## brightness, 3D resolution scale, analogue deadzone and button prompt text.

const PROMPT_GROUP: StringName = &"oddity_prompts"
const DISPLAY_KEYS: PackedStringArray = ["width", "height", "display_mode", "monitor", "vsync", "frame_limit"]
const BRIGHTNESS_SHADER: String = "shader_type canvas_item;\nrender_mode unshaded;\nuniform sampler2D screen : hint_screen_texture, filter_linear;\nuniform float brightness = 1.0;\nvoid fragment() { COLOR = vec4(texture(screen, SCREEN_UV).rgb * brightness, 1.0); }"

var settings: Dictionary = {}
var _muted_by_focus: bool = false
var _was_muted: bool = false
var _paused_by_focus: bool = false
var _brightness: CanvasLayer
var _brightness_material: ShaderMaterial
var _pad_input_ms: int = -100000 # Last controller input, so mouse and keyboard menu use stays still.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings = SharedSettings.load_settings()
	SharedSettings.apply_settings(settings, get_window())
	_add_menu_buttons()
	get_window().window_input.connect(_track_input_family)
	get_viewport().gui_focus_changed.connect(func(_control: Control) -> void: menu_move())
	get_tree().node_added.connect(_wire_menu_haptics)
	_create_brightness_layer()
	_apply_local()

## Saves one shared value immediately and applies it to every live consumer.
func set_setting(key: String, value: Variant) -> Error:
	settings[key] = value
	var result: Error = SharedSettings.save_settings(settings)
	if DISPLAY_KEYS.has(key):
		SharedSettings.apply_settings(settings, get_window())
	else: # Leaves the window where the player put it while other preferences change.
		SharedSettings.apply_audio_settings(settings)
		TranslationServer.set_locale(String(settings.get("language", "en")))
	_apply_local()
	if _muted_by_focus and not bool(settings.get("mute_when_unfocused", false)):
		_restore_mute()
	return result

## A light tick for controller movement between menu entries.
func menu_move(_value: Variant = null) -> void:
	if _using_pad():
		OddityHaptics.pulse(0.16, 0.0, 0.03, -1, get_tree().paused)

## A crisp tap for a controller confirmation.
func menu_confirm(_value: Variant = null) -> void:
	if _using_pad():
		OddityHaptics.pulse(0.38, 0.12, 0.05, -1, get_tree().paused)

func _using_pad() -> bool:
	return Time.get_ticks_msec() - _pad_input_ms < 300

func _track_input_family(event: InputEvent) -> void:
	if (event is InputEventJoypadButton and event.is_pressed()) or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		_pad_input_ms = Time.get_ticks_msec()
	elif event is InputEventKey or event is InputEventMouse:
		_pad_input_ms = -100000

func _wire_menu_haptics(node: Node) -> void:
	if node is BaseButton:
		_connect_once((node as BaseButton).pressed, menu_confirm)
	elif node is Slider:
		_connect_once((node as Slider).value_changed, menu_move)
	elif node is TabBar:
		_connect_once((node as TabBar).tab_changed, menu_move)
	elif node is ItemList:
		_connect_once((node as ItemList).item_selected, menu_move)
		_connect_once((node as ItemList).item_activated, menu_confirm)
	elif node is Tree:
		_connect_once((node as Tree).item_selected, menu_move)
		_connect_once((node as Tree).item_activated, menu_confirm)

func _connect_once(source: Signal, target: Callable) -> void:
	if not source.is_connected(target):
		source.connect(target)

## The player's explicit choice, never inferred from the devices in use.
func uses_controller_prompts() -> bool:
	return String(settings.get("button_prompts", "controller")) == "controller"

func prompt(controller: String, keyboard: String) -> String:
	return controller if uses_controller_prompts() else keyboard

func interact_prompt(action_text: String) -> String:
	return "[%s] %s" % [prompt("X", "E"), action_text]

static func launcher_path_for(executable: String) -> String:
	return executable.get_base_dir().get_base_dir().get_base_dir().path_join("OddityLauncher.exe") # <installation>/games/<app id>/Game.exe

## Lets a menu that opens during a focus pause take ownership of that pause.
func claim_focus_pause() -> void:
	_paused_by_focus = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if bool(settings.get("mute_when_unfocused", false)) and not _muted_by_focus:
			_muted_by_focus = true
			_was_muted = AudioServer.is_bus_mute(0)
			AudioServer.set_bus_mute(0, true)
		if bool(settings.get("pause_when_unfocused", true)) and not get_tree().paused and _in_play():
			_paused_by_focus = true
			get_tree().paused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if _muted_by_focus:
			_restore_mute()
		if _paused_by_focus:
			_paused_by_focus = false
			get_tree().paused = false

func _restore_mute() -> void:
	_muted_by_focus = false
	AudioServer.set_bus_mute(0, _was_muted)

# The world and the introduction film can be paused; the title menu has nothing to freeze.
func _in_play() -> bool:
	var scene: Node = get_tree().current_scene
	return scene != null and (scene.has_node("SaveSystem") or scene.has_node("VideoFrame"))

# Lets a controller drive native controls and dialogs with Button_A and Button_B.
func _add_menu_buttons() -> void:
	for pair: Array in [[&"Button_A", &"ui_accept"], [&"Button_B", &"ui_cancel"]]:
		for event: InputEvent in InputMap.action_get_events(pair[0]):
			if event is InputEventJoypadButton and not InputMap.action_has_event(pair[1], event):
				InputMap.action_add_event(pair[1], event)

func _create_brightness_layer() -> void:
	_brightness = CanvasLayer.new()
	_brightness.name = "Brightness"
	_brightness.layer = 128
	add_child(_brightness)
	var copy: BackBufferCopy = BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_brightness.add_child(copy)
	var shader: Shader = Shader.new()
	shader.code = BRIGHTNESS_SHADER
	_brightness_material = ShaderMaterial.new()
	_brightness_material.shader = shader
	var overlay: ColorRect = ColorRect.new()
	overlay.material = _brightness_material
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_brightness.add_child(overlay)

func _apply_local() -> void:
	var brightness: float = clampf(float(settings.get("brightness", 1.0)), 0.5, 1.5)
	_brightness_material.set_shader_parameter("brightness", brightness)
	_brightness.visible = not is_equal_approx(brightness, 1.0)
	get_tree().root.scaling_3d_scale = clampf(float(settings.get("resolution_scale", 1.0)), 0.5, 2.0)
	for action: StringName in InputMap.get_actions():
		if String(action).begins_with("Stick") and not String(action).ends_with("_Click"):
			InputMap.action_set_deadzone(action, clampf(float(settings.get("controller_deadzone", 0.2)), 0.0, 0.9))
	MenuSettings.sync_shared()
	get_tree().call_group(PROMPT_GROUP, &"refresh_prompts")

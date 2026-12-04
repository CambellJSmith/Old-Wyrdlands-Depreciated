extends Control # Presents supported settings through native editor controls, saving each change immediately.

signal closed # Returns input ownership to the containing menu.

const SLIDERS: Dictionary = { # Maps each slider to its shared key, caption and display style.
    "ResolutionScale": ["resolution_scale", "3D Resolution Scale", "percent"],
    "Brightness": ["brightness", "Brightness", "percent"],
    "Master": ["master_volume", "Master Volume", "percent"],
    "Music": ["music_volume", "Music Volume", "percent"],
    "Effects": ["effects_volume", "Effects Volume", "percent"],
    "Speech": ["speech_volume", "Speech Volume", "percent"],
    "Sensitivity": ["mouse_sensitivity", "Mouse Look", "factor"],
    "ControllerSensitivity": ["controller_sensitivity", "Controller Look", "factor"],
    "ControllerDeadzone": ["controller_deadzone", "Controller Deadzone", "percent"],
    "VibrationStrength": ["controller_vibration_strength", "Vibration Strength", "percent"],
}
const TOGGLES: Dictionary = {"VSync": "vsync", "MuteUnfocused": "mute_when_unfocused", "Invert": "invert_y", "Vibration": "controller_vibration", "Subtitles": "subtitles", "SoundCaptions": "sound_captions", "ReduceMotion": "reduce_motion", "FlashReduction": "flash_reduction", "PauseUnfocused": "pause_when_unfocused"}
const CHOICES: Dictionary = { # Maps each fixed option list to its shared key, labels and stored values.
    "DisplayMode": ["display_mode", ["Windowed", "Borderless", "Fullscreen"], ["windowed", "borderless", "fullscreen"]],
    "FrameLimit": ["frame_limit", ["Unlimited", "30", "60", "90", "120", "144", "165", "240"], [0, 30, 60, 90, 120, 144, 165, 240]],
    "Prompts": ["button_prompts", ["Controller", "Mouse & Keyboard"], ["controller", "mouse_keyboard"]],
    "SubtitleSize": ["subtitle_size", ["Small", "Medium", "Large"], ["small", "medium", "large"]],
}
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]

var _presenting: bool = false # Prevents control refreshes from being saved as player changes.
var _values: Dictionary = {} # Retains the stored value behind every option row.

func _ready() -> void: # Connects the authored controls once.
    add_to_group(OddityManifest.PROMPT_GROUP) # Keeps the visible control guide in step with the prompt choice.
    MenuSettings.load_preferences() # Reuses validated preference ownership.
    $Layout/ControllerGuide.pressed.connect(func() -> void: $Bindings.popup_centered())
    $Layout/Back.pressed.connect(closed.emit) # Returns after changes have already been saved.
    for row: String in SLIDERS:
        (get_node("%" + row) as HSlider).value_changed.connect(_slider_changed.bind(row))
    for row: String in TOGGLES:
        (get_node("%" + row) as CheckButton).toggled.connect(_toggle_changed.bind(row))
    for row: String in CHOICES:
        (get_node("%" + row) as OptionButton).item_selected.connect(_choice_changed.bind(row))
    %Resolution.item_selected.connect(_resolution_changed)
    %Monitor.item_selected.connect(func(index: int) -> void: if not _presenting: _save("monitor", index))
    %Autosave.toggled.connect(func(enabled: bool) -> void:
        MenuSettings.autosave_enabled = enabled
        _save_local())
    %Interval.value_changed.connect(func(value: float) -> void:
        MenuSettings.autosave_interval = value
        _save_local())
    refresh_prompts()

func present() -> void: # Refreshes controls when settings are deliberately opened.
    _presenting = true
    var shared: Dictionary = OddityManifest.settings
    for row: String in SLIDERS:
        (get_node("%" + row) as HSlider).value = float(shared.get(SLIDERS[row][0], 1.0))
    for row: String in TOGGLES:
        (get_node("%" + row) as CheckButton).button_pressed = bool(shared.get(TOGGLES[row], false))
    for row: String in CHOICES:
        _fill(get_node("%" + row) as OptionButton, row, CHOICES[row][1], CHOICES[row][2], shared.get(CHOICES[row][0]))
    var sizes: Array = RESOLUTIONS.duplicate()
    var current: Vector2i = Vector2i(int(shared.get("width", 1280)), int(shared.get("height", 720)))
    if not sizes.has(current): sizes.append(current)
    _fill(%Resolution, "Resolution", sizes.map(func(size: Vector2i) -> String: return "%d x %d" % [size.x, size.y]), sizes, current)
    var screens: Array = range(maxi(DisplayServer.get_screen_count(), 1))
    _fill(%Monitor, "Monitor", screens.map(func(index: int) -> String: return "Monitor %d" % (index + 1)), screens, clampi(int(shared.get("monitor", 0)), 0, screens.size() - 1))
    %Autosave.button_pressed = MenuSettings.autosave_enabled # Shows periodic-save preference.
    %Interval.value = MenuSettings.autosave_interval # Shows periodic-save cadence.
    $Layout/Status.text = "Changes Save Immediately"
    _presenting = false
    _refresh_labels()
    $Layout/Scroll.scroll_vertical = 0
    %DisplayMode.grab_focus() # Gives controller users an immediate adjustable control.

func _fill(list: OptionButton, row: String, labels: Array, values: Array, selected: Variant) -> void: # Rebuilds one option row, keeping unlisted stored values selectable.
    var shown: Array = labels.duplicate()
    var stored: Array = values.duplicate()
    if not stored.has(selected):
        stored.append(selected)
        shown.append(str(selected))
    list.clear()
    for label: Variant in shown: list.add_item(str(label))
    _values[row] = stored
    list.select(stored.find(selected))

func _save(key: String, value: Variant) -> void: # Writes one shared preference and applies it live.
    var result: Error = OddityManifest.set_setting(key, value)
    $Layout/Status.text = "Settings Saved" if result == OK else "Settings Applied But Could Not Be Saved"
    if key.begins_with("controller_vibration"): _sample_vibration()
    _refresh_labels()

func _sample_vibration() -> void: # Applies the new vibration choice at once and lets the player feel it.
    OddityHaptics.stop_all()
    OddityHaptics.node()._read_ms = -100000 # Re-reads the just-saved preference instead of the cached one.
    OddityHaptics.pulse(0.5, 0.6, 0.2, -1, true)

func _save_local() -> void: # Writes Wyrdlands-only autosave preferences.
    _refresh_labels()
    if _presenting: return
    var result: Error = MenuSettings.save_preferences()
    $Layout/Status.text = "Settings Saved" if result == OK else "Settings Applied But Could Not Be Saved"

func _slider_changed(value: float, row: String) -> void:
    if not _presenting: _save(SLIDERS[row][0], value)

func _toggle_changed(enabled: bool, row: String) -> void:
    if not _presenting: _save(TOGGLES[row], enabled)

func _choice_changed(index: int, row: String) -> void:
    if not _presenting: _save(CHOICES[row][0], _values[row][index])

func _resolution_changed(index: int) -> void:
    if _presenting: return
    var chosen: Vector2i = _values["Resolution"][index]
    OddityManifest.settings["width"] = chosen.x
    _save("height", chosen.y)

func navigate(event: InputEvent) -> bool: # Handles cancellation; native controls handle accept and adjustment.
    if $Bindings.visible:
        if event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel"):
            $Bindings.hide()
            $Layout/ControllerGuide.grab_focus()
            return true
        return false
    if event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel"): # Handles returning from this child screen.
        closed.emit()
        return true # Claims cancellation locally.
    return false # Leaves confirmation, sliders and directional navigation to native controls.

func refresh_prompts() -> void: # Rewrites the control guide in the selected prompt family.
    $Bindings.dialog_text = OddityManifest.prompt(
        "Left stick: Move · Right stick: Look · L3: Hold Sprint\nA: Jump / Confirm · B: Crouch / Back / Swim Down · X: Interact · Y: Inventory\nRT: Attack · LT: Defend · D-pad Left/Right: Cycle Equipment\nD-pad Up: Spells · D-pad Down: Wait · R3: Skills · View: Map · Start: Pause\nInventory: LB/RB Categories · Map: LB/RB Zoom, R3 Center\nSkill Web: Right stick Pan · LB/RB Zoom · A Select · B Continue",
        "WASD: Move · Mouse or IJKL: Look · Shift: Hold Sprint\nSpace: Jump / Confirm · Ctrl: Back / Swim Down · C: Crouch · E: Interact · F: Inventory\nLeft Click: Attack · Right Click: Defend · 1-9: Equipment\nG: Spells · T: Wait · U: Skills · M: Map · Esc: Pause\nInventory: R/Q Categories · Map: R/Q Zoom, U Center\nSkill Web: IJKL Pan · R/Q Zoom · Space Select · Esc Continue\nF5: Quick Save · F9: Quick Load")
    $Layout/ControllerGuide.text = "Control Bindings"
    $Bindings.title = "Control Bindings"

func _refresh_labels() -> void: # Shows each current value and hides the frame limit while VSync paces frames.
    for row: String in SLIDERS:
        var value: float = float((get_node("%" + row) as HSlider).value)
        var shown: String = "%.1f×" % value if SLIDERS[row][2] == "factor" else "%d%%" % roundi(value * 100.0)
        (get_node("%" + row + "Label") as Label).text = "%s  %s" % [SLIDERS[row][1], shown]
    %IntervalLabel.text = "Autosave Interval  %d Seconds" % int(%Interval.value)
    var vsync: bool = bool(OddityManifest.settings.get("vsync", true))
    %FrameLimitLabel.visible = not vsync
    %FrameLimit.visible = not vsync

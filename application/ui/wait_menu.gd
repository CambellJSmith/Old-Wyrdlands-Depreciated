extends CanvasLayer # Presents a focused time-skip interface without duplicating world-clock ownership.
class_name WaitMenu # Exposes waiting state for game composition and tests.

const WAIT_ACTION: StringName = &"Wait" # Uses the dedicated keyboard and controller wait binding.
const MINIMUM_WAIT_HOURS: int = 1 # Prevents zero-duration confirms that would close the menu without changing time.
const MAXIMUM_WAIT_HOURS: int = 24 # Supports a complete day while keeping the choice compact and predictable.

@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player" # Resolves the active gameplay-input owner.
@onready var _save_system: SaveSystem = $"../SaveSystem" # Prevents opening before gameplay startup is complete.
@onready var _hours_slider: HSlider = $Dimmer/Center/Panel/Margin/Layout/HoursSlider # Owns the selected whole-hour duration.
@onready var _hours_label: Label = $Dimmer/Center/Panel/Margin/Layout/HoursLabel # Displays the selected duration in plain language.
@onready var _current_time_label: Label = $Dimmer/Center/Panel/Margin/Layout/Times/CurrentTime # Displays authoritative current world time.
@onready var _target_time_label: Label = $Dimmer/Center/Panel/Margin/Layout/Times/TargetTime # Previews the resulting world time before confirmation.
@onready var _wait_button: Button = $Dimmer/Center/Panel/Margin/Layout/Actions/Wait # Confirms the selected time skip.
@onready var _cancel_button: Button = $Dimmer/Center/Panel/Margin/Layout/Actions/Cancel # Closes the menu without changing world time.

var _cycle: DayNightCycle # Stores the authoritative world-clock controller when it becomes available.
var _is_open: bool = false # Tracks exclusive ownership of player interaction.

func _ready() -> void: # Wires the authored controls and starts the overlay closed.
    add_to_group(OddityManifest.PROMPT_GROUP) # Refreshes visible prompts when the prompt choice changes.
    refresh_prompts() # Shows the selected prompt family before first use.
    layer = 97 # Draws above ordinary HUD, inventory, and map layers when explicitly opened.
    process_mode = Node.PROCESS_MODE_ALWAYS # Keeps close and confirm controls responsive while gameplay input is suspended.
    visible = false # Starts hidden until the dedicated wait action is pressed.
    _hours_slider.min_value = MINIMUM_WAIT_HOURS # Enforces the lower waiting bound in the native control.
    _hours_slider.max_value = MAXIMUM_WAIT_HOURS # Enforces the complete-day upper waiting bound.
    _hours_slider.step = 1.0 # Restricts selection to whole in-game hours.
    _hours_slider.value = MINIMUM_WAIT_HOURS # Opens with the smallest useful wait by default.
    _hours_slider.value_changed.connect(_on_hours_changed) # Keeps duration and target-time labels synchronized with selection.
    _wait_button.pressed.connect(_confirm_wait) # Supports mouse, keyboard focus, and controller activation.
    _cancel_button.pressed.connect(set_open.bind(false)) # Closes without mutating the world clock.
    _resolve_cycle() # Captures the active cycle when the world has already entered the tree.
    _refresh_labels() # Initializes authored placeholder text from live state when available.

func is_open() -> bool: # Reports whether the wait overlay currently owns interaction.
    return _is_open # Keeps state mutation inside the wait-menu controller.

func set_open(enabled: bool) -> void: # Opens with the standard one-hour selection or closes the shared wait interface.
    _set_open(enabled, MINIMUM_WAIT_HOURS) # Routes ordinary waiting through the same configurable opening path used by bedrolls.

func open_with_hours(hours: int) -> void: # Opens the shared wait interface with a caller-selected initial duration.
    _set_open(true, clampi(hours, MINIMUM_WAIT_HOURS, MAXIMUM_WAIT_HOURS)) # Preserves the shared range while allowing contextual defaults such as bedroll rest.

func _set_open(enabled: bool, initial_hours: int) -> void: # Applies visibility, initial duration, and gameplay-input ownership together.
    if enabled == _is_open: # Detects requests that would not change overlay state.
        return # Avoids redundant focus, mouse, and input mutations.
    if enabled: # Validates gameplay state before taking ownership.
        _resolve_cycle() # Recovers the clock if scene startup ordering delayed its initial lookup.
        if _cycle == null or _player == null or _save_system == null or not _save_system.ready_to_save or not _player.is_physics_processing(): # Rejects waiting while gameplay is unavailable.
            return # Leaves all existing input ownership untouched.
        if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: # Detects another interface already owning pointer interaction.
            return # Avoids opening the wait menu over inventory, map, dialogue, or another overlay.
    _is_open = enabled # Stores the new explicit interaction state.
    visible = enabled # Mirrors state into CanvasLayer visibility.
    _player.set_gameplay_input_enabled(not enabled) # Releases or restores gameplay input through the player's shared ownership API.
    if enabled: # Initializes each newly opened wait session.
        _hours_slider.value = clampi(initial_hours, MINIMUM_WAIT_HOURS, MAXIMUM_WAIT_HOURS) # Applies the caller's contextual default without changing the supported range.
        _refresh_labels() # Shows current and resulting time immediately.
        _hours_slider.grab_focus() # Gives keyboard and controller users an immediate adjustable control.

func _input(event: InputEvent) -> void: # Handles wait controls before focused UI navigation can consume overlapping controller inputs.
    if event is InputEventKey and (event as InputEventKey).echo: # Rejects held-key repeat events.
        return # Prevents one key press from rapidly opening, closing, or confirming.
    if event.is_action_pressed(WAIT_ACTION) and (_is_open or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED): # Allows the dedicated action to open only during ordinary gameplay or close its own overlay.
        set_open(not _is_open) # Toggles the wait overlay through its explicit owner.
        get_viewport().set_input_as_handled() # Keeps the action away from UI navigation and lower gameplay handlers.
        return # Stops further processing for this event.
    if not _is_open: # Ignores wait-specific controls while the overlay is closed.
        return # Leaves unrelated gameplay and interface actions untouched.
    if event.is_action_pressed("Button_B") or event.is_action_pressed("Button_Start") or event.is_action_pressed("ui_cancel"): # Supports standard controller and keyboard cancellation.
        set_open(false) # Closes without changing time.
        get_viewport().set_input_as_handled() # Prevents cancellation from reaching focused controls or gameplay beneath the overlay.
        return # Stops after closing.
    if event.is_action_pressed("Button_A"): # Provides an explicit controller confirm independent of focus behavior.
        _confirm_wait() # Applies the selected duration through the shared clock API.
        get_viewport().set_input_as_handled() # Prevents the same face-button press from activating a focused control after the menu closes.
        return # Stops after confirmation.
    if event.is_action_pressed("ui_left"): # Supports discrete keyboard and D-pad selection changes.
        _hours_slider.value = maxf(_hours_slider.min_value, _hours_slider.value - _hours_slider.step) # Moves one hour earlier within bounds.
        get_viewport().set_input_as_handled() # Prevents focus navigation from also moving to another control.
        return # Stops after changing the selection.
    if event.is_action_pressed("ui_right"): # Supports discrete keyboard and D-pad selection changes.
        _hours_slider.value = minf(_hours_slider.max_value, _hours_slider.value + _hours_slider.step) # Moves one hour later within bounds.
        get_viewport().set_input_as_handled() # Prevents focus navigation from also moving to another control.

func _process(_delta: float) -> void: # Maintains exclusive gameplay ownership and a live time preview while open.
    if not _is_open: # Skips hidden-overlay work.
        return # Leaves normal gameplay untouched.
    _player.set_gameplay_input_enabled(false) # Reasserts overlay ownership if another subsystem attempts to restore gameplay input.
    _refresh_labels() # Reflects the slowly advancing world clock while the menu remains open.

func _confirm_wait() -> void: # Advances authoritative world time by the selected duration and returns to gameplay.
    if not _is_open: # Rejects activation from stale focus or hidden controls.
        return # Leaves time unchanged outside an active wait session.
    _resolve_cycle() # Ensures the clock reference remains valid before mutation.
    if _cycle == null: # Handles a removed or unavailable world clock defensively.
        set_open(false) # Returns control instead of trapping the player in an unusable overlay.
        return # Leaves world time unchanged.
    var wait_hours: float = float(roundi(_hours_slider.value)) # Resolves the selected whole-hour duration once for the authoritative update.
    _cycle.advance_hours(wait_hours) # Advances the one authoritative world clock for both ordinary waiting and bedroll rest.
    OddityHaptics.pattern([[0.1, 0.35, 0.18], [0.06, 0.22, 0.2], [0.03, 0.12, 0.25], [0.35, 0.1, 0.08]]) # Drifting off, then waking.
    set_open(false) # Returns gameplay input after the skip is complete.

func _on_hours_changed(_value: float) -> void: # Refreshes text whenever the native slider selection changes.
    _refresh_labels() # Keeps duration and target preview synchronized.

func _resolve_cycle() -> void: # Finds the active world clock without creating a global singleton.
    if is_instance_valid(_cycle): # Retains an already resolved live cycle.
        return # Avoids repeated scene-tree group scans.
    _cycle = get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle # Resolves the authoritative cycle used by every waiting entry point.

func _refresh_labels() -> void: # Formats selected duration plus current and resulting clock values.
    var hours: int = clampi(roundi(_hours_slider.value), MINIMUM_WAIT_HOURS, MAXIMUM_WAIT_HOURS) # Normalizes the native slider value into the supported integer range.
    _hours_label.text = "%d %s" % [hours, "Hour" if hours == 1 else "Hours"] # Presents grammatically correct selected duration text.
    if _cycle == null: # Handles startup before the world cycle is available.
        _current_time_label.text = "Current Time  --:--" # Shows a stable unavailable placeholder.
        _target_time_label.text = "After Waiting  --:--" # Shows a matching unavailable target placeholder.
        return # Stops before reading a missing clock.
    var current_hours: float = _cycle.get_time_of_day_hours() # Reads authoritative normalized world time.
    _current_time_label.text = "Current Time  %s" % _cycle.get_formatted_time() # Uses the clock's canonical current-time formatter.
    _target_time_label.text = "After Waiting  %s" % _format_time(current_hours + float(hours)) # Previews the wrapped result without mutating time.

func _format_time(hours: float) -> String: # Formats an arbitrary hour value using the cycle's twenty-four-hour convention.
    var normalized_hours: float = fposmod(hours, DayNightCycle.HOURS_PER_DAY) # Wraps previews exactly like the authoritative cycle setter.
    var total_minutes: int = posmod(roundi(normalized_hours * 60.0), 24 * 60) # Converts fractional hours into wrapped minutes.
    return "%02d:%02d" % [total_minutes / 60, total_minutes % 60] # Returns a stable twenty-four-hour preview.

func refresh_prompts() -> void: # Rewrites the wait footer in the selected prompt family.
    var hint: Label = $Dimmer/Center/Panel/Margin/Layout/Hint
    hint.text = OddityManifest.prompt("D-Pad Down / B To Close  ·  Left / Right To Adjust  ·  A To Confirm", "T / Esc To Close  ·  A / D To Adjust  ·  Space To Confirm")

extends CanvasLayer # Compose the exploration map as an authored native UI overlay.
class_name ExplorationMapScreen # Own map interaction without altering stored exploration.

var _is_open: bool = false # Track exclusive gameplay interaction ownership.
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player" # Resolve the composed player input owner.
@onready var _tracker: ExplorationTracker = $"../ExplorationMap" # Resolve persistent observations and marker knowledge.
@onready var _canvas: ExplorationMapCanvas = $Panel/Margin/Layout/MapCanvas # Resolve the editor-authored custom map viewport.
@onready var _status: Label = $Panel/Margin/Layout/Footer/Status # Explain interior display and map controls.

func _ready() -> void: # Wire native scene-authored controls once.
    visible = false # Keep the map closed until explicitly requested.
    _canvas.tracker = _tracker # Supply observations without a global singleton.
    $Panel/Margin/Layout/Header/Close.pressed.connect(set_open.bind(false)) # Support pointer and native focus-based closing.
    $Panel/Margin/Layout/Header/Center.pressed.connect(_canvas.recenter) # Return to the actual exterior player footprint.
    $Panel/Margin/Layout/Header/ZoomIn.pressed.connect(_canvas.change_zoom.bind(1.25)) # Provide a native zoom-in control.
    $Panel/Margin/Layout/Header/ZoomOut.pressed.connect(_canvas.change_zoom.bind(0.8)) # Provide a native zoom-out control.

func is_open() -> bool: # Expose overlay state to game composition and tests.
    return _is_open # Keep mutation in the screen controller.

func set_open(enabled: bool) -> void: # Apply map visibility and player input ownership together.
    if enabled == _is_open: return # Avoid repeated state mutations.
    if enabled and (not (get_node("../SaveSystem") as SaveSystem).ready_to_save or not _player.is_physics_processing()): return # Reject map opening during startup.
    _is_open = enabled # Store the new explicit overlay state.
    visible = enabled # Apply CanvasLayer visibility.
    _player.set_gameplay_input_enabled(not enabled) # Suspend gameplay while interacting with the map.
    if enabled: # Initialize the visible map from current observations.
        _canvas.recenter() # Start at the actual recorded exterior footprint.
        _canvas.refresh() # Refresh changed knowledge immediately.
        $Panel/Margin/Layout/Header/Center.grab_focus() # Provide a native keyboard and controller focus target.

func _unhandled_input(event: InputEvent) -> void: # Route the authored map toggle and overlay close actions.
    if event is InputEventKey and (event as InputEventKey).echo: return # Ignore held-key repeats.
    if _is_open and (event.is_action_pressed("Button_L1") or event.is_action_pressed("Button_R1") or event.is_action_pressed("Button_LevelUp")):
        if event.is_action_pressed("Button_LevelUp"): _canvas.recenter()
        else: _canvas.change_zoom(1.25 if event.is_action_pressed("Button_R1") else 0.8)
        get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("Button_Select") and (_is_open or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED): # Avoid opening over another interface that owns the pointer.
        set_open(not _is_open) # Toggle the map through its explicit owner.
        get_viewport().set_input_as_handled() # Keep the action away from gameplay.
    elif _is_open and (event.is_action_pressed("Button_B") or event.is_action_pressed("Button_Start") or event.is_action_pressed("ui_cancel")): # Support standard controller and keyboard exits.
        set_open(false) # Return control to gameplay.
        get_viewport().set_input_as_handled() # Prevent the exit action from affecting lower overlays.

func _process(delta: float) -> void: # Perform map view work only while the overlay is open.
    if not _is_open: return # Leave hidden map drawing and interaction idle.
    _player.set_gameplay_input_enabled(false) # Keep gameplay suspended while the map owns interaction.
    _canvas.refresh() # Redraw only when recorded knowledge changes.
    _canvas.pan(Input.get_vector("StickLeft_West", "StickLeft_East", "StickLeft_North", "StickLeft_South"), delta) # Pan with existing keyboard and controller movement bindings.
    _status.text = OddityManifest.prompt("Left Stick To Pan · LB / RB To Zoom · R3 To Center · View / B To Close", "Drag Or WASD To Pan · R / Q To Zoom · U To Center · M / Esc To Close") if _tracker.exterior_active else "Interior · Showing Last Exterior Position · " + OddityManifest.prompt("View / B To Close", "M / Esc To Close") # Explain the map's current coordinate scope and controls.

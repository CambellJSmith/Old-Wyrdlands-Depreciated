extends Control # Presents supported game settings through native editor controls.

signal closed # Returns input ownership to the containing menu.

func _ready() -> void: # Loads persisted preferences and connects native actions once.
    $Layout/ControllerGuide.pressed.connect(func() -> void: $Bindings.popup_centered())
    MenuSettings.load_preferences() # Reuses validated shared preference ownership.
    $Layout/Apply.pressed.connect(_apply) # Persists and applies deliberate configuration changes.
    $Layout/Back.pressed.connect(closed.emit) # Returns without applying pending edits.
    for name: String in ["Sensitivity", "ControllerSensitivity", "ControllerDeadzone", "Interval", "Master", "Music", "Interface"]: # Keeps numeric previews synchronized with each native slider.
        (get_node("Layout/" + name) as HSlider).value_changed.connect(_refresh_labels) # Updates only preference labels when a control changes.

func present() -> void: # Refreshes controls when settings are deliberately opened.
    $Layout/Sensitivity.value = MenuSettings.look_sensitivity # Shows the active mouse and controller scale.
    $Layout/ControllerSensitivity.value = MenuSettings.controller_sensitivity
    $Layout/ControllerDeadzone.value = MenuSettings.controller_deadzone
    $Layout/Invert.button_pressed = MenuSettings.invert_look # Shows the active vertical look direction.
    $Layout/Autosave.button_pressed = MenuSettings.autosave_enabled # Shows periodic-save preference.
    $Layout/Interval.value = MenuSettings.autosave_interval # Shows periodic-save cadence.
    $Layout/Master.value = MenuSettings.master_volume # Shows full application mix level.
    $Layout/Music.value = MenuSettings.music_volume # Shows menu ambience level.
    $Layout/Interface.value = MenuSettings.interface_volume # Shows UI feedback level.
    $Layout/Status.text = "" # Clears an earlier persistence outcome.
    _refresh_labels() # Shows exact pending values alongside the native controls.
    $Layout/Sensitivity.grab_focus() # Gives controller users an immediate adjustable control.

func _apply() -> void: # Copies bounded native values into shared settings ownership.
    MenuSettings.look_sensitivity = float($Layout/Sensitivity.value) # Applies shared look scaling.
    MenuSettings.controller_sensitivity = float($Layout/ControllerSensitivity.value)
    MenuSettings.controller_deadzone = float($Layout/ControllerDeadzone.value)
    MenuSettings.invert_look = bool($Layout/Invert.button_pressed) # Applies vertical look direction.
    MenuSettings.autosave_enabled = bool($Layout/Autosave.button_pressed) # Applies periodic saving preference.
    MenuSettings.autosave_interval = float($Layout/Interval.value) # Applies periodic save cadence.
    MenuSettings.master_volume = float($Layout/Master.value) # Applies the application mix level.
    MenuSettings.music_volume = float($Layout/Music.value) # Applies original menu ambience level.
    MenuSettings.interface_volume = float($Layout/Interface.value) # Applies interface sound level.
    var result: Error = MenuSettings.save_preferences() # Saves only the menu-owned configuration.
    $Layout/Status.text = "Settings Saved" if result == OK else "Settings Applied But Could Not Be Saved" # Distinguishes active changes from disk persistence.

func navigate(event: InputEvent) -> bool: # Supports the project's explicit controller confirm and cancellation.
    if $Bindings.visible:
        if event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("Button_A"):
            $Bindings.hide()
            $Layout/ControllerGuide.grab_focus()
            return true
        return false
    if event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel"): # Handles returning from this child screen.
        closed.emit() # Leaves pending native-control changes unapplied.
        return true # Claims cancellation locally.
    if event.is_action_pressed("Button_A"): # Activates only the focused native button or checkbox.
        var focus: Control = get_viewport().gui_get_focus_owner() # Resolves actual controller selection.
        if focus is CheckButton: # Toggles only an explicitly selected checkbox.
            (focus as CheckButton).button_pressed = not (focus as CheckButton).button_pressed # Shares native visible preference state.
        elif focus is Button: (focus as Button).pressed.emit() # Activates Apply or Back through native actions.
        return true # Avoids duplicate activation through lower handlers.
    return false # Leaves slider and directional navigation to native controls.

func _refresh_labels(_value: float = 0.0) -> void: # Shows exact native control values before the player applies changes.
    $Layout/SensitivityLabel.text = "Mouse Look  %.1f×" % float($Layout/Sensitivity.value) # Identifies the current shared look scale.
    $Layout/ControllerSensitivityLabel.text = "Controller Look  %.1f×" % float($Layout/ControllerSensitivity.value)
    $Layout/ControllerDeadzoneLabel.text = "Controller Look Deadzone  %d%%" % roundi(float($Layout/ControllerDeadzone.value) * 100.0)
    $Layout/IntervalLabel.text = "Autosave Interval  %d Seconds" % int($Layout/Interval.value) # Identifies the selected periodic save cadence.
    $Layout/MasterLabel.text = "Master Volume  %d%%" % roundi(float($Layout/Master.value) * 100.0) # Shows the full application mix preference.
    $Layout/MusicLabel.text = "Menu Music Volume  %d%%" % roundi(float($Layout/Music.value) * 100.0) # Shows the original menu ambience preference.
    $Layout/InterfaceLabel.text = "Interface Volume  %d%%" % roundi(float($Layout/Interface.value) * 100.0) # Shows the native menu feedback preference.

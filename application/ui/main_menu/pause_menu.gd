extends CanvasLayer # Owns a paused System menu independently from title startup.

const TITLE_SCENE: String = "res://application/ui/main_menu/main_menu.tscn" # Routes deliberate return to the title screen.
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player" # Reuses the player's public gameplay-input owner.
@onready var _save: SaveSystem = $"../SaveSystem" # Reuses authoritative save transactions and loading.
@onready var _browser: MenuSaveBrowser = $Root/SaveBrowser # Composes the same save browser used by the title screen.
@onready var _confirmation: ConfirmationDialog = $Confirmation # Owns return-to-title and desktop-exit consent.
var _open: bool = false # Tracks exclusive ownership of the pause overlay.
var _pending: String = "" # Retains the destination displayed by the quit confirmation.
var _catalogue: MenuSaveCatalogue # Retains detached browser scanning state.
var _task: int = -1 # Bounds save browsing to one worker.
var _preview: Image # Captures one manual-save preview before the pause overlay becomes visible.

func _ready() -> void: # Initializes editor-authored System menu controls.
    add_to_group(OddityManifest.PROMPT_GROUP) # Refreshes visible prompts when the prompt choice changes.
    refresh_prompts() # Shows the selected prompt family before first use.
    process_mode = Node.PROCESS_MODE_ALWAYS # Keeps native controls responsive while world processing is paused.
    layer = 110 # Places System controls above ordinary gameplay overlays.
    visible = false # Starts gameplay with no visible pause overlay.
    $Root/Actions/Resume.pressed.connect(_close) # Returns control to the exact running world.
    $Root/Actions/Save.pressed.connect(_manual_save) # Creates a separate manual saved point.
    $Root/Actions/Load.pressed.connect(_show_load) # Opens verified saved-game management.
    $Root/Actions/Settings.pressed.connect(_show_settings) # Opens supported persistent configuration.
    $Root/Actions/Help.pressed.connect(_show_help) # Opens concise control instructions.
    $Root/Actions/MainMenu.pressed.connect(_request_exit.bind("title")) # Confirms save-and-return to title.
    $Root/Actions/Desktop.pressed.connect(_request_exit.bind("launcher")) # Confirms return to the Oddity launcher.
    _confirmation.confirmed.connect(_exit_confirmed) # Applies the exact displayed exit destination.
    _confirmation.canceled.connect(_back) # Restores focus after declining exit.
    _browser.closed.connect(_back) # Returns from the independent save browser.
    _browser.load_requested.connect(_load_selected) # Loads only the explicitly selected saved point.
    _browser.refresh_requested.connect(_scan) # Refreshes browser state after deliberate deletion.
    $Root/Settings.closed.connect(_back) # Returns from configuration without resuming world simulation.
    $Root/Help/Panel/Layout/Back.pressed.connect(_back) # Returns from control instructions.
    MenuSettings.load_preferences() # Applies persisted preference ownership before gameplay interaction.

func _input(event: InputEvent) -> void: # Intercepts Start before the player's legacy pointer-capture handler.
    if event.is_echo() or _confirmation.visible: return # Preserves native modal ownership and rejects repeated keys.
    if event.is_action_pressed("Button_Start"): # Uses the established Escape and controller Start mapping.
        if _open: _close() # Resumes this overlay's paused world only.
        elif _save.ready_to_save and _player.is_physics_processing() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _show() # Opens only during ordinary fully loaded gameplay.
        else: return # Leaves other modal interfaces and travel ownership intact.
        get_viewport().set_input_as_handled() # Stops Start from reaching the player's old capture toggle.
        return # Stops after toggling pause ownership.
    if not _open: return # Leaves normal gameplay input unaffected while hidden.
    if _browser.visible and _browser.navigate(event): # Delegates child-screen controller actions.
        get_viewport().set_input_as_handled() # Claims completed browser navigation.
        return # Keeps browser commands outside System actions.
    if $Root/Settings.visible: # Delegates child-screen configuration navigation.
        if $Root/Settings.navigate(event): get_viewport().set_input_as_handled() # Claims completed configuration navigation.
        return # Leaves confirmation and adjustment to the focused native control.
    if event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel"): # Provides a predictable Back route.
        if _browser.visible or $Root/Settings.visible or $Root/Help.visible: _back() # Returns from child screens before resuming gameplay.
        else: _close() # Resumes the existing running world.
        get_viewport().set_input_as_handled() # Keeps cancellation outside lower gameplay handlers.
    elif event.is_action_pressed("Button_A"): # Activates the actually focused native button.
        var button: Button = get_viewport().gui_get_focus_owner() as Button # Resolves actual current focus.
        if button != null and not button.disabled: button.pressed.emit() # Shares mouse and controller action behavior.
        get_viewport().set_input_as_handled() # Prevents duplicate native activation.

func _show() -> void: # Pauses world simulation and captures one optional manual-save preview.
    _preview = get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null # Performs readback only on explicit pause opening, never periodic autosaves.
    if _preview != null: _preview.resize(480, 270, Image.INTERPOLATE_BILINEAR) # Bounds preview storage and browser decoding cost.
    _open = true # Claims exclusive System menu ownership.
    OddityManifest.claim_focus_pause() # Keeps focus return from resuming underneath this menu.
    _player.set_gameplay_input_enabled(false) # Releases pointer capture through the player's public API.
    get_tree().paused = true # Freezes world time, combat, and player simulation together.
    visible = true # Shows the editor-authored System overlay.
    _back() # Starts on the top-level System actions.

func _close() -> void: # Releases only this overlay's pause and gameplay ownership.
    if not _open: return # Avoids touching another interface's state.
    _open = false # Releases explicit pause ownership.
    visible = false # Removes System controls from focus traversal.
    get_tree().paused = false # Resumes the existing world after the overlay closes.
    _player.set_gameplay_input_enabled(true) # Restores normal gameplay pointer capture.
    _preview = null # Releases the optional manual-save image.

func _back() -> void: # Returns child screens to the top-level System menu.
    _pending = "" # Clears an unused exit request.
    _browser.visible = false # Removes save-browser controls from focus.
    $Root/Settings.visible = false # Removes preference controls from focus.
    $Root/Help.visible = false # Removes help controls from focus.
    $Root/Actions.visible = true # Restores the vertical System actions.
    $Root/Actions/Resume.grab_focus() # Makes returning to gameplay the default safe action.

func _manual_save() -> void: # Creates an independent saved point without replacing earlier manual saves.
    var slot: String = "manual_%d_%d" % [Time.get_unix_time_from_system() * 1000.0, Time.get_ticks_usec()] # Supplies a unique constrained saved-point identity.
    if not _save.save_slot(slot): # Reuses the existing verified recoverable file transaction.
        $Root/Status.text = _save.status # Keeps failures visible while gameplay remains paused.
        return # Preserves all preceding progress.
    $Root/Status.text = "Game Saved" # Confirms actual durable save completion.
    if _preview != null: # Keeps thumbnails optional for headless and failed readback environments.
        var result: Error = _preview.save_png(_save.folder.path_join(slot + ".png")) # Stores only an explicit manual-save preview.
        if result != OK: $Root/Status.text = "Game Saved Without Preview" # Separates optional image failure from durable gameplay saving.

func _show_load() -> void: # Opens save management while retaining the paused running world.
    $Root/Actions.visible = false # Removes System actions from active focus.
    _browser.visible = true # Shows the shared browser composition.
    _scan() # Validates actual saved files asynchronously.

func _scan() -> void: # Refreshes browser data without blocking paused UI frames.
    if _task >= 0: return # Coalesces duplicate refresh requests.
    $Root/Status.text = "Checking Saved Games" # Reports pending file work honestly.
    _browser.present([]) # Clears stale rows while disk validation runs.
    _catalogue = MenuSaveCatalogue.new() # Gives the worker privately owned results.
    _task = WorkerThreadPool.add_task(_catalogue.run, false, "Pause Save Catalogue") # Moves JSON validation outside UI processing.
    if _task < 0: _catalogue.run(); _catalogue_ready() # Completes a safe fallback when worker submission fails.

func _process(_delta: float) -> void: # Joins completed file work while the world is paused.
    if _task >= 0 and WorkerThreadPool.is_task_completed(_task): # Reads worker results only after completion.
        WorkerThreadPool.wait_for_task_completion(_task) # Synchronizes detached result ownership.
        _task = -1 # Releases the completed task identity.
        _catalogue_ready() # Publishes the verified catalogue.

func _catalogue_ready() -> void: # Updates only the currently open save browser.
    if _open and _browser.visible: _browser.present(_catalogue.entries) # Retains child-screen focus after asynchronous work.
    _catalogue = null # Releases completed private scan state.
    $Root/Status.text = "" # Clears the completed scanning notice.

func _load_selected(entry: Dictionary) -> void: # Stages a verified selected load while preserving unsaved current progress.
    _pending = "load" # Identifies this operation separately from quitting.
    _confirmation.set_meta("selected_save", entry.duplicate()) # Retains the exact displayed selection while consent is pending.
    _confirmation.title = "Load Game" # Labels the deliberate progress replacement.
    _confirmation.dialog_text = "Load The Selected Save From %s?\nUnsaved Progress Will Be Lost." % entry.name # Makes loss of unsaved current progress explicit.
    _confirmation.popup_centered(Vector2i(500, 170)) # Uses native modal consent controls.

func _show_settings() -> void: # Opens only preferences implemented by this game.
    $Root/Actions.visible = false # Removes top-level controls from focus.
    $Root/Settings.visible = true # Shows native configuration controls.
    $Root/Settings.present() # Reflects the current persisted preference state.

func _show_help() -> void: # Opens concise controls and save guidance.
    $Root/Actions.visible = false # Keeps top-level actions outside child-screen focus.
    $Root/Help.visible = true # Displays authored control instructions.
    $Root/Help/Panel/Layout/Back.grab_focus() # Supplies an immediate controller return action.

func _request_exit(destination: String) -> void: # Presents the exact requested save-and-exit destination.
    _pending = destination # Retains whether consent refers to title or desktop.
    _confirmation.title = "Main Menu" if destination == "title" else "Quit To Launcher" # Names the actual selected destination.
    _confirmation.dialog_text = "Save And Return To The Main Menu?" if destination == "title" else "Save, Open Oddity Launcher, And Quit Wyrdlands?" # Makes the save operation and exit destination explicit.
    _confirmation.popup_centered(Vector2i(460, 150)) # Shows native modal confirmation.

func _exit_confirmed() -> void: # Applies the pending load or save-and-exit exactly once.
    if _pending == "load": # Replaces current progress only after explicit consent.
        var entry: Dictionary = _confirmation.get_meta("selected_save", {}) # Resolves the displayed save identity.
        _save.finish_pending_save() # Joins disk writes before inspecting another saved point.
        var previous_folder: String = _save.folder # Retains current progress ownership if validation fails.
        _save.folder = str(entry.get("folder", "")) # Selects the catalogue-owned playthrough for loading.
        if not _save.load_slot(str(entry.get("slot", ""))): # Reuses validation and scene-reload behavior.
            _save.folder = previous_folder # Preserves the current playthrough after rejected loading.
            $Root/Status.text = _save.status # Shows the actual safe failure.
            _pending = "" # Prevents stale repeated consent.
            return # Keeps the running world paused and recoverable.
        get_tree().paused = false # Lets the deferred game reload and new startup proceed.
        _pending = "" # Consumes the staged load request.
        return # Avoids a separate save-and-exit transaction.
    if _pending not in ["title", "launcher"]: return # Rejects stale confirmation without an exit destination.
    if not _save.save_slot("current"): # Requires verified saving before leaving the running world.
        $Root/Status.text = "Could Not Save — " + _save.status # Keeps the recoverable running world available after disk failure.
        _pending = "" # Requires a fresh deliberate exit request after failure.
        return # Leaves gameplay progress intact instead of exiting silently.
    var destination: String = _pending # Retains the consented destination before clearing state.
    _pending = "" # Makes repeated consent harmless.
    if destination == "launcher":
        var launcher_path: String = OddityManifest.launcher_path_for(OS.get_executable_path())
        if not FileAccess.file_exists(launcher_path):
            $Root/Status.text = "Oddity Launcher Not Found — Game Still Open"
            return
        if OS.create_process(launcher_path, [], false) <= 0:
            $Root/Status.text = "Could Not Start Oddity Launcher — Game Still Open"
            return
        get_tree().quit()
        return
    var tree: SceneTree = get_tree() # Retains tree ownership before scene replacement removes this controller.
    var result: Error = tree.change_scene_to_file(TITLE_SCENE) # Returns to the independent title scene.
    if result != OK: $Root/Status.text = "Game Saved But Could Not Open Main Menu" # Retains the paused current world when scene loading fails.
    else: tree.paused = false # Permits the incoming title scene to initialize through the retained tree reference.

func _exit_tree() -> void: # Joins any private catalogue before releasing the pause owner.
    if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task) # Keeps detached file work inside its owner lifetime.

func refresh_prompts() -> void: # Rewrites the help screen in the selected prompt family.
    $Root/Help/Panel/Layout/Text.text = OddityManifest.prompt("Left Stick  Move\nRight Stick  Look\nStart  System Menu\nSave And Load Are In This Menu", "W / A / S / D  Move\nMouse Or I / J / K / L  Look\nEsc  System Menu\nF5  Quick Save\nF9  Quick Load") + "\n\nUse Save To Keep A Separate Manual Saved Point.\nContinue Resumes The Newest Usable Save.\nNew Creates A Separate Playthrough.\nLoad Lets You Choose Or Delete Saved Points.\n\nAutosaves And Quick Saves Stay In Their Playthrough."

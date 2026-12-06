extends Control # Owns title-menu state without instantiating world gameplay.

const GAME_SCENE: String = "res://application/game/game.tscn" # Retains the existing world entry point behind deliberate menu actions.
const INTRO_SCENE: String = "res://application/ui/intro/intro_video.tscn" # Routes confirmed new playthroughs through the Wyrd introduction before gameplay.
@onready var _actions: VBoxContainer = $Menu/Actions # Owns the sparse Skyrim-style action column.
@onready var _browser: MenuSaveBrowser = $SaveBrowser # Owns save selection independently from title actions.
@onready var _credits: Control = $Credits # Presents attribution through an authored scrolling panel.
@onready var _notice: Label = $Notice # Reports catalogue progress and safe transition failures.
@onready var _confirmation: ConfirmationDialog = $Confirmation # Owns deliberate new, load, and quit consent.
@onready var _name_field: LineEdit = $Confirmation/Content/PlaythroughName # Captures a readable new-playthrough identity.
@onready var _audio: Node = $MenuAudio # Owns original ambience and selection feedback.
var _catalogue: MenuSaveCatalogue # Retains the detached catalogue while its worker runs.
var _task: int = -1 # Bounds catalogue work to one outstanding scan.
var _entries: Array[Dictionary] = [] # Retains joined summaries for Continue and Load.
var _pending: String = "" # Identifies the consented menu action.
var _pending_save: Dictionary = {} # Holds only the chosen load identity until confirmation.
var _credits_scroll: float = 0.0 # Retains fractional scroll progress independently from frame rate.
var _transitioning: bool = false # Prevents duplicate scene changes from repeated activation.

func _ready() -> void: # Initializes local menu ownership and scans saves without starting the world.
    add_to_group(OddityManifest.PROMPT_GROUP) # Refreshes visible prompts when the prompt choice changes.
    refresh_prompts() # Shows the selected prompt family before first use.
    _confirmation.window_input.connect(_dialog_input) # Lets a controller accept the suggested playthrough name.
    get_tree().paused = false # Recovers from returning out of a paused game.
    get_tree().auto_accept_quit = false # Routes window closure through the menu confirmation.
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # Gives mouse users immediate access to native controls.
    $Menu/Actions/Continue.pressed.connect(_continue) # Resumes the newest verified saved point.
    $Menu/Actions/New.pressed.connect(_new) # Offers a separate playthrough without replacing old progress.
    $Menu/Actions/Load.pressed.connect(_show_load) # Opens the save browser without changing game state.
    $Menu/Actions/Credits.pressed.connect(_show_credits) # Opens the independent attribution destination.
    $Menu/Actions/Quit.pressed.connect(_quit) # Confirms desktop exit deliberately.
    $Credits/Panel/Layout/Back.pressed.connect(_back) # Restores title focus from credits.
    _browser.closed.connect(_back) # Restores title focus from saved games.
    _browser.load_requested.connect(_choose_load) # Receives one exact browser-selected saved point.
    _browser.refresh_requested.connect(_scan) # Rebuilds actual availability after deletion.
    _confirmation.confirmed.connect(_confirmed) # Applies only the displayed action after consent.
    _confirmation.canceled.connect(_restore_focus) # Restores menu navigation after refusal.
    for child: Node in _actions.get_children(): # Adds consistent mouse and keyboard focus feedback.
        var button: Button = child as Button # Resolves editor-authored action controls.
        button.mouse_entered.connect(_hover.bind(button)) # Gives mouse selection the same visual focus as controller input.
        button.focus_entered.connect(_audio.feedback) # Shares the reusable original selection sound.
    _scan() # Starts one asynchronous verified save catalogue.

func _scan() -> void: # Refreshes available saves without blocking menu frames.
    if _task >= 0: return # Coalesces concurrent refresh requests.
    _notice.text = "Checking Saved Games" # Reports asynchronous work without claiming completion.
    $Menu/Actions/Continue.disabled = true # Prevents loading against stale catalogue results.
    $Menu/Actions/Load.disabled = true # Prevents opening an incomplete catalogue.
    _catalogue = MenuSaveCatalogue.new() # Gives the worker private owned results.
    _task = WorkerThreadPool.add_task(_catalogue.run, false, "Menu Save Catalogue") # Moves validation and JSON parsing outside the UI frame.
    if _task < 0: # Handles an unavailable worker without leaving the menu unusable.
        _catalogue.run() # Completes a safe synchronous fallback when scheduling fails.
        _catalogue_ready() # Applies the same completed-result path.

func _process(delta: float) -> void: # Polls only pending work and active credits scrolling.
    if _task >= 0 and WorkerThreadPool.is_task_completed(_task): # Observes completion before reading private results.
        WorkerThreadPool.wait_for_task_completion(_task) # Joins the task before consuming its buffers.
        _task = -1 # Releases the completed worker identity.
        _catalogue_ready() # Publishes actual saved-game availability.
    if _credits.visible and not bool(OddityManifest.settings.get("reduce_motion", false)): # Limits attribution animation to its visible child screen.
        var scroll: ScrollContainer = $Credits/Panel/Layout/Scroll # Resolves the native credits scrolling container.
        _credits_scroll += delta * 32.0 # Advances attribution at a stable rate across display refresh rates.
        if _credits_scroll >= 1.0: # Applies only completed pixel increments to the native scroll container.
            scroll.scroll_vertical += int(_credits_scroll) # Retains manual scroll ownership while auto-scrolling slowly.
            _credits_scroll -= floorf(_credits_scroll) # Keeps the fractional remainder for the next frame.

func _catalogue_ready() -> void: # Shares one joined result between Continue and Load.
    _entries = _catalogue.entries # Retains lightweight immutable summaries.
    _catalogue = null # Releases the completed job after publication.
    var latest: Dictionary = _latest() # Resolves the newest usable saved point.
    $Menu/Actions/Continue.disabled = latest.is_empty() # Requires a validated save before enabling resume.
    $Menu/Actions/Load.disabled = _entries.is_empty() # Still permits management when only damaged saves exist.
    _notice.text = "" if not latest.is_empty() else "No Saved Games" if _entries.is_empty() else "No Usable Saved Games" # Explains empty and invalid-only states distinctly.
    if _browser.visible: _browser.present(_entries) # Refreshes a still-open browser after disk changes.
    elif not _credits.visible: _restore_focus() # Selects an available initial action.

func _latest() -> Dictionary: # Finds the first usable newest-first entry.
    for entry: Dictionary in _entries: # Skips broken newer files without destroying them.
        if bool(entry.valid): return entry # Supplies one verified resume destination.
    return {} # Reports no usable progress on a fresh installation.

func _hover(button: Button) -> void: # Synchronizes pointer hover with visible native selection.
    if not button.disabled and not _confirmation.visible: button.grab_focus() # Keeps unavailable actions outside active focus.

func _continue() -> void: # Confirms the newest verified saved point.
    var latest: Dictionary = _latest() # Uses the same ordering as the save browser.
    if not latest.is_empty(): _choose_load(latest) # Shares validation and confirmation across both entry points.

func _new() -> void: # Presents separate-playthrough consent and naming.
    _pending = "new" # Retains the exact displayed action.
    _pending_save.clear() # Releases any preceding load identity.
    _confirmation.get_node("Content").visible = true # Shows the editor-authored named-playthrough form only for new setup.
    _name_field.visible = true # Shows naming only for new-playthrough setup.
    _name_field.text = "New Playthrough" # Supplies an editable readable identity.
    _confirmation.title = "New Game" # Gives the native modal a clear action label.
    _confirmation.dialog_text = "" # Leaves the native message area empty while the composed naming form is active.
    _confirmation.popup_centered(Vector2i(470, 210)) # Opens a bounded native modal.
    _name_field.grab_focus() # Lets keyboard users name the playthrough immediately.
    _name_field.select_all() # Makes replacing the suggested name easy.

func _choose_load(entry: Dictionary) -> void: # Retains and displays the exact selected saved point.
    if _transitioning: return # Rejects duplicate transitions.
    _pending = "load" # Identifies the consented gameplay transition.
    _pending_save = entry.duplicate() # Keeps selection stable while the modal is open.
    _confirmation.get_node("Content").visible = false # Removes new-playthrough form controls from load consent.
    _name_field.visible = false # Leaves naming outside load confirmation.
    _confirmation.title = "Load Game" # Labels the actual operation.
    _confirmation.dialog_text = "Load The Selected Save From %s?" % entry.name # Names the selected playthrough.
    _confirmation.popup_centered(Vector2i(470, 150)) # Uses native modal focus and navigation.

func _show_load() -> void: # Opens verified save management without starting gameplay.
    _actions.visible = false # Removes hidden title actions from focus traversal.
    _browser.visible = true # Displays the editor-authored browser composition.
    _browser.present(_entries) # Supplies completed lightweight summaries.

func _show_credits() -> void: # Opens a separate attribution screen.
    _actions.visible = false # Keeps underlying title actions outside focus.
    _credits.visible = true # Displays the scrolling credit destination.
    $Credits/Panel/Layout/Scroll.scroll_vertical = 0 # Starts attribution from its beginning.
    $Credits/Panel/Layout/Back.grab_focus() # Gives controller users an immediate return action.

func _back() -> void: # Restores the top-level menu without changing progress.
    _browser.visible = false # Removes the browser from active focus traversal.
    _credits.visible = false # Stops credit scrolling.
    _actions.visible = true # Restores the sparse top-level actions.
    _restore_focus() # Selects an available title action.

func _restore_focus() -> void: # Restores keyboard and controller navigation after closing child screens.
    _pending = "" # Releases unused confirmation identity.
    _pending_save.clear() # Releases unused save selection.
    if _browser.visible: $SaveBrowser/Layout/Body/Saves.grab_focus() # Returns to the actual saved-game list.
    elif _credits.visible: $Credits/Panel/Layout/Back.grab_focus() # Keeps attribution navigation in its child screen.
    else: # Chooses a usable top-level action.
        var button: Button = $Menu/Actions/New if $Menu/Actions/Continue.disabled else $Menu/Actions/Continue # Selects New on a fresh installation and Continue otherwise.
        button.grab_focus() # Displays native keyboard and controller focus.

func _quit() -> void: # Routes application exit through explicit consent.
    _pending = "quit" # Records the operation shown in the native modal.
    _confirmation.get_node("Content").visible = false # Removes new-playthrough form controls from exit consent.
    _name_field.visible = false # Keeps playthrough naming outside desktop exit.
    _confirmation.title = "Quit To Launcher" # Labels the actual destination.
    _confirmation.dialog_text = "Quit Wyrdlands And Return To Oddity Launcher?" # Makes application exit reviewable.
    _confirmation.popup_centered(Vector2i(420, 140)) # Opens native confirmation controls.

func _confirmed() -> void: # Applies only the pending action while guarding repeated input.
    if _transitioning: return # Rejects stale repeated confirmation.
    if _pending == "quit": _quit_to_launcher(); return # Leaves only after deliberate consent.
    if _pending == "new": # Prepares a clean separately saved playthrough.
        var folder: String = MenuSaveCatalogue.new_playthrough(_name_field.text) # Creates the new destination without overwriting old saves.
        if folder.is_empty(): _notice.text = "Could Not Create New Playthrough"; _restore_focus(); return # Keeps the title menu active after disk failure.
        GameSessionRequest.folder = folder # Supplies the destination to the existing gameplay save owner.
        GameSessionRequest.new_game = true # Bypasses automatic legacy-slot resume for this one startup.
        GameSessionRequest.slot = "" # Removes any stale previous load request.
    elif _pending == "load": # Revalidates disk contents at the exact point of scene transition.
        var folder: String = str(_pending_save.get("folder", "")) # Resolves the retained catalogue destination.
        var slot: String = str(_pending_save.get("slot", "")) # Resolves the retained saved point.
        var path: String = folder.path_join(slot + ".json") # Forms the constrained selected file path.
        if not MenuSaveCatalogue.is_safe_slot(slot) or (SaveFileJob.read_file(path).is_empty() and SaveFileJob.read_file(path + ".bak").is_empty()): # Detects files changed after catalogue scanning.
            _notice.text = "The Selected Save Is No Longer Usable" # Reports a stale or damaged selection without starting a new game silently.
            _restore_focus() # Returns to the actual selected child screen.
            _scan() # Refreshes current file availability.
            return # Leaves all previous progress intact.
        GameSessionRequest.new_game = false # Keeps restored gameplay on the explicit load path.
        GameSessionRequest.folder = folder # Preserves the selected playthrough destination for future saves.
        GameSessionRequest.slot = slot # Restores the exact selected saved point.
    else: return # Rejects stale confirmation without an active action.
    var target_scene: String = INTRO_SCENE if _pending == "new" else GAME_SCENE # Sends only fresh playthroughs through the cinematic while loads remain immediate.
    _transitioning = true # Locks all further title activation before changing scenes.
    _notice.text = "Loading Introduction" if _pending == "new" else "Loading World" # Reports the actual next transition.
    var result: Error = get_tree().change_scene_to_file(target_scene) # Enters either the intro or gameplay only after an explicit choice.
    if result != OK: # Recovers from an unavailable transition scene.
        _transitioning = false # Makes the title menu interactive again.
        GameSessionRequest.new_game = false # Clears the rejected transition intent.
        GameSessionRequest.slot = "" # Prevents later accidental loading of the rejected selection.
        GameSessionRequest.folder = "" # Releases the rejected gameplay destination.
        _notice.text = "Could Not Open The Introduction" if _pending == "new" else "Could Not Open The Game Scene" # Reports the failed destination precisely.
        _restore_focus() # Restores native action focus.

func _input(event: InputEvent) -> void: # Handles project controller actions before native controls consume them.
    if _transitioning or _confirmation.visible or event.is_echo(): return # Preserves modal ownership and suppresses repeated activation.
    if _browser.visible and _browser.navigate(event): # Lets the independent browser resolve its own controller actions.
        get_viewport().set_input_as_handled() # Keeps browser commands away from title actions.
        return # Stops after child-screen input handling.
    if event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel"): # Provides a consistent return or quit route.
        if _credits.visible or _browser.visible: _back() # Returns from child screens before considering exit.
        else: _quit() # Confirms application exit from the top level.
        get_viewport().set_input_as_handled() # Claims the explicit cancellation event.
    elif event.is_action_pressed("Button_A"): # Activates the currently focused native menu button.
        var button: Button = get_viewport().gui_get_focus_owner() as Button # Reads actual selection ownership.
        if button != null and not button.disabled: button.pressed.emit() # Shares mouse and controller activation behavior.
        get_viewport().set_input_as_handled() # Avoids activating the same control through a second input path.

func _notification(what: int) -> void: # Confirms window closure while no world save owner is active.
    if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready(): _quit() # Routes title-screen window close through native consent.

func _exit_tree() -> void: # Joins private catalogue work before releasing the menu owner.
    if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task) # Prevents a detached job from outliving its owner.

func refresh_prompts() -> void: # Applies the prompt family and motion preference to the title screen.
    $Hints.text = OddityManifest.prompt("Left Stick  Navigate     A  Select     B  Back", "W / S Or Arrows  Navigate     Enter / Space  Select     Esc  Back")
    ($Background.material as ShaderMaterial).set_shader_parameter("motion", 0.0 if bool(OddityManifest.settings.get("reduce_motion", false)) else 1.0)

func _dialog_input(event: InputEvent) -> void: # Confirms new-playthrough setup while the name field holds controller focus.
    if event is InputEventJoypadButton and event.is_action_pressed("Button_B"): # B cancels any confirmation.
        _confirmation.set_input_as_handled()
        _confirmation.hide()
        _restore_focus()
        return
    if _pending == "new" and _name_field.has_focus() and event is InputEventJoypadButton and event.is_action_pressed("Button_A"):
        _confirmation.set_input_as_handled()
        _confirmation.hide()
        _confirmed()

func _quit_to_launcher() -> void: # Closes only once Oddity Launcher has really started.
    var path: String = OddityManifest.launcher_path_for(OS.get_executable_path())
    if FileAccess.file_exists(path) and OS.create_process(path, [], false) > 0:
        get_tree().quit()
        return
    _restore_focus() # Keeps the title menu usable.
    _notice.text = "Oddity Launcher Not Found — Game Still Open"

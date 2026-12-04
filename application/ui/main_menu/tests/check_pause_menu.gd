extends SceneTree # Exercises real pause ownership and saving without generating terrain or NPCs.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolves the repository's existing equipment and actor dependency ordering.
const PAUSE: PackedScene = preload("res://application/ui/main_menu/pause_menu.tscn") # Loads the actual editor-authored System composition.

class FixturePlayer extends FirstPersonPlayer: # Keeps player input ownership real while excluding world movement from the fixture.
    func _physics_process(_delta: float) -> void: pass # Prevents terrain queries in this isolated composition.

class FixtureSave extends SaveSystem: # Reuses real validated save transactions with detached fixture state.
    func snapshot() -> Dictionary: # Supplies production-valid state without requiring a streamed world.
        return {"position":Vector3(10,20,30),"yaw":0.0,"pitch":0.0,"inventory":[],"equipment":"","vitals":[100.0,100.0,100.0,100.0,100.0,100.0],"time":12.0,"time_speed":1.0,"loot":{},"shrines":{},"starting_pair":null,"active_pair":null} # Exercises production encoding and persistence with bounded plain data.

func _initialize() -> void: # Starts fixture setup after the tree is ready.
    _run.call_deferred() # Uses ordinary native control and node initialization.

func _run() -> void: # Checks input ownership, manual slots, settings, and save-before-title exit.
    assert(GAME != null) # Requires the normal game composition to compile alongside the new menu.
    var folder: String = MenuSaveCatalogue.new_playthrough("Pause Menu Test") # Creates a unique isolated disposable playthrough.
    assert(not folder.is_empty()) # Requires setup success before any save mutation.
    var game: Node3D = Node3D.new() # Owns only the isolated components exercised here.
    var dynamic: Node3D = Node3D.new() # Matches the production player-owner path.
    dynamic.name = "DynamicEntities" # Preserves editor-authored pause-controller lookup.
    game.add_child(dynamic) # Composes the fixture before initializing native references.
    var player: FixturePlayer = FixturePlayer.new() # Uses real gameplay-input ownership without world motion.
    player.name = "Player" # Preserves the production player path.
    var vitals: PlayerVitals = PlayerVitals.new() # Supplies the player's authoritative resource reference.
    vitals.name = "PlayerVitals" # Matches the player's composed resource-owner path.
    player.add_child(vitals) # Composes live resource ownership before readiness.
    var shape: CollisionShape3D = CollisionShape3D.new() # Supplies the player's required collider reference.
    shape.name = "CollisionShape3D" # Matches the authored player collider path.
    shape.shape = CapsuleShape3D.new() # Uses a real collision resource in the fixture.
    player.add_child(shape) # Completes the player's required collider composition.
    var head: Node3D = Node3D.new() # Owns the player's local camera orientation.
    head.name = "Head" # Matches the authored player camera-parent path.
    var camera: Camera3D = Camera3D.new() # Supplies the real camera reference used by the player.
    camera.name = "Camera3D" # Matches the authored player view path.
    head.add_child(camera) # Composes the view before player readiness.
    player.add_child(head) # Completes the player's required view composition.
    dynamic.add_child(player) # Installs real gameplay-input ownership.
    var saves: FixtureSave = FixtureSave.new() # Uses the actual recoverable disk transaction implementation.
    saves.name = "SaveSystem" # Preserves the production pause-controller save path.
    saves.folder = folder # Restricts all test saves to the unique disposable playthrough.
    game.add_child(saves) # Composes the save owner before pause readiness.
    var pause: CanvasLayer = PAUSE.instantiate() as CanvasLayer # Instantiates the actual System UI controller.
    game.add_child(pause) # Resolves its real sibling references during normal readiness.
    root.add_child(game) # Starts only the isolated gameplay and UI composition.
    current_scene = game # Gives save-before-title transition actual scene ownership.
    saves.ready_to_save = true # Marks the detached fixture snapshot as ready for real save transactions.
    var start: InputEventAction = InputEventAction.new() # Exercises the production Start action route.
    start.action = &"Button_Start" # Uses the user's established controller action identity.
    start.pressed = true # Supplies one deliberate activation event.
    if DisplayServer.get_name() == "headless": pause.call("_show") # Exercises the actual ownership route when headless display cannot capture the pointer.
    else: pause.call("_input", start) # Exercises the production Start handler on display-backed runs.
    assert(paused and pause.visible and not player._gameplay_input_enabled) # Freezes the world and transfers input ownership together.
    pause.call("_manual_save") # Exercises actual separate manual-slot persistence while paused.
    var catalogue: MenuSaveCatalogue = MenuSaveCatalogue.new(folder) # Scans only this unique fixture's actual files.
    catalogue.run() # Verifies the saved state through production semantic validation.
    assert(catalogue.entries.size() == 1 and catalogue.entries[0].valid) # Requires durable valid manual saving.
    assert(str(catalogue.entries[0].slot).begins_with("manual_")) # Keeps manual progress independent from periodic and quick slots.
    pause.call("_show_settings") # Opens the actual persistent-settings child composition.
    assert(pause.get_node("Root/Settings").visible) # Makes implemented settings reachable from System actions.
    assert(is_equal_approx(float(pause.get_node("Root/Settings/Layout/Scroll/Rows/Sensitivity").value), MenuSettings.look_sensitivity)) # Reflects authoritative look scaling in native controls.
    pause.call("_back") # Returns child-screen ownership to the System action list.
    pause.call("_close") # Releases the actual pause owner through its normal route.
    assert(not paused and not pause.visible and player._gameplay_input_enabled) # Restores simulation and gameplay ownership together.
    GameSessionRequest.folder = folder # Stages explicit title-to-world destination ownership.
    GameSessionRequest.new_game = true # Exercises deliberate fresh startup instead of implicit resume.
    assert(saves.prepare().is_empty()) # Skips previous progress when a fresh playthrough is requested.
    assert(GameSessionRequest.folder.is_empty() and not GameSessionRequest.new_game) # Consumes transient startup intent exactly once.
    saves.ready_to_save = true # Restores the fixture's valid snapshot readiness.
    pause.call("_show") # Reopens the running-world System menu.
    pause.call("_request_exit", "title") # Makes the exact save-and-return destination reviewable.
    pause.get_node("Confirmation").hide() # Closes the fixture modal before applying deliberately consented behavior.
    pause.call("_exit_confirmed") # Exercises actual verified-save-before-title transition.
    await process_frame # Lets the deferred scene replacement complete.
    await process_frame # Lets the independent title menu initialize and claim ownership.
    assert(current_scene.name == "MainMenu" and not paused) # Returns to a responsive title rather than a paused or auto-resumed world.
    assert(not SaveFileJob.read_file(folder.path_join("current.json")).is_empty()) # Requires the running progress to be saved before exit.
    catalogue.run() # Refreshes exact disposable fixture identities for bounded cleanup.
    for entry: Dictionary in catalogue.entries: assert(MenuSaveCatalogue.remove_entry(entry) == OK) # Removes only verified fixture saved points and their backups.
    DirAccess.remove_absolute(folder.path_join("profile.cfg")) # Removes disposable playthrough presentation metadata.
    DirAccess.remove_absolute(folder) # Removes only the empty unique fixture directory.
    print("PAUSE MENU CHECKS PASSED") # Reports successful actual UI ownership and persistence integration.
    quit() # Ends the fixture without starting terrain or NPC streaming.

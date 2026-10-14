extends SceneTree # Exercises actual title controls and save catalogue behavior without spawning terrain.

var _fixture: String = "" # Retains one uniquely created test playthrough for bounded cleanup.

func _initialize() -> void: # Starts checks after the scene-tree root is ready.
    _run.call_deferred() # Allows native controls and resources to initialize normally.

func _run() -> void: # Validates preservation, recovery, selection, and empty startup behavior.
    assert(not MenuSaveCatalogue.is_safe_slot("../current")) # Rejects traversal before any disk operation.
    assert(not MenuSaveCatalogue.is_safe_slot("other")) # Rejects unrelated arbitrary save identities.
    assert(MenuSaveCatalogue.is_safe_slot("manual_123")) # Accepts a constrained generated manual identity.
    _fixture = MenuSaveCatalogue.new_playthrough("Menu Test Playthrough") # Creates a unique disposable session without touching preceding progress.
    assert(not _fixture.is_empty()) # Requires actual successful setup before further file operations.
    var state: Dictionary = {"position":Vector3(10, 20, 30),"yaw":0.0,"pitch":0.0,"inventory":[],"equipment":"","vitals":[50.0,100.0,70.0,100.0,30.0,100.0],"time":12.5,"time_speed":1.0,"loot":{},"shrines":{},"starting_pair":null,"active_pair":null} # Supplies a production-valid primitive gameplay snapshot.
    var envelope: Dictionary = {"version":SaveFormat.VERSION,"world_seed":WorldGenerationIdentity.SEED,"generation_version":WorldGenerationIdentity.REVISION,"saved_unix_ms":1000,"state":SaveCodec.encode(state)} # Uses the real production codec and compatibility identity.
    assert(SaveFileJob.write_file(_fixture, "current", envelope).is_empty()) # Writes through the real verified save transaction.
    assert(SaveFileJob.write_file(_fixture, "current", envelope).is_empty()) # Creates a verified previous-save backup.
    envelope["saved_unix_ms"] = 1001 # Distinguishes successive saves independently from coarse filesystem timestamps.
    assert(SaveFileJob.write_file(_fixture, "manual_123", envelope).is_empty()) # Preserves a separate manual saved point.
    var corrupt: FileAccess = FileAccess.open(_fixture.path_join("current.json"), FileAccess.WRITE) # Targets only the unique disposable test primary.
    corrupt.store_string("Broken Test Primary") # Exercises backup fallback through a genuinely unreadable primary.
    corrupt.close() # Releases the writer before validation starts.
    var job: MenuSaveCatalogue = MenuSaveCatalogue.new(_fixture) # Scans only the isolated fixture destination.
    job.run() # Exercises actual production semantic file validation.
    assert(job.entries.size() == 2) # Deduplicates primary and backup into one displayed saved point.
    assert(job.entries[0].slot == "manual_123") # Chooses the genuinely newest precise saved point for Continue.
    for entry: Dictionary in job.entries: # Checks preservation and exact loaded state summaries.
        assert(entry.valid) # Requires valid recovery or primary semantics for both fixtures.
        assert("World Time 12:30" in str(entry.details)) # Shows actual saved clock data rather than invented metadata.
        if entry.slot == "current": assert("Recovered From Backup" in str(entry.details)) # Makes backup recovery visible before loading.
    var scene: PackedScene = load("res://application/ui/main_menu/main_menu.tscn") as PackedScene # Loads the actual title composition independently from gameplay.
    var menu: Control = scene.instantiate() as Control # Instantiates native editor-authored UI.
    var menu_script: Script = menu.get_script() as Script # Reads authored transition constants without triggering gameplay.
    var menu_constants: Dictionary = menu_script.get_script_constant_map() # Exposes the exact scene route compiled into the title controller.
    assert(str(menu_constants.get("INTRO_SCENE", "")) == "res://application/ui/intro/intro_video.tscn") # Requires fresh New Game routing through the dedicated intro scene.
    var intro_scene: PackedScene = load("res://application/ui/intro/intro_video.tscn") as PackedScene # Loads the cinematic composition without entering the scene tree.
    assert(intro_scene != null) # Requires the New Game transition destination to remain loadable.
    var intro: Control = intro_scene.instantiate() as Control # Instantiates only authored controls so playback does not start during menu checks.
    assert(intro.get_node("VideoFrame/Video") is VideoStreamPlayer) # Requires native Godot video playback rather than an unsupported external format path.
    var intro_script: Script = intro.get_script() as Script # Reads the media contract without starting decoding.
    var intro_constants: Dictionary = intro_script.get_script_constant_map() # Exposes the exact native media path compiled into the cinematic controller.
    assert(str(intro_constants.get("INTRO_VIDEO_PATH", "")) == "res://media/Wyrd.ogv") # Requires the Godot-supported Ogg Theora playback copy.
    assert(ResourceLoader.exists("res://media/Wyrd.ogv")) # Requires the intro media resource to exist in the imported project.
    intro.free() # Releases the isolated cinematic instance before normal title checks continue.
    root.add_child(menu) # Initializes real controller connections and background scanning.
    current_scene = menu # Gives the actual title scene normal scene ownership.
    while int(menu.get("_task")) >= 0: await process_frame # Joins real asynchronous startup catalogue work.
    assert(menu.get_node("Menu/Actions").get_child_count() == 5) # Keeps the intended top-level action list free of Mods and Creations.
    assert(menu.get_node_or_null("World") == null) # Keeps title startup independent from world instantiation.
    var browser: MenuSaveBrowser = menu.get_node("SaveBrowser") as MenuSaveBrowser # Exercises the actual shared browser controller.
    menu.call("_show_load") # Opens saved-game browsing through the actual title action.
    browser.present(job.entries) # Supplies only isolated verified fixture identities.
    assert(browser.get_node("Layout/Body/Saves").item_count == 2) # Displays all usable independent saved points.
    assert(not browser.get_node("Layout/Actions/Load").disabled) # Enables loading for a validated selected row.
    if DisplayServer.get_name() != "headless": # Reviews the populated browser using the actual display renderer.
        await RenderingServer.frame_post_draw # Waits until native container layout and draw commands complete.
        root.get_texture().get_image().save_png("/tmp/wyrdlands_save_browser.png") # Keeps visual QA outside deliverable files.
    browser.present([]) # Exercises the genuinely empty browser state.
    assert(browser.get_node("Layout/Actions/Load").disabled) # Prevents loading against stale selection.
    assert(browser.get_node("Layout/Actions/Delete").disabled) # Prevents deletion against stale selection.
    menu.call("_back") # Restores top-level focus without changing save intent.
    menu.call("_new") # Opens new-playthrough consent through the actual native button path.
    assert(menu.get_node("Confirmation").visible) # Requires reviewable new-game consent.
    assert((menu.get("_name_field") as LineEdit).visible) # Gives new playthroughs a readable saved identity.
    if DisplayServer.get_name() != "headless": # Reviews native modal naming layout on an actual renderer.
        await RenderingServer.frame_post_draw # Waits for modal controls to finish drawing.
        root.get_texture().get_image().save_png("/tmp/wyrdlands_new_game.png") # Keeps the dialog QA capture internal.
    menu.get_node("Confirmation").hide() # Closes the test modal without starting gameplay.
    menu.call("_restore_focus") # Exercises refusal cleanup.
    assert(GameSessionRequest.folder.is_empty() and not GameSessionRequest.new_game) # Keeps refusal from staging gameplay mutation.
    menu.call("_show_credits") # Opens the actual attribution destination.
    assert(menu.get_node("Credits").visible) # Keeps credits reachable from the title menu.
    menu.call("_back") # Restores the normal title screen after attribution.
    var settings_scene: PackedScene = load("res://application/ui/main_menu/settings_panel.tscn") as PackedScene # Loads the actual implemented preference controls.
    var settings: Control = settings_scene.instantiate() as Control # Uses the same native composition as the System screen.
    menu.add_child(settings) # Inherits the actual menu theme for layout checks.
    settings.position = Vector2(340, 60) # Places the settings panel at its authored System-screen location.
    settings.size = Vector2(600, 600) # Uses the production settings panel dimensions.
    settings.call("present") # Loads active preference values into real native controls.
    await process_frame # Allows native containers to calculate combined minimum sizes.
    assert(settings.get_combined_minimum_size().y <= 600.0) # Keeps the complete preference panel inside its authored display area.
    if DisplayServer.get_name() != "headless": # Reviews the actual settings layout on a display-backed run.
        await RenderingServer.frame_post_draw # Waits until preference controls finish drawing.
        root.get_texture().get_image().save_png("/tmp/wyrdlands_settings.png") # Keeps layout evidence outside deliverables.
    settings.free() # Releases only the isolated temporary preference panel.
    for entry: Dictionary in job.entries: assert(MenuSaveCatalogue.remove_entry(entry) == OK) # Removes only explicitly retained fixture identities and backups.
    assert(not FileAccess.file_exists(_fixture.path_join("current.json.bak"))) # Prevents deleted selected saves from reappearing through backup recovery.
    DirAccess.remove_absolute(_fixture.path_join("profile.cfg")) # Removes disposable fixture presentation metadata.
    DirAccess.remove_absolute(_fixture) # Removes only the now-empty unique fixture directory.
    if DisplayServer.get_name() != "headless": # Enables optional visual review without requiring a desktop for logic checks.
        await RenderingServer.frame_post_draw # Captures the fully rendered title screen.
        root.get_texture().get_image().save_png("/tmp/wyrdlands_main_menu.png") # Keeps the QA image outside user-facing repository artifacts.
    print("MAIN MENU CHECKS PASSED") # Reports successful production-controller and file-flow verification.
    quit() # Ends the isolated test process without starting terrain.

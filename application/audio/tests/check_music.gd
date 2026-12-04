extends SceneTree
const Director = preload("res://application/audio/music_director.gd")
const Library = preload("res://application/audio/music_library.gd")
var _failures: int = 0

func check(condition: bool, message: String) -> void:
    if not condition:
        push_error(message)
        _failures += 1

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    await process_frame
    var music := root.get_node("Music")
    check(Library.TRACKS.size() == 24, "All 24 scored contexts must be packaged")
    var cases := {
        "title": {}, "wilderness": {"playing": true},
        "death": {"playing": true, "dead": true, "siege": true, "combat": true},
        "siege": {"playing": true, "siege": true, "combat": true},
        "combat": {"playing": true, "combat": true, "room": "home"},
        "victory": {"playing": true, "victory": true},
        "stealth": {"playing": true, "suspicious": true, "dungeon": true},
        "dungeon": {"playing": true, "dungeon": true, "biome": "ice"},
        "city": {"playing": true, "city": true, "biome": "volcanic"},
        "water": {"playing": true, "water": true},
        "night": {"playing": true, "night": true},
    }
    for id: String in ["ice", "river", "volcanic", "mountains"]: cases[id] = {"playing": true, "biome": id, "night": true}
    for id: String in ["temple", "graveyard", "camp", "village"]: cases[id] = {"playing": true, "landmark": id}
    for id: String in ["home", "tavern", "shop", "castle", "wizard"]: cases[id] = {"playing": true, "room": id, "city": true}
    for expected: String in cases:
        check(Director.choose_context(cases[expected]) == expected, "Wrong context: " + expected)
    check(Director.room_context({"interior_kind": "castle"}) == "castle", "Royal keep classification")
    check(Director.room_context({"layout": HouseRecipe.Layout.WIZARD_TOWER}) == "wizard", "Wizard tower classification")
    check(Director.room_context({"business": "inn"}) == "tavern", "Inn classification")
    for business: String in SettlementBusinesses.KINDS:
        check(Director.room_context({"business": business}) == ("tavern" if business == "inn" else "shop"), "Business classification: " + business)
    var catalogue: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://media/music/catalogue.json"))
    var durations: Dictionary = {}
    for entry: Dictionary in catalogue.tracks: durations[entry.id] = float(entry.seconds)
    for id: String in Library.TRACKS:
        var stream: AudioStreamOggVorbis = Library.TRACKS[id]
        check(absf(stream.get_length() - durations[id]) < 0.1, "Imported audio differs from current score: " + id)
        check(stream.get_length() >= 180.0, "Cue below three minutes: " + id)
        check(stream.loop, "Cue must loop: " + id)
        music.play_track(id)
        var deck: AudioStreamPlayer = music._decks[music._front]
        check(deck.playing and deck.stream == stream, "Cue failed to start: " + id)
        var front: int = music._front
        music.play_track(id)
        check(music._front == front, "Repeated context restarted cue: " + id)
    music.play_track("combat")
    music.set_process(false)
    await create_timer(3.3).timeout
    check(music._decks[music._front].playing, "Crossfade stopped incoming deck")
    check(not music._decks[1 - music._front].playing, "Crossfade left old deck active")
    paused = true
    await create_timer(0.2, true).timeout
    check(music._decks[music._front].playing, "Pause stopped music")
    paused = false
    music.set_cinematic(true)
    check(not music._decks[0].playing and not music._decks[1].playing, "Cinematic overlaps score")
    music.set_cinematic(false)
    music.play_track("title")
    check(music.current_track == "title", "Score did not resume after cinematic")
    var manifest: Node = root.get_node("OddityManifest")
    manifest.call("set_setting", "music_volume", 0.0)
    check(is_zero_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music"))), "Music mute preference ignored")
    manifest.call("set_setting", "music_volume", 0.5)
    print("MUSIC_PASSED" if _failures == 0 else "MUSIC_FAILED: %d" % _failures)
    quit(0 if _failures == 0 else 1)

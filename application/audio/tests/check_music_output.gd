extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    await process_frame
    var music := root.get_node("Music")
    music.set_process(false)
    var index := AudioServer.get_bus_index("Menu Music")
    AudioServer.set_bus_mute(index, false)
    AudioServer.set_bus_volume_db(index, 0.0)
    AudioServer.set_bus_mute(0, false)
    AudioServer.set_bus_volume_db(0, 0.0)
    var capture := AudioEffectCapture.new()
    capture.buffer_length = 1.0
    AudioServer.add_bus_effect(index, capture)
    music.play_track("combat")
    music._decks[music._front].seek(25.0)
    await create_timer(3.3).timeout
    capture.clear_buffer()
    await create_timer(0.4).timeout
    var samples := capture.get_buffer(capture.get_frames_available())
    var peak := 0.0
    for sample in samples: peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
    print("MUSIC_OUTPUT_PASSED frames=%d peak=%f" % [samples.size(), peak] if peak > 0.0001 else "MUSIC_OUTPUT_FAILED")
    AudioServer.remove_bus_effect(index, 0)
    capture = null
    await create_timer(0.2).timeout
    quit(0 if peak > 0.0001 else 1)

extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")

func _initialize() -> void:
    var state: CambellAwakeningState = CambellAwakeningState.new()
    assert(state.snapshot().is_empty() and not state.learn_decree() and not state.commune())
    assert(not state.awaken("bad", Vector3.ZERO))
    assert(not state.awaken("cambell_temple:0:0", Vector3(INF, 0, 0)))
    for index: int in range(3):
        var identity: String = "cambell_temple:%d:0" % index
        assert(state.awaken(identity, Vector3(index, 2, 3)))
        assert(not state.awaken(identity, Vector3.ZERO))
        assert(state.attack_interval() == [240.0, 150.0, 90.0][index])
        var restored: CambellAwakeningState = CambellAwakeningState.new()
        restored.restore(SaveCodec.decode(JSON.parse_string(JSON.stringify(SaveCodec.encode(state.snapshot())))))
        assert(restored.snapshot() == state.snapshot())
    assert(not state.awaken("cambell_temple:9:9", Vector3.ZERO) and not state.can_commune())
    assert(state.learn_decree() and not state.learn_decree())
    assert(state.can_commune() and state.commune() and not state.commune())
    state.wave = 12
    state.unrest_remaining = 37.5
    state.watchers_seen = true
    var snapshot: Dictionary = state.snapshot()
    var copy: CambellAwakeningState = CambellAwakeningState.new()
    copy.restore(SaveCodec.decode(JSON.parse_string(JSON.stringify(SaveCodec.encode(snapshot)))))
    assert(copy.snapshot() == snapshot)
    snapshot.temples.clear()
    assert(state.temples.size() == 3)
    for invalid: Dictionary in [{"temples":[]}, {"wave":-1}, {"wave":1.5}, {"unrest_remaining":INF}, {"unrest_remaining":241}, {"counsel":false}, {"watchers_seen":"true"}, {"first_point":Vector3(NAN, 0, 0)}]:
        var bad: Dictionary = state.snapshot()
        for key: String in invalid: bad[key] = invalid[key]
        assert(not CambellAwakeningState.valid_snapshot(bad))
    var duplicate: Dictionary = state.snapshot()
    duplicate.temples[1] = duplicate.temples[0]
    assert(not CambellAwakeningState.valid_snapshot(duplicate))
    copy.restore({})
    assert(copy.snapshot().is_empty() and not copy.counsel and not copy.communed and copy.wave == 0)
    print("PASS awakening state: distinct three-temple progression, counsel, one-time communion, increasing unrest, codec round trips, bounded validation and reset")
    quit()

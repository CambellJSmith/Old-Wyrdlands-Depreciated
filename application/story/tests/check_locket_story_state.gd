extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")
## Exercise the story's ordering and save contract without loading actor scenes.

func _initialize() -> void:
    var story: LocketStoryState = LocketStoryState.new()
    assert(not story.reveal())
    assert(not story.discover_temple("cambell_temple:0:0"))
    story.meet_resident("")
    story.meet_resident("npc:resident:0:101")
    story.meet_resident("npc:resident:0:101")
    assert(story.snapshot().residents.size() == 1)
    story = _round_trip(story)
    story.meet_resident("npc:resident:0:101")
    story.meet_resident("npc:city_peasant:1:102")
    assert(story.stage == LocketStoryState.Stage.MEETING_RESIDENTS)
    story = _round_trip(story)
    story.meet_resident("npc:resident:2:103")
    assert(story.stage == LocketStoryState.Stage.ASK_RESIDENT)
    story = _round_trip(story)
    story.meet_resident("npc:resident:0:104")
    assert(not story.can_ask_resident("npc:resident:0:104"))
    assert(not story.ask_resident("npc:resident:0:101"))
    assert(story.can_ask_resident("npc:resident:2:103"))
    assert(story.ask_resident("npc:resident:2:103"))
    assert(not story.ask_resident("npc:resident:2:103"))
    story = _round_trip(story)
    assert(story.stage == LocketStoryState.Stage.SEEK_WIZARD)
    assert(story.reveal())
    story = _round_trip(story)
    assert(story.stage == LocketStoryState.Stage.REVEALED and not story.reveal())
    assert(story.temple_id.is_empty())
    assert(not story.discover_temple(""))
    assert(not story.discover_temple("x".repeat(LocketStoryState.MAX_TEMPLE_ID_LENGTH + 1)))
    assert(not story.discover_temple("cambell_temple:4:-2"))
    assert(story.royal.refuse("npc:city_king:11:900001", Vector2i.ZERO, 3, Vector3.ZERO, 0))
    assert(story.royal.alert() and story.royal.defend())
    for index: int in range(RoyalPermissionState.ZOMBIES): assert(story.royal.mark_dead(index))
    assert(story.royal.request_report() and story.royal.permit("npc:city_king:11:900001"))
    assert(story.discover_temple("cambell_temple:4:-2"))
    assert(not story.discover_temple("cambell_temple:5:-2"))
    story = _round_trip(story)
    assert(story.stage == LocketStoryState.Stage.TEMPLE_FOUND)
    assert(story.temple_id == "cambell_temple:4:-2")
    var detached: Dictionary = story.snapshot()
    detached.residents.clear()
    detached.temple_id = "changed"
    assert(story.snapshot().residents.size() == 3)
    assert(story.temple_id == "cambell_temple:4:-2")
    var legacy_revealed: Dictionary = {"stage": 3, "residents": ["a", "b", "c"]}
    assert(LocketStoryState.valid_snapshot(legacy_revealed))
    var restored_legacy: LocketStoryState = LocketStoryState.new()
    restored_legacy.restore(legacy_revealed)
    assert(restored_legacy.stage == LocketStoryState.Stage.REVEALED and restored_legacy.temple_id.is_empty())
    story.restore({})
    assert(story.stage == LocketStoryState.Stage.MEETING_RESIDENTS and story.snapshot().residents.is_empty() and story.temple_id.is_empty())
    assert(LocketStoryState.valid_snapshot({}))
    for invalid: Variant in [null, [], {"stage": 0}, {"stage": 0, "residents": "bad"},
            {"stage": -1, "residents": []}, {"stage": 5, "residents": []},
            {"stage": 0.5, "residents": []}, {"stage": "0", "residents": []},
            {"stage": INF, "residents": []}, {"stage": NAN, "residents": []},
            {"stage": 0, "residents": [""]}, {"stage": 0, "residents": [1]},
            {"stage": 0, "residents": ["a", "a"]}, {"stage": 0, "residents": ["x".repeat(257)]},
            {"stage": 1, "residents": ["a", "b"]}, {"stage": 0, "residents": ["a", "b", "c"]},
            {"stage": 3, "residents": ["a", "b", "c", "d"]},
            {"stage": 4, "residents": ["a", "b", "c"]},
            {"stage": 4, "residents": ["a", "b", "c"], "temple_id": ""},
            {"stage": 4, "residents": ["a", "b", "c"], "temple_id": 1},
            {"stage": 4, "residents": ["a", "b", "c"], "temple_id": "x".repeat(257)},
            {"stage": 3, "residents": ["a", "b", "c"], "temple_id": "cambell_temple:0:0"},
            {"stage": 0, "residents": [], "extra": true}]:
        assert(not LocketStoryState.valid_snapshot(invalid), str(invalid))
    print("PASS locket story state: distinct residents, ordered revelation and temple discovery, exact temple persistence, legacy round trips, detached snapshots and malformed-save rejection")
    quit()

func _round_trip(story: LocketStoryState) -> LocketStoryState:
    var decoded: Dictionary = SaveCodec.decode(JSON.parse_string(JSON.stringify(SaveCodec.encode(story.snapshot()))))
    assert(LocketStoryState.valid_snapshot(decoded))
    var restored: LocketStoryState = LocketStoryState.new()
    restored.restore(decoded)
    assert(restored.snapshot() == story.snapshot())
    return restored

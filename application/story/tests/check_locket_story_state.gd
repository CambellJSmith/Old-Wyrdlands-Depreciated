extends SceneTree
## Exercise the story's ordering and save contract without loading actor scenes.

func _initialize() -> void:
    var story: LocketStoryState = LocketStoryState.new()
    assert(not story.reveal())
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
    var detached: Dictionary = story.snapshot()
    detached.residents.clear()
    assert(story.snapshot().residents.size() == 3)
    story.restore({})
    assert(story.stage == LocketStoryState.Stage.MEETING_RESIDENTS and story.snapshot().residents.is_empty())
    assert(LocketStoryState.valid_snapshot({}))
    for invalid: Variant in [null, [], {"stage": 0}, {"stage": 0, "residents": "bad"},
            {"stage": -1, "residents": []}, {"stage": 4, "residents": []},
            {"stage": 0.5, "residents": []}, {"stage": "0", "residents": []},
            {"stage": INF, "residents": []}, {"stage": NAN, "residents": []},
            {"stage": 0, "residents": [""]}, {"stage": 0, "residents": [1]},
            {"stage": 0, "residents": ["a", "a"]}, {"stage": 0, "residents": ["x".repeat(257)]},
            {"stage": 1, "residents": ["a", "b"]}, {"stage": 0, "residents": ["a", "b", "c"]},
            {"stage": 3, "residents": ["a", "b", "c", "d"]}]:
        assert(not LocketStoryState.valid_snapshot(invalid), str(invalid))
    print("PASS locket story state: distinct residents, fixed third speaker, ordered transitions, JSON round trips, detached snapshots, legacy reset and malformed-save rejection")
    quit()

func _round_trip(story: LocketStoryState) -> LocketStoryState:
    var decoded: Dictionary = JSON.parse_string(JSON.stringify(story.snapshot()))
    assert(LocketStoryState.valid_snapshot(decoded))
    var restored: LocketStoryState = LocketStoryState.new()
    restored.restore(decoded)
    assert(restored.snapshot() == story.snapshot())
    return restored

extends SceneTree
## Verify native dialogue controls, streamed identities and real save/load wiring.

const GAME: PackedScene = preload("res://application/game/game.tscn")
var _folder: String = "user://locket-story-test-" + str(Time.get_ticks_usec())
var _game: Node3D
var _player: FirstPersonPlayer
var _inventory: PlayerInventory
var _story: LocketStory
var _interaction: DialogueInteraction
var _menu: DialogueMenu
var _save: SaveSystem
var _space: Node3D
var _encounters: int = 0

class HeadlessInteraction extends DialogueInteraction:
    func _gameplay_active() -> bool:
        return is_instance_valid(_player) and _player.is_physics_processing() and not _player.get_health_state().is_dead()

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    await _spawn()
    assert(_inventory.get_stack_count() == 1)
    assert(_inventory.get_stack_at(0).get_item_id() == StartingInventory.MYSTERIOUS_LOCKET_ID)
    assert(_inventory.get_stack_at(0).get_quantity() == 1)
    for definition: Array in [[7, "resident"], [7, "city_wizard"], [0, "traveller"],
            [0, "camper"], [0, "homesteader"], [9, "knight_patrol"],
            [11, "city_king"], [4, "night_ghost"], [12, "city_shadow"]]:
        var excluded: Villager = _npc(int(definition[0]), str(definition[1]), 710000 + _space.get_child_count())
        _open(excluded)
        assert(not _menu._choices.has(LocketStory.TOPIC_ID))
        _interaction.close_dialogue()
    assert(_story.snapshot().residents.is_empty())
    var first: Villager = _npc(0, "resident", 710101)
    var second: Villager = _npc(2, "resident", 710102)
    for npc: Villager in [first, first, second, first]:
        _open(npc)
        assert(not _menu._choices.has(LocketStory.TOPIC_ID))
        _interaction.close_dialogue()
    assert(_story.snapshot().residents.size() == 2)
    var unavailable: Villager = _npc(1, "resident", 710199)
    unavailable.hide()
    _player.global_position = unavailable.global_position
    assert(not _interaction.open_dialogue(unavailable))
    assert(_story.snapshot().residents.size() == 2)
    await _restart() # Counts survive a complete scene teardown and JSON reload.
    first = _npc(0, "resident", 710101)
    _open(first)
    _interaction.close_dialogue()
    assert(_story.snapshot().residents.size() == 2)
    var third: Villager = _npc(1, "city_peasant", 710103)
    _open(third)
    assert(_menu._visible_topics.front() == LocketStory.TOPIC_ID)
    assert(_story.progress.stage == LocketStoryState.Stage.ASK_RESIDENT)
    _interaction.close_dialogue() # Walking away does not advance or move the choice.
    var fourth: Villager = _npc(0, "resident", 710104)
    _open(fourth)
    assert(not _menu._choices.has(LocketStory.TOPIC_ID))
    _interaction.close_dialogue()
    _open(first)
    assert(not _menu._choices.has(LocketStory.TOPIC_ID))
    _interaction.close_dialogue()
    await _restart() # The selected third resident remains selected after re-creation.
    third = _npc(1, "city_peasant", 710103)
    _open(third)
    assert(_menu._visible_topics.front() == LocketStory.TOPIC_ID)
    assert(_inventory.remove_item(StartingInventory.MYSTERIOUS_LOCKET_ID) == 1)
    _interaction._speak(LocketStory.TOPIC_ID) # Reject stale controls if possession changes.
    assert(_story.progress.stage == LocketStoryState.Stage.ASK_RESIDENT)
    assert(_inventory.try_add_item(StartingInventory.MYSTERIOUS_LOCKET_ID, StartingInventory.MYSTERIOUS_LOCKET_NAME, StartingInventory.MYSTERIOUS_LOCKET_WEIGHT))
    _interaction._speak("work")
    assert(not _menu._choices.has(LocketStory.TOPIC_ID))
    _interaction._speak(LocketStory.TOPIC_ID)
    assert(_story.progress.stage == LocketStoryState.Stage.ASK_RESIDENT)
    _interaction._back_subject()
    (_menu._topics.get_child(0) as Button).pressed.emit()
    assert(_menu._response.text == LocketStory.RESIDENT_REPLY)
    assert(_menu._response.text.contains("wizard in town"))
    assert(_story.progress.stage == LocketStoryState.Stage.SEEK_WIZARD)
    assert(not _menu._choices.has(LocketStory.TOPIC_ID))
    assert(_interaction._path.is_empty() and not _menu._encounter.visible)
    _interaction._speak(LocketStory.TOPIC_ID)
    assert(_story.progress.stage == LocketStoryState.Stage.SEEK_WIZARD)
    _interaction.close_dialogue()
    await _restart() # The referral survives leaving the game before finding a wizard.
    var road_wizard: Villager = _npc(7, "traveller", 710201)
    _open(road_wizard)
    assert(not _menu._choices.has(LocketStory.TOPIC_ID))
    _interaction.close_dialogue()
    var wizard: Villager = _npc(7, "resident", 710202)
    _open(wizard)
    assert(_menu._visible_topics.front() == LocketStory.TOPIC_ID)
    assert(_menu._choices.has(WizardLessonService.TOPIC_ID))
    _interaction._open_wizard_lesson()
    _interaction._speak(LocketStory.TOPIC_ID)
    assert(_story.progress.stage == LocketStoryState.Stage.SEEK_WIZARD)
    _menu._decline.pressed.emit()
    assert(_menu._visible_topics.front() == LocketStory.TOPIC_ID)
    _interaction.close_dialogue()
    var city_wizard: Villager = _npc(7, "city_wizard", 710203)
    _open(city_wizard)
    assert(_menu._visible_topics.front() == LocketStory.TOPIC_ID)
    (_menu._topics.get_child(0) as Button).pressed.emit()
    assert(_menu._response.text == LocketStory.WIZARD_REPLY)
    for fact: String in ["Cambell", "god long forgotten", "old myth"]:
        assert(_menu._response.text.contains(fact))
    assert(_story.progress.stage == LocketStoryState.Stage.REVEALED)
    assert(not _menu._choices.has(LocketStory.TOPIC_ID))
    assert(_menu._choices.has(WizardLessonService.TOPIC_ID))
    assert(_inventory.get_stack_count() == 1 and _inventory.get_stack_at(0).get_quantity() == 1)
    _interaction.close_dialogue()
    await _restart()
    wizard = _npc(7, "resident", 710202)
    _open(wizard)
    assert(not _menu._choices.has(LocketStory.TOPIC_ID))
    _interaction._speak(LocketStory.TOPIC_ID)
    assert(_story.progress.stage == LocketStoryState.Stage.REVEALED)
    _interaction.close_dialogue()
    assert(_encounters == 0) # Story actions never resolve radiant events or pay rewards.
    var legacy: Dictionary = _save.snapshot()
    legacy.erase("locket_story")
    assert(SaveFileJob.valid_state(legacy))
    var malformed: Dictionary = legacy.duplicate(true)
    malformed["locket_story"] = {"stage": 3, "residents": []}
    assert(not SaveFileJob.valid_state(malformed))
    var legacy_job: SaveFileJob = SaveFileJob.new(_folder, "current", {
        "version": SaveFormat.VERSION, "world_seed": TerrainHeightSampler.WORLD_SEED,
        "generation_version": WaterBodyPlan.GENERATION_VERSION, "state": SaveCodec.encode(legacy)})
    legacy_job.run()
    assert(legacy_job.error.is_empty(), legacy_job.error)
    _game.free()
    await _spawn()
    assert(_story.progress.stage == LocketStoryState.Stage.MEETING_RESIDENTS)
    assert(_story.snapshot().residents.is_empty())
    assert(_inventory.get_stack_count() == 1 and _inventory.get_stack_at(0).get_quantity() == 1)
    _story.progress.meet_resident("old-session")
    assert(_save.save_slot())
    _game.free()
    SaveSystem.requested_new_game = true
    await _spawn()
    assert(_story.snapshot().residents.is_empty())
    assert(_inventory.get_stack_count() == 1 and _inventory.get_stack_at(0).get_quantity() == 1)
    _game.free()
    _cleanup()
    print("PASS locket story integration: native third-resident choice, repeat/streaming identity, eligibility, possession, root-only actions, wizard referral and revelation, unchanged lessons, every-stage save/load, legacy/new-game reset and save validation")
    quit()

func _spawn() -> void:
    _game = GAME.instantiate() as Node3D
    _save = _game.get_node("SaveSystem") as SaveSystem
    _save.folder = _folder
    _interaction = _game.get_node("Dialogue Interaction") as DialogueInteraction
    _interaction.set_script(HeadlessInteraction) # Match the existing dialogue test's display-only adaptation.
    root.add_child(_game)
    while not _save.ready_to_save:
        await physics_frame
    _player = _game.get_node("DynamicEntities/Player") as FirstPersonPlayer
    _inventory = _player.get_node("PlayerInventory") as PlayerInventory
    _story = _game.get_node("LocketStory") as LocketStory
    _menu = _interaction.get_node("Menu") as DialogueMenu
    _interaction.encounter_resolved.connect(func(_npc: Villager, _accepted: bool) -> void: _encounters += 1)
    _space = Node3D.new()
    _space.name = "StoryFixture"
    _space.position = Vector3(12000, 100, 0)
    _game.add_child(_space)

func _npc(model: int, role: String, seed_value: int) -> Villager:
    var npc: Villager = Villager.new()
    var route: Array[Vector2] = [Vector2.ZERO, Vector2(0, 3)]
    npc.configure_space(_space, {"model": model, "role": role, "seed": seed_value, "route": route})
    _space.add_child(npc)
    npc.set_affection(100.0)
    npc.set_physics_process(false)
    npc.set_process(false)
    return npc

func _open(npc: Villager) -> void:
    _player.global_position = npc.global_position
    assert(_interaction.open_dialogue(npc))

func _restart() -> void:
    # Move back to the real spawn before saving, so reload tests do not stream a
    # distant fixture location or introduce unrelated collision fallback work.
    var terrain: InfiniteTerrain = _game.get_node("World/Terrain") as InfiniteTerrain
    var point: Vector2 = GraveyardLayout.START_SPAWN
    _player.global_position = terrain.world_to_local_position(Vector3(point.x, terrain.get_height_at(point) + 2.0, point.y))
    assert(_save.save_slot())
    _game.free()
    await _spawn()

func _cleanup() -> void:
    var directory: DirAccess = DirAccess.open(_folder)
    if directory == null:
        return
    for file: String in directory.get_files():
        directory.remove(file)
    DirAccess.remove_absolute(_folder)

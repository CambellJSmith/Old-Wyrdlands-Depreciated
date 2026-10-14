extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")
const ID: String = "cambell_temple:0:0"
var _folder: String = "user://temple-beacons-test-" + str(Time.get_ticks_usec())
var _game: Node3D
var _player: FirstPersonPlayer
var _terrain: InfiniteTerrain
var _beacons: TempleBeacons
var _interaction: TemplePodiumInteraction
var _save: SaveSystem

class HeadlessInteraction extends TemplePodiumInteraction:
    func _gameplay_active() -> bool:
        return _player.is_physics_processing() and not _player.get_health_state().is_dead()

func _initialize() -> void: run.call_deferred()

func run() -> void:
    assert(TempleBeacons.valid_snapshot({}))
    assert(not TempleBeacons.valid_snapshot({"other":Vector3.ZERO}))
    assert(not TempleBeacons.valid_snapshot({ID:Vector3(INF, 0, 0)}))
    assert(not TempleBeacons.valid_snapshot({ID:1}))
    await _spawn()
    var podium: TemplePodium = TemplePodium.new()
    podium.temple_id = ID
    _game.get_node("World").add_child(podium)
    podium.global_position = _terrain.world_to_local_position(Vector3(100, 1000, 100))
    _position_player(podium, 2)
    await physics_frame
    await physics_frame
    assert(not _beacons.activate(podium), "Royal permission is required")
    (_game.get_node("LocketStory") as LocketStory).restore({"stage":LocketStoryState.Stage.TEMPLE_FOUND,"residents":["a","b","c"],"temple_id":ID})
    var wall: StaticBody3D = StaticBody3D.new()
    var collider: CollisionShape3D = CollisionShape3D.new()
    var box: BoxShape3D = BoxShape3D.new()
    box.size = Vector3(3, 3, 0.2)
    collider.shape = box
    wall.add_child(collider)
    _game.add_child(wall)
    wall.global_position = podium.global_position + Vector3(0, 1, 1)
    await physics_frame
    await physics_frame
    assert(_interaction._target() == null, "Walls must occlude podium interaction")
    wall.free()
    await physics_frame
    await physics_frame
    _position_player(podium, 6)
    assert(_interaction._target() == null, "Distant podiums cannot be activated")
    _position_player(podium, 2)
    assert(_interaction._target() == podium)
    var event: InputEventAction = InputEventAction.new()
    event.action = "Interact"
    event.pressed = true
    _player.set_physics_process(true)
    _interaction._process(0.2)
    assert(_interaction._prompt.visible)
    _interaction._unhandled_input(event)
    _player.set_physics_process(false)
    assert(_beacons.activated.has(ID) and _beacons._beams.size() == 1)
    assert(not _interaction._prompt.visible and not _beacons.activate(podium))
    var beam: Node3D = _beacons._beams[ID]
    assert(beam.get_parent() == _beacons and beam.get_child_count() == 2)
    var core: MeshInstance3D = beam.get_child(0) as MeshInstance3D
    assert((core.mesh as CylinderMesh).height == TempleBeacons.HEIGHT)
    assert((core.material_override as StandardMaterial3D).albedo_color.b > (core.material_override as StandardMaterial3D).albedo_color.r)
    var point: Vector3 = _beacons.activated[ID]
    assert(beam.global_position.is_equal_approx(_terrain.world_to_local_position(point)))
    podium.free()
    assert(is_instance_valid(beam), "Unloading temple geometry must never extinguish its beam")
    var second: TemplePodium = TemplePodium.new()
    second.temple_id = "cambell_temple:1:0"
    _game.get_node("World").add_child(second)
    second.global_position = beam.global_position + Vector3(40, -1.62, 0)
    assert(_beacons.activate(second) and _beacons._beams.size() == 2, "Every temple owns an independent permanent beacon")
    second.free()
    _terrain._world_origin_offset += Vector2(4096, -4096)
    _beacons._rebase()
    assert(beam.global_position.is_equal_approx(_terrain.world_to_local_position(point)))
    _terrain._world_origin_offset -= Vector2(4096, -4096)
    _beacons._rebase()
    _player.set_physics_process(true)
    assert(_save.save_slot("quick"))
    _player.set_physics_process(false)
    var disk: Dictionary = _save.read_slot("quick")
    assert(disk.temple_beacons[ID] == point)
    var invalid: Dictionary = disk.duplicate(true)
    invalid.temple_beacons = {ID: "bad"}
    assert(not SaveFileJob.valid_state(invalid))
    var legacy: Dictionary = disk.duplicate(true)
    legacy.erase("temple_beacons")
    legacy.erase("cambell_awakening")
    assert(SaveFileJob.valid_state(legacy))
    _game.free()
    SaveSystem.requested_load = "quick"
    SaveSystem.requested_folder = _folder
    await _spawn()
    assert(_beacons.activated[ID] == point and _beacons._beams.size() == 2, "Reload must restore the permanent beam without a streamed temple")
    podium = TemplePodium.new()
    podium.temple_id = ID
    _game.get_node("World").add_child(podium)
    assert(not _beacons.activate(podium), "Regeneration cannot duplicate the activated beam")
    var copy: Dictionary = _beacons.snapshot()
    copy.clear()
    assert(_beacons.activated.has(ID))
    _game.free()
    SaveSystem.requested_folder = _folder
    SaveSystem.requested_new_game = true
    await _spawn()
    assert(_beacons.activated.is_empty() and _beacons._beams.is_empty(), "A new playthrough must not inherit another game's beacons")
    _game.free()
    var directory: DirAccess = DirAccess.open(_folder)
    for file: String in directory.get_files(): directory.remove(file)
    DirAccess.remove_absolute(_folder)
    print("PASS temple podium: permission, native reach/occlusion, mapped interaction, permanent blue beam, unload, rebase, disk reload, validation and new-game reset")
    quit()

func _spawn() -> void:
    _game = GAME.instantiate() as Node3D
    (_game.get_node("TemplePodiumInteraction") as TemplePodiumInteraction).set_script(HeadlessInteraction)
    (_game.get_node("SaveSystem") as SaveSystem).folder = _folder
    root.add_child(_game)
    _save = _game.get_node("SaveSystem") as SaveSystem
    while not _save.ready_to_save: await physics_frame
    _player = _game.get_node("DynamicEntities/Player") as FirstPersonPlayer
    _player.set_physics_process(false)
    _terrain = _game.get_node("World/Terrain") as InfiniteTerrain
    _beacons = _game.get_node("World/TempleBeacons") as TempleBeacons
    _interaction = _game.get_node("TemplePodiumInteraction") as TemplePodiumInteraction

func _position_player(podium: TemplePodium, distance: float) -> void:
    _player.global_position = podium.global_position + Vector3(0, 0, distance)
    _player.get_view_camera().look_at(podium.global_position + Vector3.UP * 0.8)

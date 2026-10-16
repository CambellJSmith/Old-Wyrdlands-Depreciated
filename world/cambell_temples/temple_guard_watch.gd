extends Node3D
class_name CambellTempleGuardWatch

const ACTIVE_RADIUS: float = 120.0
const RESET_RADIUS: float = 85.0
const NOTICE_RADIUS: float = 18.0
const TALK_RADIUS: float = 3.2
var guards: Array[TempleShadowNinja] = []
var _terrain: InfiniteTerrain
var _player: FirstPersonPlayer
var _story: LocketStory
var _dialogue: DialogueInteraction
var _definition: Dictionary
var _elapsed := 0.0
var _warned := false
var _spawning := false
var _speaker: TempleShadowNinja

func configure(terrain: InfiniteTerrain, player: FirstPersonPlayer, story: LocketStory, dialogue: DialogueInteraction, definition: Dictionary) -> void:
    name = "Shadow Ninja Watch"
    top_level = true # Actors use terrain-local coordinates, independent of temple rotation/rebasing.
    _terrain = terrain
    _player = player
    _story = story
    _dialogue = dialogue
    _definition = definition.duplicate()

func _ready() -> void:
    if is_instance_valid(_story): _story.temple_permission_changed.connect(_permission_changed)

func has_permission() -> bool:
    return is_instance_valid(_story) and _story.has_temple_permission()

func local_point(point: Vector2) -> Vector2:
    return SettlementSampler.rotate(point-Vector2(_definition.position),-float(_definition.yaw))

func world_point(point: Vector2) -> Vector2:
    return Vector2(_definition.position)+SettlementSampler.rotate(point,float(_definition.yaw))

func on_guard_ground(point: Vector2) -> bool:
    var local := local_point(point)
    return absf(local.x) <= 24.0 and local.y >= 36.0 and local.y <= 62.0

func _process(delta: float) -> void:
    _elapsed += delta
    if _elapsed < 0.25: return
    _elapsed = 0.0
    _tick()

func _tick() -> void:
    if not is_instance_valid(_player) or not is_instance_valid(_terrain): return
    var world := _terrain.local_to_world_position(_player.global_position)
    var point := Vector2(world.x,world.z)
    var distance := point.distance_to(_definition.position)
    var active := _player.is_physics_processing() and _terrain.get_loaded_chunk_count() > 0 and distance <= ACTIVE_RADIUS
    for guard in guards: guard.set_active(active)
    if distance > RESET_RADIUS: _warned = false
    if not active: return
    if guards.size() < 2 and not _spawning: _spawn_next()
    if not is_instance_valid(_dialogue): return
    if _dialogue.get_speaker() in guards:
        _warned = true # Manual conversation also counts as this visit's warning.
        return
    if has_permission() or _warned or not _dialogue.can_start_encounter() or not _player.can_receive_radiant_encounter(_terrain):
        _return_to_posts()
        return
    var nearest: TempleShadowNinja
    var nearest_distance := NOTICE_RADIUS
    for guard in guards:
        if not guard.can_talk(): continue
        var reach := guard.global_position.distance_to(_player.global_position)
        if reach < nearest_distance:
            nearest = guard
            nearest_distance = reach
    if nearest == null:
        _return_to_posts()
        return
    if _speaker != nearest:
        _return_to_posts()
        _speaker = nearest
    if nearest_distance <= TALK_RADIUS and nearest.combat.line_of_sight_to(_player):
        if _dialogue.open_dialogue(nearest): _warned = true
        return
    # Keep the intercept on the safe ground in front of the stairs. A guard
    # never abandons the temple to pursue a visitor into the wilderness.
    var local := local_point(point)
    local.x = clampf(local.x,-20.0,20.0)
    local.y = clampf(local.y,37.0,58.0)
    var destination := world_point(local)
    var current := Vector2(nearest.world_position.x,nearest.world_position.z)
    if current.distance_to(destination) > 2.5: nearest.set_encounter_destination(destination)

func _return_to_posts() -> void:
    if not is_instance_valid(_speaker): return
    if not _speaker.health.is_dead() and not _speaker.is_in_combat():
        var slot := guards.find(_speaker)
        _speaker.return_to_post(slot)
    _speaker = null

func _spawn_next() -> void:
    _spawning = true
    var scheduler := GenerationScheduler.instance
    if scheduler != null:
        if not await scheduler.operation_checkpoint(self): _spawning = false; return
    if not is_inside_tree() or not _player.is_physics_processing(): _spawning = false; return
    var world := _terrain.local_to_world_position(_player.global_position)
    if Vector2(world.x,world.z).distance_to(_definition.position) > ACTIVE_RADIUS: _spawning = false; return
    var started := Time.get_ticks_usec()
    var slot := guards.size()
    var post := world_point(Vector2(-3.2 if slot == 0 else 3.2,39.0))
    if _terrain.has_water_at(post): _spawning = false; return
    var route: Array[Vector2] = [post,world_point(Vector2(-3.2 if slot == 0 else 3.2,42.0))]
    var guard := TempleShadowNinja.new()
    guard.watch = self
    guard.name = "Shadow Ninja %d" % (slot+1)
    guard.configure(_terrain,{"route":route,"seed":hash("%s:shadow-ninja:%d" % [_definition.id,slot]),"model":12,"role":"temple_shadow_ninja","start":0})
    add_child(guard)
    guards.append(guard)
    if scheduler != null: scheduler.record_operation(started)
    _spawning = false

func _permission_changed(granted: bool) -> void:
    if not granted: return
    _warned = true
    if is_instance_valid(_dialogue) and _dialogue.get_speaker() in guards: _dialogue.close_dialogue()
    _return_to_posts()

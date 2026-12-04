extends Node
class_name CambellUnrest
## Bounded native watchers and zombie ambushes; ordinary populations remain unchanged.

class Watcher extends RoyalSiegeActor:
    func move_to(point: Vector2) -> void:
        route.assign([point, Vector2(world_position.x, world_position.z)])
        _waypoint = 0
        _wait = 0.0
        _state = "run"
        _advance_after_wait = false

@onready var _awakening: CambellAwakening = $"../CambellAwakening"
@onready var _terrain: InfiniteTerrain = $"../World/Terrain"
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player"
@onready var _dialogue: DialogueInteraction = $"../Dialogue Interaction"
var _watchers: Array[Villager] = []
var _zombies: Array[Villager] = []
var _watch_slots: int = 0
var _elapsed: float = 0.0
var _sampler: RadiantSpawnSampler
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
    _sampler = RadiantSpawnSampler.new(_terrain)
    _rng.randomize()

func _available() -> bool:
    return _terrain.can_process() and _player.can_receive_radiant_encounter(_terrain) and _dialogue.can_start_encounter() and not _awakening.get_node("../StoryMessage").is_open()

func _process(delta: float) -> void:
    if _awakening.progress.temples.is_empty(): return
    _elapsed += delta
    if _elapsed < 0.5: return
    var step: float = _elapsed
    _elapsed = 0.0
    var player_point: Vector3 = _terrain.local_to_world_position(_player.global_position)
    _retire_distant(player_point)
    if not _available(): return
    _watch_temple(player_point)
    for zombie: Villager in _zombies:
        if is_instance_valid(zombie) and not zombie.health.is_dead(): return # Never pile a new attack onto an unfinished one.
    _awakening.progress.unrest_remaining = maxf(0, _awakening.progress.unrest_remaining - step)
    if _awakening.progress.unrest_remaining > 0: return
    var candidate: Vector2 = _sampler.candidate(_player, _rng)
    if _sampler.valid(candidate, _player):
        var point: Vector3 = Vector3(candidate.x, _terrain.get_height_at(candidate), candidate.y)
        _spawn_attack(point)

func _spawn_attack(point: Vector3) -> bool:
    var progress: CambellAwakeningState = _awakening.progress
    if progress.temples.is_empty(): return false
    var created: int = 0
    for index: int in range(3):
        var position: Vector3 = RoyalBattlePlacement.nearby(_terrain, _player, point + Vector3(index * 2.0, 0, 0))
        if not position.is_finite(): continue
        var seed_value: int = posmod(hash("cambell-unrest:%s:%d:%d" % [progress.temples[0], progress.wave, index]), 2147483647)
        var actor: Villager = _spawn(5, "cambell_unrest", seed_value, position, true)
        _zombies.append(actor)
        created += 1
    if created == 0: return false
    OddityHaptics.pattern([[0.05, 0.4, 0.25], [0.15, 0.65, 0.25], [0.05, 0.3, 0.3]]) # The ground stirs as the dead rise.
    progress.wave += 1
    progress.unrest_remaining = progress.attack_interval()
    while _zombies.size() > 9:
        var old: Villager = _zombies.pop_front()
        if is_instance_valid(old): old.queue_free()
    return true

func _watch_temple(player_point: Vector3) -> void:
    var progress: CambellAwakeningState = _awakening.progress
    for watcher: Villager in _watchers:
        if not is_instance_valid(watcher) or watcher.health.is_dead(): continue
        if watcher.world_position.distance_to(player_point) < 15:
            var away: Vector2 = Vector2(watcher.world_position.x - player_point.x, watcher.world_position.z - player_point.z).normalized()
            (watcher as Watcher).move_to(Vector2(watcher.world_position.x, watcher.world_position.z) + away * 30)
    if progress.watchers_seen or player_point.distance_to(progress.first_point) > 90: return
    for offset: Vector3 in [Vector3(-35, 0, 22), Vector3(35, 0, 22), Vector3(-35, 0, -22), Vector3(35, 0, -22)]:
        var position: Vector3 = RoyalBattlePlacement.nearby(_terrain, _player, progress.first_point + offset)
        if not position.is_finite() or not RadiantSpawnSampler.is_offscreen(_player.get_view_camera(), _terrain.world_to_local_position(position)): continue
        var seed_value: int = posmod(hash("cambell-watcher:%s:%d" % [progress.temples[0], _watch_slots]), 2147483647)
        var watcher: Villager = _spawn(12, "cambell_watcher", seed_value, position, false)
        (watcher as Watcher).move_to(Vector2(position.x, position.z))
        watcher.rotation.y = atan2(progress.first_point.x - position.x, progress.first_point.z - position.z)
        _watchers.append(watcher)
        _watch_slots += 1
        if _watch_slots >= 2: progress.watchers_seen = true
        break # Admit at most one imported watcher per update.

func _spawn(model: int, role: String, seed_value: int, position: Vector3, hostile: bool) -> Villager:
    var actor: Villager = RoyalSiegeActor.new() if hostile else Watcher.new()
    actor.set_meta("siege_side", "undead" if hostile else "messenger")
    var route: Array[Vector2] = [Vector2(position.x, position.z), Vector2(position.x, position.z + 0.5)]
    actor.configure(_terrain, {"model":model,"role":role,"seed":seed_value,"route":route,"start":0})
    actor.world_position = position
    get_node("../DynamicEntities").add_child(actor)
    actor._synchronize_world_position()
    actor.set_affection(AffectionState.HATE if hostile else 100)
    if hostile:
        actor.combat.target = _player
    return actor

func _retire_distant(player_point: Vector3) -> void:
    for collection: Array[Villager] in [_watchers, _zombies]:
        for index: int in range(collection.size() - 1, -1, -1):
            var actor: Villager = collection[index]
            if not is_instance_valid(actor): collection.remove_at(index)
            elif actor.world_position.distance_to(player_point) > 140:
                actor.queue_free()
                collection.remove_at(index)

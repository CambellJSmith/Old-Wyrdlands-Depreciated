extends Node
class_name NpcResourceCache
# Retain a small working set so repeated actors do not reload PackedScene data.
const MODEL_LIMIT: int = 4
static var instance: NpcResourceCache
var _models: Dictionary[int, PackedScene] = {}
var _libraries: Dictionary[int, AnimationLibrary] = {}
var _order: Array[int] = []
var _pending: Array[int] = []
var _loading: int = -1

func _ready() -> void:
    instance = self
    # These are the common outdoor models. Warm them while initial terrain builds.
    _pending.assign([6, 0, 1])
    _start_next()

func _exit_tree() -> void:
    if _loading >= 0:
        for path: String in _paths(_loading):
            if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
                ResourceLoader.load_threaded_get(path)
    if instance == self: instance = null

func _paths(model: int) -> Array[String]:
    return [Villager.MODEL_PATHS[model], Villager.LIBRARY_PATHS[model]]

func _start_next() -> void:
    if _loading >= 0: return
    while not _pending.is_empty():
        var model: int = _pending.pop_front()
        if _models.has(model): continue
        _loading = model
        for path: String in _paths(model): ResourceLoader.load_threaded_request(path)
        break

func _process(_delta: float) -> void:
    if _loading >= 0:
        for path: String in _paths(_loading):
            if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
        var model: int = _loading
        var resources: Array[Resource] = []
        for path: String in _paths(model):
            resources.append(ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED else null)
        if resources[0] is PackedScene and resources[1] is AnimationLibrary:
            _remember(model, resources[0], resources[1])
        _loading = -1
    _start_next()

func _remember(model: int, scene: PackedScene, library: AnimationLibrary) -> void:
    _models[model] = scene
    _libraries[model] = library
    _order.erase(model)
    _order.append(model)
    while _order.size() > MODEL_LIMIT:
        var oldest: int = _order.pop_front()
        _models.erase(oldest)
        _libraries.erase(oldest)

func model_scene(model: int) -> PackedScene:
    if not _models.has(model):
        # Explicit synchronous spawning retains its completion contract. A warm
        # threaded request is joined only if this exact model is needed now.
        var paths := _paths(model)
        var resources: Array[Resource] = []
        for path: String in paths:
            var status: int = ResourceLoader.load_threaded_get_status(path)
            resources.append(ResourceLoader.load_threaded_get(path) if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or status == ResourceLoader.THREAD_LOAD_LOADED else load(path))
        _remember(model, resources[0] as PackedScene, resources[1] as AnimationLibrary)
        if _loading == model: _loading = -1
    _order.erase(model)
    _order.append(model)
    return _models[model]

func animation_library(model: int) -> AnimationLibrary:
    if not _libraries.has(model): model_scene(model)
    return _libraries[model]

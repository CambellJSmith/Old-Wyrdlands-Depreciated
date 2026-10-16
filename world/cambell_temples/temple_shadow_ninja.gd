extends Villager
class_name TempleShadowNinja

const WARNING: String = "You are not allowed to be here. These temples of Cambell are under royal protection. Leave the grounds and seek permission from the king before returning."
const WELCOME: String = "Your royal permission is recognised. You may enter the temple of Cambell. Respect this sacred place."
var watch: CambellTempleGuardWatch

func get_dialogue_opening() -> String:
    return WELCOME if is_instance_valid(watch) and watch.has_permission() else WARNING

func get_dialogue_title() -> String: return "Shadow Ninja"

func can_adventure_with_player(_player: FirstPersonPlayer) -> bool:
    return false # Temple guards remain at their assigned posts.

func return_to_post(slot: int) -> void:
    var x := -3.2 if slot == 0 else 3.2
    route.assign([watch.world_point(Vector2(x,39.0)),watch.world_point(Vector2(x,42.0))])
    _waypoint = 0
    _wait = 0.0
    _state = "walk"
    _advance_after_wait = true

func _walkable(point: Vector2) -> bool:
    if not is_instance_valid(watch) or not watch.on_guard_ground(point): return false
    return not _terrain.has_water_at(point) and not BiomeProfile.is_lava(point) and absf(_ground_height(point)-world_position.y) < 0.55

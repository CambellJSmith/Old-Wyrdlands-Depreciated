extends RefCounted
class_name SkillProgression

var points: int = 0
var earned: int = 0
var _owned: Array[String] = []
var _bonuses: Dictionary[String, float] = {}

func award_point() -> void:
    points += 1
    earned += 1

func owns(id: String) -> bool: return _owned.has(id)
func bonus(kind: String) -> float: return _bonuses.get(kind, 0.0)

func visible_ids() -> Array[String]:
    var result: Array[String] = []
    for node: Dictionary in SkillCatalogue.NODES:
        if String(node.parent).is_empty() or owns(node.parent): result.append(node.id)
    return result

func can_purchase(id: String) -> bool:
    var node: Dictionary = SkillCatalogue.definition(id)
    return not node.is_empty() and not owns(id) and points >= int(node.cost) and (String(node.parent).is_empty() or owns(node.parent))

func purchase(id: String) -> bool:
    if not can_purchase(id): return false
    points -= int(SkillCatalogue.definition(id).cost)
    _owned.append(id)
    _rebuild_bonuses()
    return true

func snapshot() -> Dictionary:
    return {"points":points, "earned":earned, "owned":_owned.duplicate()}

func restore(data: Dictionary, legacy_points: int = 0) -> void:
    if not valid_snapshot(data): return
    points = clampi(legacy_points, 0, 100000) if data.is_empty() else int(data.points)
    earned = points if data.is_empty() else int(data.earned)
    _owned.clear()
    if not data.is_empty():
        for id: String in data.owned: _owned.append(id)
    _rebuild_bonuses()

func _rebuild_bonuses() -> void:
    _bonuses.clear()
    for id: String in _owned:
        for kind: String in SkillCatalogue.definition(id).bonuses:
            _bonuses[kind] = bonus(kind) + float(SkillCatalogue.definition(id).bonuses[kind])

static func valid_snapshot(value: Variant) -> bool:
    if not value is Dictionary: return false
    if value.is_empty(): return true
    if not _integer(value.get("points")) or not _integer(value.get("earned")) or not value.get("owned") is Array or value.owned.size() > SkillCatalogue.NODES.size(): return false
    var seen: Dictionary = {}
    var spent: int = 0
    for id: Variant in value.owned:
        if not id is String or seen.has(id): return false
        var node: Dictionary = SkillCatalogue.definition(id)
        if node.is_empty(): return false
        seen[id] = true
        spent += int(node.cost)
    for id: String in seen:
        var parent: String = SkillCatalogue.definition(id).parent
        if not parent.is_empty() and not seen.has(parent): return false
    return int(value.points) + spent == int(value.earned)

static func _integer(value: Variant) -> bool:
    return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) >= 0.0 and float(value) <= 100000.0

extends RefCounted
class_name CambellAwakeningState

const TEMPLE_COUNT: int = 3
var temples: Array[String] = []
var counsel: bool = false
var communed: bool = false
var watchers_seen: bool = false
var first_point: Vector3 = Vector3.ZERO
var wave: int = 0
var unrest_remaining: float = 240.0

func awaken(identity: String, point: Vector3) -> bool:
    if temples.size() >= TEMPLE_COUNT or temples.has(identity) or not identity.begins_with("cambell_temple:") or identity.length() > 128 or not point.is_finite(): return false
    if temples.is_empty(): first_point = point
    temples.append(identity)
    unrest_remaining = minf(unrest_remaining, attack_interval())
    return true

func learn_decree() -> bool:
    if temples.is_empty() or counsel: return false
    counsel = true
    return true

func can_commune() -> bool:
    return temples.size() == TEMPLE_COUNT and counsel and not communed

func commune() -> bool:
    if not can_commune(): return false
    communed = true
    return true

func attack_interval() -> float:
    return maxf(90.0, 330.0 - temples.size() * 90.0)

func snapshot() -> Dictionary:
    if temples.is_empty(): return {}
    return {"temples":temples.duplicate(), "counsel":counsel, "communed":communed, "watchers_seen":watchers_seen, "first_point":first_point, "wave":wave, "unrest_remaining":unrest_remaining}

func restore(data: Dictionary) -> void:
    temples.clear()
    counsel = false
    communed = false
    watchers_seen = false
    first_point = Vector3.ZERO
    wave = 0
    unrest_remaining = 240.0
    if data.is_empty() or not valid_snapshot(data): return
    temples.assign(data.temples)
    counsel = data.counsel
    communed = data.communed
    watchers_seen = data.watchers_seen
    first_point = data.first_point
    wave = int(data.wave)
    unrest_remaining = float(data.unrest_remaining)

static func valid_snapshot(data: Variant) -> bool:
    if not data is Dictionary: return false
    if data.is_empty(): return true
    if data.size() != 7 or not data.get("temples") is Array or data.temples.is_empty() or data.temples.size() > TEMPLE_COUNT: return false
    var seen: Array[String] = []
    for identity: Variant in data.temples:
        if not identity is String or not identity.begins_with("cambell_temple:") or identity.length() > 128 or seen.has(identity): return false
        seen.append(identity)
    for key: String in ["counsel", "communed", "watchers_seen"]:
        if not data.get(key) is bool: return false
    if data.communed and (not data.counsel or seen.size() != TEMPLE_COUNT): return false
    if not data.get("first_point") is Vector3 or not data.first_point.is_finite(): return false
    var wave_value: Variant = data.get("wave")
    if not (wave_value is int or wave_value is float) or not is_finite(float(wave_value)) or wave_value < 0 or wave_value > 2147483647 or float(wave_value) != floorf(float(wave_value)): return false
    var remaining: Variant = data.get("unrest_remaining")
    return (remaining is int or remaining is float) and is_finite(float(remaining)) and remaining >= 0 and remaining <= 240

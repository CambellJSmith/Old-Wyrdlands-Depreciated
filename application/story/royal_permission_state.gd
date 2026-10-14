extends RefCounted
class_name RoyalPermissionState
## One city's siege and royal warrant, stored as bounded codec-compatible values.

enum Stage { NONE, REFUSED, ALARM, DEFENDING, VICTORY, REPORT_REQUESTED, PERMITTED }
const ZOMBIES: int = 18
const GUARDS: int = 6
var stage: Stage = Stage.NONE
var king_id: String = ""
var city_cell: Vector2i = Vector2i.ZERO
var city_seed: int = 0
var gate: Vector3 = Vector3.ZERO
var yaw: float = 0.0
var defeated: Array[int] = []
var positions: Dictionary[String, Vector3] = {}

func refuse(identity: String, cell: Vector2i, seed_value: int, gate_position: Vector3, facing: float) -> bool:
    if stage != Stage.NONE or identity.is_empty(): return false
    king_id = identity
    city_cell = cell
    city_seed = seed_value
    gate = gate_position
    yaw = facing
    stage = Stage.REFUSED
    return true

func alert() -> bool:
    if stage != Stage.REFUSED: return false
    stage = Stage.ALARM
    return true

func defend() -> bool:
    if stage != Stage.ALARM: return false
    stage = Stage.DEFENDING
    return true

func mark_dead(index: int) -> bool:
    if stage != Stage.DEFENDING or index < 0 or index >= ZOMBIES or defeated.has(index): return false
    defeated.append(index)
    if defeated.size() == ZOMBIES: stage = Stage.VICTORY
    return true

func request_report() -> bool:
    if stage != Stage.VICTORY: return false
    stage = Stage.REPORT_REQUESTED
    return true

func permit(identity: String) -> bool:
    if stage != Stage.REPORT_REQUESTED or identity != king_id: return false
    stage = Stage.PERMITTED
    return true

func snapshot() -> Dictionary:
    if stage == Stage.NONE: return {}
    return {"stage":stage, "king_id":king_id, "cell":city_cell, "seed":city_seed,
        "gate":gate, "yaw":yaw, "defeated":defeated.duplicate(), "positions":positions.duplicate()}

func restore(data: Dictionary) -> void:
    stage = Stage.NONE
    king_id = ""
    city_cell = Vector2i.ZERO
    city_seed = 0
    gate = Vector3.ZERO
    yaw = 0.0
    defeated.clear()
    positions.clear()
    if data.is_empty() or not valid_snapshot(data): return
    stage = int(data.stage)
    king_id = data.king_id
    city_cell = data.cell
    city_seed = int(data.seed)
    gate = data.gate
    yaw = float(data.yaw)
    for index: Variant in data.defeated: defeated.append(int(index))
    for key: String in data.positions: positions[key] = data.positions[key]

static func valid_snapshot(value: Variant) -> bool:
    if not value is Dictionary: return false
    if value.is_empty(): return true
    if value.size() != 8 or not _integer(value.get("stage"), 1, Stage.PERMITTED): return false
    if not value.get("king_id") is String or value.king_id.is_empty() or value.king_id.length() > 256: return false
    if not value.get("cell") is Vector2i or not _integer(value.get("seed"), -9007199254740991, 9007199254740991): return false
    if not value.get("gate") is Vector3 or not value.gate.is_finite(): return false
    if not (value.get("yaw") is float or value.get("yaw") is int) or not is_finite(float(value.yaw)): return false
    if not value.get("defeated") is Array or value.defeated.size() > ZOMBIES: return false
    var seen: Array[int] = []
    for index: Variant in value.defeated:
        if not _integer(index, 0, ZOMBIES - 1) or seen.has(int(index)): return false
        seen.append(int(index))
    if int(value.stage) < Stage.DEFENDING and not seen.is_empty(): return false
    if int(value.stage) == Stage.DEFENDING and seen.size() == ZOMBIES: return false
    if int(value.stage) in [Stage.VICTORY, Stage.REPORT_REQUESTED] and seen.size() != ZOMBIES: return false
    if int(value.stage) == Stage.PERMITTED and seen.size() != ZOMBIES and value.king_id != "legacy:temple_discovery": return false
    if not value.get("positions") is Dictionary or value.positions.size() > ZOMBIES + GUARDS + 1: return false
    for key: Variant in value.positions:
        if not key is String or key.length() > 256 or not value.positions[key] is Vector3 or not value.positions[key].is_finite(): return false
    return true

static func _integer(value: Variant, minimum: int, maximum: int) -> bool:
    return (value is int or value is float) and is_finite(float(value)) and value >= minimum and value <= maximum and float(value) == floorf(float(value))

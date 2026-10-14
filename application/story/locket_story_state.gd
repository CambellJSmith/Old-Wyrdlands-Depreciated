extends RefCounted
class_name LocketStoryState
## Bounded, scene-independent progress for the forgotten-god introduction.

enum Stage { MEETING_RESIDENTS, ASK_RESIDENT, SEEK_WIZARD, REVEALED }

const RESIDENT_COUNT: int = 3
var stage: Stage = Stage.MEETING_RESIDENTS
var _residents: Array[String] = []

func meet_resident(identity: String) -> void:
    if stage != Stage.MEETING_RESIDENTS or identity.is_empty() or _residents.has(identity):
        return
    _residents.append(identity)
    if _residents.size() == RESIDENT_COUNT:
        stage = Stage.ASK_RESIDENT

func can_ask_resident(identity: String) -> bool:
    return stage == Stage.ASK_RESIDENT and identity == _residents.back()

func ask_resident(identity: String) -> bool:
    if not can_ask_resident(identity):
        return false
    stage = Stage.SEEK_WIZARD
    return true

func reveal() -> bool:
    if stage != Stage.SEEK_WIZARD:
        return false
    stage = Stage.REVEALED
    return true

func snapshot() -> Dictionary:
    return {"stage": stage, "residents": _residents.duplicate()}

func restore(data: Dictionary) -> void:
    stage = Stage.MEETING_RESIDENTS
    _residents.clear()
    if data.is_empty() or not valid_snapshot(data):
        return
    stage = int(data.stage)
    _residents.assign(data.residents)

static func valid_snapshot(data: Variant) -> bool:
    if not data is Dictionary:
        return false
    if data.is_empty():
        return true # Saves predating the story start at the first conversation.
    if data.size() != 2 or not data.get("residents") is Array:
        return false
    var value: Variant = data.get("stage")
    if not (value is int or value is float) or not is_finite(float(value)):
        return false
    if value < Stage.MEETING_RESIDENTS or value > Stage.REVEALED or value != floorf(float(value)):
        return false
    var residents: Array = data.residents
    if residents.size() > RESIDENT_COUNT:
        return false
    var seen: Array[String] = []
    for identity: Variant in residents:
        if not identity is String or identity.is_empty() or identity.length() > 256 or seen.has(identity):
            return false
        seen.append(identity)
    return residents.size() < RESIDENT_COUNT if int(value) == Stage.MEETING_RESIDENTS else residents.size() == RESIDENT_COUNT

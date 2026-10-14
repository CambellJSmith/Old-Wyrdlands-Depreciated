extends RefCounted
class_name LocketStoryState
## Bounded, scene-independent progress for the forgotten-god main quest.

enum Stage { MEETING_RESIDENTS, ASK_RESIDENT, SEEK_WIZARD, REVEALED, TEMPLE_FOUND }

const RESIDENT_COUNT: int = 3
const MAX_TEMPLE_ID_LENGTH: int = 256
var stage: Stage = Stage.MEETING_RESIDENTS
var temple_id: String = ""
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

func discover_temple(identity: String) -> bool:
    if stage != Stage.REVEALED or identity.is_empty() or identity.length() > MAX_TEMPLE_ID_LENGTH:
        return false
    temple_id = identity
    stage = Stage.TEMPLE_FOUND
    return true

func snapshot() -> Dictionary:
    return {"stage": stage, "residents": _residents.duplicate(), "temple_id": temple_id}

func restore(data: Dictionary) -> void:
    stage = Stage.MEETING_RESIDENTS
    temple_id = ""
    _residents.clear()
    if data.is_empty() or not valid_snapshot(data):
        return
    stage = int(data.stage)
    _residents.assign(data.residents)
    temple_id = str(data.get("temple_id", ""))

static func valid_snapshot(data: Variant) -> bool:
    if not data is Dictionary:
        return false
    if data.is_empty():
        return true # Saves predating the story start at the first conversation.
    if data.size() < 2 or data.size() > 3 or not data.get("residents") is Array:
        return false
    if data.size() == 3 and not data.has("temple_id"):
        return false
    var value: Variant = data.get("stage")
    if not (value is int or value is float) or not is_finite(float(value)):
        return false
    if value < Stage.MEETING_RESIDENTS or value > Stage.TEMPLE_FOUND or value != floorf(float(value)):
        return false
    var residents: Array = data.residents
    if residents.size() > RESIDENT_COUNT:
        return false
    var seen: Array[String] = []
    for identity: Variant in residents:
        if not identity is String or identity.is_empty() or identity.length() > 256 or seen.has(identity):
            return false
        seen.append(identity)
    var saved_temple_id: Variant = data.get("temple_id", "")
    if not saved_temple_id is String or saved_temple_id.length() > MAX_TEMPLE_ID_LENGTH:
        return false
    if int(value) == Stage.TEMPLE_FOUND and saved_temple_id.is_empty():
        return false
    if int(value) != Stage.TEMPLE_FOUND and not saved_temple_id.is_empty():
        return false
    return residents.size() < RESIDENT_COUNT if int(value) == Stage.MEETING_RESIDENTS else residents.size() == RESIDENT_COUNT

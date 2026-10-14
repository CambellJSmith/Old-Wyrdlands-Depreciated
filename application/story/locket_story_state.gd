extends RefCounted
class_name LocketStoryState
## Bounded, scene-independent progress for the forgotten-god main quest.

enum Stage { MEETING_RESIDENTS, ASK_RESIDENT, SEEK_WIZARD, REVEALED, TEMPLE_FOUND }

const RESIDENT_COUNT: int = 3
const MAX_TEMPLE_ID_LENGTH: int = 256
var stage: Stage = Stage.MEETING_RESIDENTS
var temple_id: String = ""
var _residents: Array[String] = []
var royal: RoyalPermissionState = RoyalPermissionState.new()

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
    if stage != Stage.REVEALED or royal.stage != RoyalPermissionState.Stage.PERMITTED or identity.is_empty() or identity.length() > MAX_TEMPLE_ID_LENGTH:
        return false
    temple_id = identity
    stage = Stage.TEMPLE_FOUND
    return true

func snapshot() -> Dictionary:
    return {"stage": stage, "residents": _residents.duplicate(), "temple_id": temple_id, "royal": royal.snapshot()}

func restore(data: Dictionary) -> void:
    stage = Stage.MEETING_RESIDENTS
    temple_id = ""
    _residents.clear()
    royal.restore({})
    if data.is_empty() or not valid_snapshot(data):
        return
    stage = int(data.stage)
    _residents.assign(data.residents)
    temple_id = str(data.get("temple_id", ""))
    royal.restore(data.get("royal", {}))
    if not data.has("royal") and stage == Stage.TEMPLE_FOUND:
        royal.stage = RoyalPermissionState.Stage.PERMITTED # Preserve already completed temple discoveries from older saves.
        royal.king_id = "legacy:temple_discovery"

static func valid_snapshot(data: Variant) -> bool:
    if not data is Dictionary:
        return false
    if data.is_empty():
        return true # Saves predating the story start at the first conversation.
    if data.size() < 2 or data.size() > 4 or not data.get("residents") is Array:
        return false
    for key: Variant in data:
        if key not in ["stage", "residents", "temple_id", "royal"]: return false
    if not RoyalPermissionState.valid_snapshot(data.get("royal", {})): return false
    var value: Variant = data.get("stage")
    if not (value is int or value is float) or not is_finite(float(value)):
        return false
    if value < Stage.MEETING_RESIDENTS or value > Stage.TEMPLE_FOUND or value != floorf(float(value)):
        return false
    if int(value) < Stage.REVEALED and not data.get("royal", {}).is_empty(): return false
    if int(value) == Stage.TEMPLE_FOUND and data.has("royal") and int(data.royal.get("stage", 0)) != RoyalPermissionState.Stage.PERMITTED: return false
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

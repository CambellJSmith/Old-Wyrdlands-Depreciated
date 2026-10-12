extends RefCounted # Validate primitive bounty saves without loading actor scenes or item resources.
class_name BountySave # Keep worker validation independent from runtime quest and reward composition.

const MAXIMUM_ACTIVE: int = 8 # Bound simultaneous saved hunt and return work.
const MAXIMUM_RECORDS: int = 4096 # Bound persisted contract history.
const SOURCE_MODEL_COUNT: int = 13 # Match implemented NPC source model identities.
const MONSTER_MODELS: Array[int] = [3, 5, 8, 10] # Admit only implemented reported land monsters.

static func valid_snapshot(data: Variant) -> bool: # Validate optional quest state while accepting older saves.
    if not data is Dictionary or data.size() > MAXIMUM_RECORDS: return false # Bound persisted contract count and container type.
    var active: int = 0 # Check that saved encounter work respects the runtime budget.
    for key: Variant in data: # Validate each original issuer's complete contract.
        if not key is String or not valid_record(key, data[key]): return false # Reject malformed or mismatched issuer identities.
        if data[key].state in ["active", "slain"]: active += 1 # Count only accepted unfinished work.
    return active <= MAXIMUM_ACTIVE # Preserve bounded processing after save restoration.

static func valid_record(key: String, value: Variant) -> bool: # Require stable supported terms before allowing acceptance, spawn or payment.
    if not value is Dictionary or not value.get("giver") is Dictionary: return false # Reject incomplete contract containers.
    var giver: Dictionary = value.giver # Validate original NPC identity independently from encounter identity.
    for field: String in ["id", "name", "role"]: # Require readable persistent source identifiers.
        if not giver.get(field) is String or giver[field].is_empty() or giver[field].length() > 256: return false # Bound source text before rendering or persistence.
    if key != "bounty:" + giver.id or not _integer(giver.get("model"), 0, SOURCE_MODEL_COUNT - 1) or not _integer(giver.get("seed"), -9007199254740991, 9007199254740991): return false # Preserve exact source seeds and implemented models while accepting integral JSON numbers.
    if not giver.get("world") is bool or not giver.get("position") is Vector3 or not giver.position.is_finite(): return false # Require explicit source-space ownership and usable return coordinates.
    for field: String in ["position", "monster_position"]: # Validate reported and actual absolute monster coordinates.
        if not value.get(field) is Vector3 or not value[field].is_finite(): return false # Reject unusable map and streaming positions.
    if giver.world and giver.id != "npc:%s:%d:%d" % [giver.role, int(giver.model), int(giver.seed)]: return false # Require reconstructable original world actors before retaining a return marker.
    if not _integer(value.get("model"), 0, SOURCE_MODEL_COUNT - 1) or not MONSTER_MODELS.has(int(value.model)) or not _integer(value.get("seed"), 0, 2147483647): return false # Require an implemented monster and exact stable encounter identity.
    if not _integer(value.get("attempt"), 0, 1000000): return false # Require bounded integral replacement history.
    if not _integer(value.get("reward"), 1, 10000): return false # Reject fractional, negative or unbounded currency promises.
    if not value.get("state") is String or value.state not in ["offered", "active", "slain", "claimed"]: return false # Admit only explicit contract lifecycle states.
    return value.get("spawned") is bool and value.get("armed") is bool # Preserve explicit visit and encounter progress.

static func _integer(value: Variant, minimum: int, maximum: int) -> bool: # Accept only exact integral primitive values from native state or JSON decoding.
    return (value is int or value is float) and is_finite(float(value)) and value >= minimum and value <= maximum and float(value) == floorf(float(value)) # Preserve semantic integers without trusting malformed numeric saves.

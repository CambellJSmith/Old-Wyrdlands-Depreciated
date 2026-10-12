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
    if key != "bounty:" + giver.id or not giver.get("model") is int or giver.model < 0 or giver.model >= SOURCE_MODEL_COUNT or not giver.get("seed") is int: return false # Preserve the original implemented actor and contract identity.
    if not giver.get("world") is bool or not giver.get("position") is Vector3 or not giver.position.is_finite(): return false # Require explicit source-space ownership and usable return coordinates.
    for field: String in ["position", "monster_position"]: # Validate reported and actual absolute monster coordinates.
        if not value.get(field) is Vector3 or not value[field].is_finite(): return false # Reject unusable map and streaming positions.
    if not value.get("model") is int or not MONSTER_MODELS.has(value.model) or not value.get("seed") is int: return false # Require an implemented monster and stable encounter identity.
    if not value.get("attempt") is int or value.attempt < 0 or value.attempt > 1000000: return false # Require bounded replacement encounter history.
    if not value.get("reward") is int or value.reward < 1 or value.reward > 10000: return false # Reject negative or unbounded currency promises.
    if not value.get("state") is String or value.state not in ["offered", "active", "slain", "claimed"]: return false # Admit only explicit contract lifecycle states.
    return value.get("spawned") is bool and value.get("armed") is bool # Preserve explicit visit and encounter progress.

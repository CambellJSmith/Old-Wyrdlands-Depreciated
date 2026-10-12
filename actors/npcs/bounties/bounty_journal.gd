extends RefCounted # Own primitive bounty contracts independently from streamed actors and menus.
class_name BountyJournal # Keep acceptance, kill credit, rewards and save validation in one persistent model.

const MAXIMUM_ACTIVE: int = BountySave.MAXIMUM_ACTIVE # Bound simultaneous encounter and return-marker work.
const MAXIMUM_RECORDS: int = BountySave.MAXIMUM_RECORDS # Bound persisted contract history in an unbounded world.
const MONSTERS: Dictionary[int, String] = {3: "Demon", 5: "Zombie", 8: "Werewolf", 10: "Vampire"} # Reuse implemented land-monster models and combat capabilities.
var _records: Dictionary[String, Dictionary] = {} # Retain stable issuer-owned contracts without live scene references.
var _active: Dictionary[String, bool] = {} # Index unfinished work so completed history creates no recurring scan cost.

static func key_for(issuer: String) -> String: # Resolve one stable contract per original NPC identity.
    return "bounty:" + issuer # Keep unrelated actors from claiming another issuer's contract.

func get_record(key: String) -> Dictionary: # Supply detached contract facts to presentation and encounter owners.
    return _records.get(key, {}).duplicate(true) # Keep persistent mutations encapsulated.

func keys() -> Array[String]: # Expose bounded contract identities without mutable records.
    var result: Array[String] = [] # Retain typed stable identity order.
    result.assign(_records.keys()) # Copy only lightweight contract keys.
    return result # Keep storage ownership private.

func active_count() -> int: # Count only accepted unfinished contracts toward the encounter budget.
    return _active.size() # Report actual unfinished ownership without scanning historical contracts.

func work_keys() -> Array[String]: # Supply only accepted unfinished work to bounded runtime updates.
    var result: Array[String] = [] # Retain typed lightweight active identities.
    result.assign(_active.keys()) # Copy only the currently admitted encounter and return tasks.
    return result # Keep historical contract storage out of recurring actor and marker scans.

func offer(giver: Dictionary, point: Vector3) -> Dictionary: # Store exact deterministic terms only after a real location is available.
    var key: String = key_for(giver.id) # Resolve this original actor's contract identity.
    if _records.has(key): return get_record(key) # Preserve the same quote across refusals, reloads and menu retries.
    if _records.size() >= MAXIMUM_RECORDS or not point.is_finite(): return {} # Reject over-budget or malformed reports before creating persistent state.
    var seed_value: int = posmod(hash(key), 2147483647) # Preserve positive deterministic encounter and reward identity.
    var models: Array = MONSTERS.keys() # Retain canonical implemented monster ordering.
    var model: int = models[posmod(seed_value, models.size())] # Give each original issuer a stable reported monster.
    var record: Dictionary = {"giver": giver.duplicate(true), "position": point, "monster_position": point, "model": model, "seed": seed_value, "attempt": 0, "reward": 75 + posmod(seed_value / 7, 4) * 25, "state": "offered", "spawned": false, "armed": true} # Store only codec-supported contract terms and visit state.
    if not valid_record(key, record): return {} # Keep invalid source identities out of persistent saves.
    _records[key] = record # Admit the exact original quote once.
    return get_record(key) # Return detached terms for explicit player consent.

func accept(key: String) -> bool: # Activate only a prepared quote after deliberate player acceptance.
    if not _records.has(key) or _records[key].state != "offered" or active_count() >= MAXIMUM_ACTIVE: return false # Preserve completed contracts and the active encounter budget.
    _records[key]["state"] = "active" # Admit a future visit without spawning at the conversation location.
    _active[key] = true # Admit this contract to the bounded recurring-work index.
    return true # Report the accepted contract.

func set_spawned(key: String, position: Vector3) -> void: # Retain actual monster presence and absolute world position through streaming.
    if not _records.has(key) or _records[key].state != "active" or not position.is_finite(): return # Ignore stale or malformed runtime updates.
    _records[key]["spawned"] = true # Preserve the same encountered monster on later visits.
    _records[key]["monster_position"] = position # Keep detached or rebased scene coordinates out of saved encounter facts.

func update_giver(key: String, position: Vector3) -> void: # Retain an exterior issuer's latest known return location.
    if _records.has(key) and _records[key].giver.world and position.is_finite(): _records[key].giver["position"] = position # Preserve actual world movement without converting city or room coordinates into map locations.

func mark_slain(key: String, credited: bool) -> void: # Complete only the accepted target killed by the player.
    if not _records.has(key) or _records[key].state != "active": return # Reject unrelated targets and repeated death callbacks.
    if credited: _records[key]["state"] = "slain" # Require return to the original NPC rather than paying at the kill site.
    else: # Preserve a usable contract if another actor or hazard killed the target.
        _records[key]["spawned"] = false # Admit a replacement only on another visit.
        _records[key]["armed"] = false # Require leaving the site before a new encounter can begin.
        _records[key]["monster_position"] = _records[key].position # Restore the original reported site for the next visit.
        _records[key]["attempt"] += 1 # Keep replacement targets distinct from retained corpses and their loot records.

func rearm(key: String) -> void: # Admit a new attempt only after the player leaves an uncredited death site.
    if _records.has(key) and _records[key].state == "active": _records[key]["armed"] = true # Keep retry ownership in persistent visit state.

func claim(issuer: String, inventory: PlayerInventory) -> Dictionary: # Pay the exact original issuer's completed contract once through atomic inventory receipt.
    var key: String = key_for(issuer) # Resolve contract ownership from the real speaker rather than menu data.
    if not _records.has(key) or _records[key].state != "slain": return {"success": false, "message": "There Is No Completed Bounty To Claim."} # Reject premature, wrong-issuer and repeated reward requests.
    var amount: int = _records[key].reward # Read the exact accepted coin promise.
    var coins: InventoryStack = RadiantItemCatalogue.item(&"coins") # Reuse canonical currency weight and category.
    if inventory == null or not inventory.try_exchange_items(&"", 0, coins, amount): return {"success": false, "message": "Make Room For The Reward And Ask Me Again."} # Leave the earned reward pending if receipt cannot fit safely.
    _records[key]["state"] = "claimed" # Consume reward ownership only after successful physical inventory receipt.
    _active.erase(key) # Remove settled history from recurring encounter and marker work.
    return {"success": true, "message": "Thank You For Stopping The Attacks. Here Are Your %d Coins." % amount} # Confirm the promised settlement before dialogue closes.

func snapshot() -> Dictionary: # Freeze a detached primitive contract collection for the existing save worker.
    return _records.duplicate(true) # Preserve exact terms, health-independent progress and issuer identities.

func restore(data: Dictionary) -> void: # Restore validated contracts without spawning monsters or paying rewards.
    _records.clear() # Release the preceding runtime's contract state.
    _active.clear() # Release the preceding runtime's unfinished-work index.
    if not valid_snapshot(data): return # Keep malformed saved terms out of gameplay.
    for key: String in data: # Restore primitive history while indexing only unfinished work.
        _records[key] = data[key].duplicate(true) # Restore exact independently owned contract terms.
        for field: String in ["model", "seed", "attempt", "reward"]: _records[key][field] = int(_records[key][field]) # Normalize validated JSON numbers before typed gameplay use.
        for field: String in ["model", "seed"]: _records[key].giver[field] = int(_records[key].giver[field]) # Restore the original source actor's typed identity from decoded numeric primitives.
        if data[key].state in ["active", "slain"]: _active[key] = true # Preserve the bounded runtime-work index after loading.

static func valid_snapshot(data: Variant) -> bool: # Delegate pure saved-state validation without runtime scene dependencies.
    return BountySave.valid_snapshot(data) # Keep contract validation identical to the worker save path.

static func valid_record(key: String, value: Variant) -> bool: # Validate a prepared quote before admitting persistent ownership.
    return BountySave.valid_record(key, value) # Reuse scene-independent schema checks.

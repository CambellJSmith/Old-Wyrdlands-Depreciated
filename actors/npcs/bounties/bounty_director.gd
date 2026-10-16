extends Node # Coordinate accepted local bounties without simulating every reported location.
class_name BountyDirector # Compose persistent contracts, physical encounters and original-issuer return ownership.

const TOPIC: String = "local_bounty" # Identify the shared root dialogue action independently from casual branches.
const VISIT_RADIUS: float = 35.0 # Spawn the accepted monster when the player actually reaches its marked neighborhood.
const RETIRE_DISTANCE: float = 180.0 # Retain nearby combat and corpses while bounding remote actor simulation.
var journal: BountyJournal = BountyJournal.new() # Own saved primitive contracts independently from spawned actors.
var _placement: BountyPlacement # Reuse geography and loaded-collision checks.
var _actors: Node3D # Inherit actual exterior suspension and floating-origin rebasing.
var _monsters: Dictionary[String, Villager] = {} # Retain at most one living instance of each accepted target.
var _givers: Dictionary[String, Villager] = {} # Retain recovered roadside issuers only while the player is nearby.
var _corpses: Array[WeakRef] = [] # Keep defeated actors lootable until ordinary distance retirement.
var _elapsed: float = 0.0 # Bound scanning and encounter decisions independently from actor physics.
@onready var _terrain: InfiniteTerrain = $"../World/Terrain" # Resolve authoritative terrain coordinates and loaded ground.
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player" # Resolve the actual bounty participant.
@onready var _map: ExplorationTracker = $"../ExplorationMap" # Supply quest icons without revealing terrain.
@onready var _save: SaveSystem = $"../SaveSystem" # Restore quest progress after ordinary startup loads actor records.

func _ready() -> void: # Compose bounded runtime services and defer persisted startup state.
    _placement = BountyPlacement.new(_terrain) # Reuse one local placement service across contracts.
    _actors = get_node_or_null("../DynamicEntities/BountyActors") as Node3D # Reuse any surviving composed exterior actor owner.
    if _actors == null: # Allocate no per-site world subtree before an active game needs bounty ownership.
        _actors = Node3D.new() # Own all loaded bounty actors under one exterior frame.
        _actors.name = "BountyActors" # Give suspension and rebasing a stable native root.
        get_node("../DynamicEntities").add_child(_actors) # Inherit the same coordinate lifecycle as ordinary travelling effects.
    set_process(false) # Keep a game without accepted bounties out of recurring quest work.
    _restore.call_deferred() # Wait for parent startup and exploration restoration before adding saved icons.

func _restore() -> void: # Restore accepted work without replaying any encounters or rewards.
    journal.restore(_save.startup.get("bounties", {})) # Preserve compatibility with saves created before bounty contracts.
    _sync_markers(false) # Recreate accepted icons and retire any stale historical objective without sampling terrain.
    _update_processing() # Admit only actual unfinished contract or loaded actor work.

func topic_for(npc: Villager) -> String: # Offer bounty conversation to every currently talkable NPC regardless of occupation or species.
    if not is_instance_valid(npc) or not npc.can_talk(): return "" # Preserve normal living-speaker and combat eligibility.
    var record: Dictionary = journal.get_record(BountyJournal.key_for(str(npc.get_social_record().get("npc_id", "")))) # Resolve only this original speaker's contract.
    if record.is_empty(): return "Any Local Bounties?" # Allow any original talkable actor to share a local monster report.
    if record.state == "claimed": return "" # Keep settled contracts immune to repeated rewards or immediate rerolls.
    return "Claim My Bounty Reward" if record.state == "slain" else "About My Bounty" if record.state == "active" else "Any Local Bounties?" # Present the action appropriate to real accepted progress.

func prepare(npc: Villager) -> Dictionary: # Prepare exact terms only after the player explicitly asks this NPC about a bounty.
    if topic_for(npc).is_empty(): return {} # Reject unavailable or completed source actors.
    var identity: String = str(npc.get_social_record().get("npc_id", "")) # Retain the actor's canonical saved identity.
    var key: String = BountyJournal.key_for(identity) # Resolve this individual issuer's one stable contract.
    var record: Dictionary = journal.get_record(key) # Preserve an existing accepted or declined quote.
    if record.is_empty(): # Resolve one safe local report without recurring terrain work.
        var exterior: bool = npc.get_dialogue_terrain() == _terrain and npc.get_social_space() == _terrain.get_world_3d() # Distinguish actual world coordinates from city, cave and detached-room positions.
        var origin: Vector2 = Vector2(npc.world_position.x, npc.world_position.z) if exterior else _map.player_point # Use retained exterior geography when speaking inside a pocket space.
        var point: Vector3 = _placement.propose(origin, identity) # Select a bounded dry supported report near the actual source location.
        if not point.is_finite(): return {} # Keep unsafe or unavailable reports out of the map and encounter system.
        var parts: PackedStringArray = identity.split(":") # Recover original actor model and seed independently from temporary transformations.
        if parts.size() < 4: return {} # Require a stable reconstructable NPC identity.
        var giver: Dictionary = {"id": identity, "name": String(npc.name).replace("_", " ").capitalize(), "role": npc.role, "model": parts[parts.size() - 2].to_int(), "seed": parts[parts.size() - 1].to_int(), "world": exterior, "position": npc.world_position if exterior else Vector3(origin.x, 0.0, origin.y)} # Preserve exact original identity and truthful return geography.
        record = journal.offer(giver, point) # Freeze monster, location and reward before consent is shown.
    if record.is_empty(): return {} # Leave failed preparation non-destructive.
    var monster: String = BountyJournal.MONSTERS[record.model] # Reuse canonical implemented monster identity.
    var result: Dictionary = {"title": "%s · %s Bounty" % [record.giver.name, monster], "decline": "Not Right Now"} # Reuse native dialogue decision composition.
    if record.state == "slain": # Present a reward only after actual credited target death.
        result["opening"] = "You Stopped The %s That Was Attacking People. Your %d Coins Are Ready." % [monster, record.reward] # Confirm the exact completed bounty and promised amount.
        result["accept"] = "Claim %d Coins" % record.reward # Require deliberate reward collection from the original issuer.
    elif record.state == "active": # Give an honest reminder instead of accepting or spawning a duplicate quest.
        result["opening"] = "The %s Is Still A Threat. The Location Is Marked On Your Map. Return To Me After You Kill It For %d Coins." % [monster, record.reward] # Retain accepted terms and return ownership.
        result["accept"] = "Show The Location Again" # Allow map reminders without resetting combat or reward state.
    else: # Offer the concrete local monster report before the player accepts work.
        result["opening"] = "A %s Has Been Attacking People Nearby. I Can Mark Its Location On Your Map. Kill It, Then Return To Me For %d Coins." % [monster, record.reward] # Explain the complete requested hunt and return loop.
        result["accept"] = "Accept The Bounty" # Require explicit consent before adding an encounter marker.
    if _night_target(record) and record.state != "slain":
        result["opening"] += " Look for it at night, between 18:00 and 06:00."
    return result # Keep rendered menu data separate from authoritative terms.

func accept(npc: Villager, inventory: PlayerInventory) -> Dictionary: # Resolve consent against the actual original speaker and saved contract state.
    if not is_instance_valid(npc) or not npc.can_talk(): return {"success": false, "message": "This NPC Cannot Discuss The Bounty Right Now."} # Recheck actual source availability before mutating value.
    var identity: String = str(npc.get_social_record().get("npc_id", "")) # Use source identity rather than trusting rendered UI arguments.
    var key: String = BountyJournal.key_for(identity) # Resolve only this issuer's original contract.
    var record: Dictionary = journal.get_record(key) # Read authoritative progress at the moment of consent.
    if record.is_empty(): return {"success": false, "message": "Ask Me About The Bounty First."} # Reject stale or unprepared acceptance.
    var outcome: Dictionary = {} # Retain one concrete action result for the native menu.
    if record.state == "slain": outcome = journal.claim(identity, inventory) # Pay only the original issuer's completed contract once.
    elif record.state == "active": outcome = {"success": true, "message": "The Monster's Location Is Marked On Your Map. Return To Me After The Hunt."} # Reissue the existing hint without spawning or resetting the target.
    elif record.state == "offered" and journal.accept(key): outcome = {"success": true, "message": "I Have Marked The Location On Your Map. Return To Me For %d Coins After You Kill The Monster." % record.reward} # Activate future visit-triggered work after explicit consent.
    else: outcome = {"success": false, "message": "Finish Your Current Bounties Before Accepting More."} # Keep exhausted encounter budgets and already settled contracts non-destructive.
    npc.get_social_record()["bounty_pending"] = journal.get_record(key).state in ["active", "slain"] # Protect temporary issuer identity until its promised reward is settled.
    if journal.get_record(key).state == "claimed": # Remove this settled contract's return objective immediately.
        _map.record.remove_marker(key + ":hunt") # Retire only this original source's hunt icon.
        _map.record.remove_marker(key + ":return") # Retire only this original source's paid reward icon.
    _sync_markers() # Reflect hunt, earned reward or completed collection immediately.
    _update_processing() # Admit bounded encounter work only while needed.
    return outcome # Let the player read the exact accepted or settled outcome.

func _available() -> bool: # Admit encounters only during actual exterior gameplay with loaded collision.
    return _save.ready_to_save and _terrain.can_process() and _terrain.get_loaded_chunk_count() > 0 and _player.is_physics_processing() and _player._gameplay_input_enabled and not _player.get_health_state().is_dead() # Keep menus, pocket spaces, loading and death outside encounter spawning.

func _process(delta: float) -> void: # Scan accepted contracts only at a bounded cadence.
    _elapsed += delta # Retain elapsed decision time independently from monster physics.
    if _elapsed < 0.5: return
    _elapsed = 0.0 # Restart the bounded update cadence.
    _retire_wrong_forms() # Dawn must remove hostile night targets even while a menu owns input.
    if not _available(): return # Avoid terrain queries and spawning during suspended exterior gameplay.
    var point: Vector3 = _terrain.local_to_world_position(_player.global_position) # Resolve actual absolute player coordinates after any origin shift.
    var known: Dictionary[String, Villager] = {} # Build one bounded existing-actor index for the entire decision pass.
    for node: Node in get_tree().get_nodes_in_group("npc"): # Inspect the existing live population without generating or cloning source NPCs.
        if node is Villager and not node.is_queued_for_deletion(): known[str((node as Villager).get_social_record().get("npc_id", ""))] = node as Villager # Retain actual stable identities for duplication checks.
    for key: String in journal.work_keys(): # Visit only the bounded accepted unfinished contracts.
        var record: Dictionary = journal.get_record(key) # Resolve detached authoritative terms.
        if record.state not in ["active", "slain"]: continue # Keep unaccepted offers and paid history out of actor work.
        var giver: Villager = known.get(record.giver.id) as Villager # Prefer the existing original NPC whenever it is loaded.
        if giver != null and giver.get_dialogue_terrain() == _terrain and giver.get_social_space() == _terrain.get_world_3d(): journal.update_giver(key, giver.world_position) # Track truthful exterior return locations without reading pocket coordinates.
        if record.state == "slain": # Recover an unreachable retired world issuer only near its known return point.
            if giver == null and record.giver.world and point.distance_to(record.giver.position) < 45.0: _spawn_giver(key, record) # Restore the original identity and stock rather than replacing the bounty source.
            continue # Never respawn a successfully slain target.
        var destination: Vector3 = record.monster_position if record.spawned else record.position # Resume the same encountered target at its last actual world location.
        var distance: float = point.distance_to(destination) # Resolve actual visit distance independently from map terrain visibility.
        if not record.armed and distance > VISIT_RADIUS + 12.0: journal.rearm(key) # Require leaving after another cause killed an uncredited target.
        var monster: Villager = _monsters[key] if is_instance_valid(_monsters.get(key)) else null # Validate retained references before assigning a potentially freed target.
        if is_instance_valid(monster): # Keep native actor movement and health authoritative while nearby.
            journal.set_spawned(key, monster.world_position) # Preserve wounds separately in its existing persistent loot record.
            if point.distance_to(monster.world_position) > RETIRE_DISTANCE: # Retire remote encounters without healing or rerolling their original identity.
                if (monster as BountyMonster).human_form: monster.get_social_record()["bounty_human_affection"] = monster.get_affection()
                monster.queue_free() # Release native model and collision only after the player departs.
                _monsters.erase(key) # Leave the saved contract ready for later rematerialization.
        elif distance <= VISIT_RADIUS and journal.get_record(key).armed: _spawn_monster(key, journal.get_record(key)) # Spawn only on an accepted actual visit and only after physical grounding succeeds.
    _retire_return_actors(point) # Bound recovered giver and corpse lifetime independently from normal streamers.
    _sync_markers() # Keep hunt and return hints aligned with accepted progress and actual known locations.
    _update_processing() # Sleep after all contracts and remote retained actor work finish.

func _target_seed(record: Dictionary) -> int: # Resolve a stable target identity for this accepted attempt.
    return posmod(hash("bounty-target:%d:%d" % [record.seed, record.attempt]), 2147483647) # Distinguish replacements from retained previous corpses.

func _night_target(record: Dictionary) -> bool:
    return int(record.model) in [8, 10]

func _is_night() -> bool:
    var cycle: DayNightCycle = get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle
    return cycle != null and DayNightCycle.is_night_hour(cycle.get_time_of_day_hours())

func _human_today(record: Dictionary) -> bool:
    var cycle: DayNightCycle = get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle
    var elapsed: float = cycle.get_elapsed_world_hours() if cycle != null else 0.0
    var hour: float = cycle.get_time_of_day_hours() if cycle != null else 8.0
    var day: int = floori((elapsed + fposmod(hour - elapsed, 24.0)) / 24.0)
    var rng: RandomNumberGenerator = RandomNumberGenerator.new()
    rng.seed = hash("bounty-human:%d:%d:%d" % [record.seed, record.attempt, day])
    return rng.randi_range(1, 10) == 1 # One stable roll per target per day; visits and reloads cannot reroll it.

func _retire_wrong_forms() -> void:
    var night: bool = _is_night()
    for key: String in _monsters.keys():
        var actor: BountyMonster = _monsters[key] as BountyMonster if is_instance_valid(_monsters[key]) else null
        if actor == null: continue
        if not _night_target(journal.get_record(key)) or actor.human_form != night: continue
        journal.set_spawned(key, actor.world_position)
        if actor.human_form and night and _terrain.can_process() and _terrain.local_to_world_position(_player.global_position).distance_to(actor.world_position) <= RETIRE_DISTANCE:
            actor.become_monster(int(journal.get_record(key).model), _player)
            continue # Keep the witnessed actor alive and continue the same credited monster hunt.
        if actor.human_form: actor.get_social_record()["bounty_human_affection"] = actor.get_affection()
        actor.combat.cancel()
        actor.hide()
        actor.set_physics_process(false)
        actor.queue_free()
        _monsters.erase(key)

func _spawn_monster(key: String, record: Dictionary) -> bool: # Materialize one real hostile monster at the reached reported location.
    var human: bool = _night_target(record) and not _is_night()
    if human and not _human_today(record): return false
    var point: Vector3 = _placement.spawn_point(record.monster_position if record.spawned else record.position, _player) # Require real streamed ground and body clearance.
    if not point.is_finite(): return false # Retry later without accepting unsafe or unloaded placement.
    var seed_value: int = _target_seed(record) # Preserve the same saved health, inventory and magic across reloads.
    var monster: BountyMonster = BountyMonster.new() # Compose ordinary monster art and behavior with focused encounter targeting.
    monster.human_form = human
    monster.accuser = record.giver.name
    monster.name = "%s Bounty Target" % BountyJournal.MONSTERS[record.model] # Present the reported monster with a readable scene identity.
    monster.set_meta("spawn_seed", seed_value) # Preserve ordinary NPC initialization and saved record identity.
    var route: Array[Vector2] = [Vector2(point.x, point.z), Vector2(point.x + 0.75, point.z)] # Supply a bounded local fallback route while combat owns actual pursuit.
    monster.configure(_terrain, {"model": record.model, "role": "bounty_monster", "seed": seed_value, "route": route, "start": 0}) # Bind the original persistent health and inventory contract.
    monster.world_position = point # Start only on validated absolute physical ground.
    _actors.add_child(monster) # Inherit exterior suspension, ordinary physics and floating-origin rebasing.
    if human:
        monster._replace_form(0) # Retain the target's health, loot and stable identity in a talkable human body.
        monster.name = "Accused Traveller"
        monster.set_affection(float(monster.get_social_record().get("bounty_human_affection", 100.0)))
    else:
        monster.set_affection(AffectionState.HATE) # Make the accepted target immediately hostile to the player.
        monster.combat.target = _player # Begin the requested player encounter rather than a peaceful patrol.
    monster.health.died.connect(_monster_died.bind(key, monster)) # Observe actual authoritative death and synchronous source attribution.
    _monsters[key] = monster # Retain exactly one live instance for this accepted contract.
    journal.set_spawned(key, point) # Preserve actual encountered position before a save or another decision pass.
    return true # Report an accepted physical encounter.

func _monster_died(key: String, monster: Villager) -> void: # Mark actual player kills without paying rewards at the battle site.
    journal.mark_slain(key, not (monster as BountyMonster).human_form and monster.get_damage_source() == _player) # Killing a peaceful human is not a completed monster hunt.
    _monsters.erase(key) # Release living encounter ownership immediately after authoritative death.
    _corpses.append(weakref(monster)) # Retain the real defeated body for ordinary looting nearby.
    _sync_markers() # Replace the hunt icon with the original-issuer return hint after credited death.
    _update_processing() # Keep outstanding return or corpse retirement work admitted.

func _spawn_giver(key: String, record: Dictionary) -> void: # Recover the same retired world NPC near the player's reached return marker.
    var saved: Dictionary = LootSession.records.get(record.giver.id, {}) # Reuse the original health, affection and inventory rather than creating a new reward source.
    if saved.is_empty() or saved.health.is_dead(): return # Preserve real issuer death instead of resurrecting an unavailable source.
    var point: Vector3 = _placement.spawn_point(record.giver.position, _player) # Require loaded collision and clear space for the original actor.
    if not point.is_finite(): return # Retry later rather than placing a giver inside scenery or the player.
    var giver: Villager = Villager.new() # Recreate only an unloaded original actor under its saved identity.
    giver.name = record.giver.name # Preserve the familiar source label.
    giver.set_meta("spawn_seed", record.giver.seed) # Match the exact original loot and relationship identity.
    var route: Array[Vector2] = [Vector2(point.x, point.z), Vector2(point.x + 0.75, point.z)] # Keep a recovered roadside issuer close to the marked return site.
    giver.configure(_terrain, {"model": record.giver.model, "role": record.giver.role, "seed": record.giver.seed, "route": route, "start": 0}) # Reuse original persistent inventory and health without changing occupation.
    giver.world_position = point # Place the original source on verified exterior ground.
    _actors.add_child(giver) # Inherit ordinary world-space lifetime and rebasing.
    giver.add_to_group("bounty_return_giver") # Let ordinary population spawning recognize this retained original identity.
    _givers[key] = giver # Retain bounded return ownership until ordinary departure retirement.
    journal.update_giver(key, point) # Keep the map accurate after a small physical clearance detour.

func _retire_return_actors(point: Vector3) -> void: # Release distant recovered issuers and corpses without removing visible nearby participants.
    for key: String in _givers.keys(): # Inspect only original actors recovered by this director.
        if not is_instance_valid(_givers[key]): _givers.erase(key); continue # Validate retained sources before assigning a freed typed instance.
        var giver: Villager = _givers[key] # Resolve the surviving original source.
        if point.distance_to(giver.world_position) > RETIRE_DISTANCE and not giver.is_adventuring_with_player(): # Preserve recruited source actors under existing party ownership.
            giver.queue_free() # Leave its original persistent record available for another unpaid return visit.
            _givers.erase(key) # Release departed native source ownership.
    var retained: Array[WeakRef] = [] # Keep only nearby surviving defeated actors.
    for reference: WeakRef in _corpses: # Visit bounded dead-target ownership once per decision pass.
        var corpse: Villager = reference.get_ref() as Villager # Resolve a surviving defeated actor weakly.
        if not is_instance_valid(corpse): continue # Release expired actor references.
        if point.distance_to(corpse.world_position) > RETIRE_DISTANCE: corpse.queue_free() # Retire only remote bodies after looting opportunity has passed.
        else: retained.append(reference) # Retain nearby actual corpse inventory and presentation.
    _corpses = retained # Drop remote native body ownership.

func _sync_markers(active_only: bool = true) -> void: # Add only quest hints without revealing terrain or changing unrelated destination sources.
    for key: String in journal.work_keys() if active_only else journal.keys(): # Keep completed history out of recurring updates while cleaning historical icons once on load.
        var record: Dictionary = journal.get_record(key) # Read actual accepted contract state.
        if record.state == "slain": _map.record.remove_marker(key + ":hunt") # Retire only this completed hunt's superseded objective.
        else: _map.record.remove_marker(key + ":return") # Keep return icons exclusive to earned original-source rewards.
        if record.state == "active": # Show the reported or last encountered monster location independently from exploration.
            var point: Vector3 = record.monster_position if record.spawned else record.position # Preserve the actual known hunt destination.
            _map.add_marker(key + ":hunt", "Slay The %s" % BountyJournal.MONSTERS[record.model], Vector2(point.x, point.z), "bounty") # Add a source-owned hunt icon without terrain sampling.
        elif record.state == "slain": _map.add_marker(key + ":return", "Return To %s · %d Coins" % [record.giver.name, record.reward], Vector2(record.giver.position.x, record.giver.position.z), "bounty_return") # Guide the player back to the original reward source.
        else: _map.record.remove_marker(key + ":hunt") # Leave unaccepted reports and completed rewards off the map.

func snapshot() -> Dictionary: # Capture exact live target positions before the existing save worker freezes primitive state.
    for key: String in _monsters: # Visit only actually spawned accepted monsters.
        if is_instance_valid(_monsters[key]) and (_monsters[key] as BountyMonster).human_form: _monsters[key].get_social_record()["bounty_human_affection"] = _monsters[key].get_affection()
        if is_instance_valid(_monsters[key]): journal.set_spawned(key, _monsters[key].world_position) # Keep saved wounded targets at their actual absolute location.
    return journal.snapshot() # Preserve contracts separately from existing NPC health and loot records.

func _update_processing() -> void: # Remove idle games and completed quest history from recurring encounter simulation.
    set_process(journal.active_count() > 0 or not _monsters.is_empty() or not _givers.is_empty() or not _corpses.is_empty()) # Tick only unfinished contracts or actual nearby retained actors.

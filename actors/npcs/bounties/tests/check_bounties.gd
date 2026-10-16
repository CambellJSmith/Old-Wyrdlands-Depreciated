extends SceneTree # Exercise real NPC dialogue, marked visits, monster combat, wound persistence and original-source rewards.

const PLAYER: PackedScene = preload("res://actors/player/first_person_player.tscn") # Use actual health, currency inventory, input and spell composition.
const DIALOGUE: PackedScene = preload("res://application/ui/dialogue/dialogue_interaction.tscn") # Use scene-authored native consent controls.

class Terrain extends InfiniteTerrain: # Isolate unrelated world generation while retaining real coordinate and collision contracts.
    func get_height_at(_point: Vector2) -> float: return 0.0 # Match native flat fixture ground.
    func has_water_at(_point: Vector2) -> bool: return false # Keep physical encounter sites dry in this controlled fixture.
    func get_loaded_chunk_count() -> int: return 1 # Admit only the fixture's actually registered collision world.

class Player extends FirstPersonPlayer: # Preserve actual player resources while controlling fixture travel explicitly.
    func _physics_process(_delta: float) -> void: pass # Keep unrelated input and terrain movement outside this quest regression.

class Save extends SaveSystem: # Expose real startup and readiness facts without unrelated autosave UI.
    func _ready() -> void: pass # Keep isolated fixture setup independent from production startup generation.
    func _process(_delta: float) -> void: pass # Let each test control persisted snapshots explicitly.

class Map extends ExplorationTracker: # Keep the actual marker model without generating observed terrain in the fixture.
    func _ready() -> void: pass # Let the quest service own explicit test startup restoration.
    func _physics_process(_delta: float) -> void: pass # Leave marker-only assertions independent from map terrain sampling.

class Dialogue extends DialogueInteraction: # Adapt only unavailable headless mouse capture for actual native dialogue flow.
    func _gameplay_active() -> bool: return is_instance_valid(_player) and _player.is_physics_processing() and _player._gameplay_input_enabled and not _player.get_health_state().is_dead() # Preserve live gameplay admission without requiring a physical display.

class Settlements extends SettlementStreamer: # Keep unrelated settlement generation outside original-issuer deduplication checks.
    func _ready() -> void: pass # Retain the existing typed composition without generating buildings.
    func _process(_delta: float) -> void: pass # Keep native actor identity checks explicitly controlled.

class Population extends VillagerPopulationStreamer: # Exercise actual population membership and spawning without regional generation.
    func _ready() -> void: pass # Leave unrelated route sampling outside this identity fixture.
    func _process(_delta: float) -> void: pass # Preserve explicit controlled spawning checks.

var _game: Node3D # Own the actual production-style fixture composition.
var _terrain: Terrain # Retain authoritative fixture terrain and floating-origin conversion.
var _player: FirstPersonPlayer # Retain the actual bounty participant.
var _map: ExplorationTracker # Retain the real independent marker model.
var _director: BountyDirector # Exercise production contract, spawn, return and reward ownership.
var _dialogue: DialogueInteraction # Exercise real scene-authored accept and decline signals.
var _dynamic: Node3D # Own native player and retained quest actors.

func _initialize() -> void: # Begin after production classes and physics services initialize.
    run.call_deferred() # Compose controlled native gameplay fixtures after startup.

func giver(model: int, seed_value: int, point: Vector3, role: String = "resident") -> Villager: # Compose a real original NPC with actual imported art and persistent stock.
    var npc: Villager = Villager.new() # Use the same actor class as ordinary towns, cities and roadside encounters.
    npc.name = "Bounty Issuer %d" % seed_value # Give the player a readable original source identity.
    npc.set_meta("spawn_seed", seed_value) # Retain the source's ordinary initialization identity.
    var route: Array[Vector2] = [Vector2(point.x, point.z), Vector2(point.x + 0.75, point.z)] # Supply an actual native exterior route contract.
    npc.configure(_terrain, {"model": model, "role": role, "seed": seed_value, "route": route, "start": 0}) # Bind original inventory, health, affection and model identity.
    npc.world_position = point # Place the source in authoritative world coordinates.
    _dynamic.add_child(npc) # Initialize actual actor and imported model composition.
    npc.set_physics_process(false) # Keep source route movement independent from controlled conversation distance.
    npc.set_process(false) # Keep imported pose evaluation outside exact transaction timing.
    return npc # Supply the original actor rather than a quest-specific proxy.

func move_player(point: Vector3) -> void: # Simulate actual exterior travel through native actor placement.
    _player.global_position = _terrain.world_to_local_position(point) # Preserve authoritative world-to-scene conversion.
    for frame: int in range(2): await physics_frame # Register player collision before the next encounter decision.

func update() -> void: # Advance one bounded production encounter decision explicitly.
    _director._process(0.6) # Exercise actual visit, materialization, marker and retirement logic.
    _director.set_process(false) # Keep subsequent fixture waits independent from uncontrolled decision ticks.

func roundtrip(value: Dictionary) -> Dictionary: # Exercise the same JSON and codec conversion used by real save files.
    var encoded: Variant = SaveCodec.encode(value) # Freeze supported native resources and primitive world coordinates.
    assert(SaveCodec.valid(encoded)) # Require the encoded fixture to be save-compatible.
    var parsed: Variant = JSON.parse_string(JSON.stringify(encoded)) # Decode actual JSON numeric and dictionary representations.
    assert(SaveCodec.valid(parsed)) # Validate the persisted representation rather than only native dictionaries.
    return SaveCodec.decode(parsed) # Restore through production primitive and resource decoding.

func coins(inventory: PlayerInventory) -> int: # Count authoritative physical player currency.
    var stack: InventoryStack = RadiantOfferService.find_item(inventory, &"coins") # Reuse actual stock lookup.
    return stack.get_quantity() if stack != null else 0 # Report only actual existing coins.

func run() -> void: # Verify the complete accepted hunt and return loop using native gameplay components.
    _game = Node3D.new() # Own the same sibling structure used by production services.
    root.add_child(_game) # Admit fixture scene ownership.
    var world: Node3D = Node3D.new() # Supply ordinary terrain composition.
    world.name = "World" # Match production service paths.
    _game.add_child(world) # Attach exterior ownership.
    _terrain = Terrain.new() # Keep terrain queries deterministic while retaining real physics.
    _terrain.name = "Terrain" # Match composed geography lookup.
    world.add_child(_terrain) # Initialize native coordinate ownership.
    _terrain.set_process(false) # Disable unrelated procedural chunk generation.
    _terrain.set_physics_process(false) # Keep origin rebasing under explicit test control.
    var floor_body: StaticBody3D = StaticBody3D.new() # Supply genuinely loaded exterior collision.
    var collider: CollisionShape3D = CollisionShape3D.new() # Compose fixture floor collision.
    var shape: BoxShape3D = BoxShape3D.new() # Cover all bounded reported locations with actual native ground.
    shape.size = Vector3(4000.0, 1.0, 4000.0) # Keep physical support beneath every local quest proposal.
    collider.shape = shape # Bind the native floor volume.
    floor_body.add_child(collider) # Attach physical shape ownership.
    floor_body.position.y = -0.5 # Match sampled ground to the actual collider surface.
    _game.add_child(floor_body) # Register the physical exterior floor.
    _dynamic = Node3D.new() # Supply ordinary floating-origin player and quest actor ownership.
    _dynamic.name = "DynamicEntities" # Match production scene paths.
    _game.add_child(_dynamic) # Attach dynamic actor composition.
    _player = PLAYER.instantiate() as FirstPersonPlayer # Compose the actual player resources and controls.
    _player.set_script(Player) # Isolate unrelated movement without replacing persistent player services.
    _player.name = "Player" # Match existing service lookup.
    _dynamic.add_child(_player) # Initialize native player health and inventory.
    var save: Save = Save.new() # Supply real optional startup and readiness facts.
    save.name = "SaveSystem" # Match production quest restore lookup.
    save.ready_to_save = true # Admit fully initialized controlled gameplay.
    _game.add_child(save) # Attach fixture persistence ownership.
    _map = Map.new() # Retain the actual marker and exploration record.
    _map.name = "ExplorationMap" # Match existing source-owned destination composition.
    _game.add_child(_map) # Initialize independent map ownership.
    var cycle: DayNightCycle = load("res://world/environments/basic_world.tscn").instantiate() as DayNightCycle
    _game.add_child(cycle)
    cycle.set_process(false)
    cycle.set_time_of_day_hours(20.0)
    _director = BountyDirector.new() # Exercise the production persistent contract director.
    _director.name = "Bounties" # Match dialogue and save integration paths.
    _game.add_child(_director) # Bind actual terrain, map, player and save services.
    _dialogue = DIALOGUE.instantiate() as DialogueInteraction # Compose native ordinary conversation and consent UI.
    _dialogue.set_script(Dialogue) # Adapt headless mouse capture without replacing conversation logic.
    _game.add_child(_dialogue) # Initialize native topics and consent signals.
    _dialogue.set_process(false) # Keep live speaker checks explicitly controlled.
    for frame: int in range(3): await physics_frame # Finish deferred startup and actual collision registration.
    var sources: Array[Villager] = [] # Verify bounty access across all existing talkable NPC families.
    var models: Array[int] = [0, 1, 2, 4, 7, 9, 11, 12] # Include ordinary people, orcs, ghosts, wizards, knights, kings and shadows.
    for index: int in range(models.size()): # Exercise occupation-independent real source actors.
        var npc: Villager = giver(models[index], 830000 + index, Vector3(float(index) * 6.0, 0.04, 1.5)) # Retain independent original actor identities.
        sources.append(npc) # Keep original source instances for wrong-source credit coverage.
        assert(not _director.topic_for(npc).is_empty()) # Offer a bounty to every actual talkable model without a role restriction.
        assert(not _director.prepare(npc).is_empty()) # Require a concrete supported local report for each real source.
    var source: Villager = sources[0] # Choose one original individual for the complete native quest loop.
    var identity: String = source.get_social_record().npc_id # Retain canonical original source ownership.
    var key: String = BountyJournal.key_for(identity) # Resolve this original NPC's contract.
    var offered: Dictionary = _director.journal.get_record(key) # Freeze exact quoted monster, location and currency terms.
    assert(_dialogue.open_dialogue(source)) # Open ordinary production conversation in actual interaction range.
    assert(_dialogue._menu._visible_topics[0] == BountyDirector.TOPIC) # Keep the bounty action on the first native topic page.
    _dialogue._menu.topic_selected.emit(BountyDirector.TOPIC) # Ask about the report through the real topic signal.
    _dialogue._menu.encounter_selected.emit(false) # Decline through the authored explicit decision control.
    assert(_director.journal.get_record(key) == offered and _map.record.get_markers().is_empty()) # Preserve stable terms without accepting work or adding a destination.
    _dialogue._menu.topic_selected.emit(BountyDirector.TOPIC) # Reopen the same original source quote.
    _dialogue._menu.encounter_selected.emit(true) # Accept the actual promised hunt through native consent.
    _director.set_process(false) # Keep visit timing explicit after acceptance wakes the service.
    assert(_director.journal.get_record(key).state == "active" and _director._monsters.is_empty()) # Accept work without spawning at the giver or before a visit.
    assert(_map.record.get_markers().has(key + ":hunt") and not _map.record.has_visited(Vector2(offered.position.x, offered.position.z))) # Add a hunt icon without inventing terrain exploration.
    _dialogue.close_dialogue() # Restore gameplay before exterior encounter decisions.
    update() # Check accepted work while still near the original source.
    assert(_director._monsters.is_empty()) # Keep the monster unspawned until its actual marked location is reached.
    await move_player(offered.position + Vector3(0.0, 0.0, 9.0)) # Travel into the reported neighborhood with native collision.
    update() # Trigger the next actual accepted visit.
    var monster: Villager = _director._monsters.get(key) as Villager # Resolve the real materialized target.
    assert(monster != null and monster is BountyMonster and monster.combat is BountyCombat and monster.combat.target == _player) # Spawn an implemented hostile monster focused on the arriving player.
    monster.set_physics_process(false) # Isolate exact wound and persistence checks from ongoing attack motion.
    var target_id: String = monster.get_social_record().npc_id # Retain the actual persistent monster identity.
    assert(MagicImpact.damage(monster, _player, 15.0, monster.global_position) == 15.0) # Wound through real attributed protected damage delivery.
    assert(monster.health.state.get_health() == 85.0) # Retain authoritative actual target wounds.
    var accepted_save: Dictionary = roundtrip(_director.snapshot()) # Save actual accepted runtime progress through JSON and codec conversion.
    assert(BountySave.valid_snapshot(accepted_save)) # Accept actual JSON numeric primitives without rejecting a legitimate saved contract.
    var target_save: Dictionary = roundtrip(monster.get_social_record()) # Save actual target health, loot, relationships and magic separately.
    await move_player(offered.position + Vector3(500.0, 0.0, 0.0)) # Leave the target far enough to trigger bounded ordinary retirement.
    update() # Retire the remote live monster without healing its persistent record.
    for frame: int in range(2): await physics_frame # Finish native actor disposal.
    assert(not is_instance_valid(monster) and not _director._monsters.has(key)) # Release the distant physical instance while preserving accepted work.
    _director.journal.restore(accepted_save) # Restore the same accepted contract after serialized runtime replacement.
    LootSession.records[target_id] = target_save # Restore the same original actor state through the production record registry.
    await move_player(offered.position + Vector3(0.0, 0.0, 9.0)) # Revisit the actual marked target position.
    update() # Materialize only the same saved accepted monster.
    monster = _director._monsters.get(key) as Villager # Resolve its restored real physical instance.
    assert(monster != null and monster.get_social_record().npc_id == target_id and monster.health.state.get_health() == 85.0) # Preserve target identity and wounds across retirement, JSON restoration and revisits.
    assert(monster.combat.eligible(_player) and not monster.combat.eligible(sources[2])) # Focus the requested encounter on the player rather than unrelated bystanders.
    var prior_distance: float = monster.global_position.distance_to(_player.global_position) # Retain actual native pursuit distance before combat advances.
    var prior_health: float = _player.get_health_state().get_health() # Retain actual player vitality before the hostile encounter advances.
    for frame: int in range(240): await physics_frame # Run real imported-monster movement, attack and spell decisions against the arriving player.
    assert(monster.combat.active and (monster.global_position.distance_to(_player.global_position) < prior_distance - 0.2 or _player.get_health_state().get_health() < prior_health)) # Require actual pursuit or attributed attack damage rather than only a stored target reference.
    monster.set_physics_process(false) # Keep subsequent death attribution exact.
    MagicImpact.damage(monster, sources[2], 10000.0, monster.global_position) # Kill this target through an actual unrelated NPC source.
    assert(_director.journal.get_record(key).state == "active" and not _director.journal.get_record(key).armed) # Grant no player reward for a bystander's kill.
    update() # Recheck while the player remains at the same reported site.
    assert(not _director._monsters.has(key)) # Spawn no immediate replacement inside the same visit.
    await move_player(offered.position + Vector3(60.0, 0.0, 0.0)) # Leave the uncredited attempt's marked neighborhood.
    update() # Rearm only after actual departure.
    await move_player(offered.position + Vector3(0.0, 0.0, 9.0)) # Return for a new deliberate hunt attempt.
    update() # Spawn the replacement with separate persistent corpse identity.
    monster = _director._monsters.get(key) as Villager # Resolve the actual replacement target.
    assert(monster != null and monster.get_social_record().npc_id != target_id) # Keep the replacement distinct from the previous corpse and its loot.
    monster.set_physics_process(false) # Isolate the actual credited kill from ongoing movement.
    MagicImpact.damage(monster, _player, 10000.0, monster.global_position) # Kill the accepted target through actual player-attributed damage.
    assert(_director.journal.get_record(key).state == "slain" and _map.record.get_markers().has(key + ":return") and not _map.record.get_markers().has(key + ":hunt")) # Earn return ownership and replace the hunt marker without paying at the battle site.
    var inventory: PlayerInventory = _player.get_node("PlayerInventory") as PlayerInventory # Resolve authoritative physical reward receipt.
    assert(coins(inventory) == 0 and not _director.journal.claim(sources[1].get_social_record().npc_id, inventory).success) # Pay nothing immediately or through a different NPC.
    assert(inventory.try_add_item(&"bounty_test_weight", "Fixture Weight", inventory.get_maximum_weight(), 1)) # Fill actual carrying capacity before claiming earned currency.
    await move_player(source.world_position + Vector3(0.0, 0.0, -2.0)) # Return to the original source within ordinary conversation reach.
    assert(_dialogue.open_dialogue(source)) # Reopen native conversation with the same original individual.
    _dialogue._menu.topic_selected.emit(BountyDirector.TOPIC) # Ask for the actual earned reward.
    _dialogue._menu.encounter_selected.emit(true) # Attempt physical receipt through native consent while inventory is full.
    assert(_director.journal.get_record(key).state == "slain" and coins(inventory) == 0) # Preserve the entire reward pending after a failed carrying-capacity check.
    inventory.remove_item(&"bounty_test_weight", 1) # Make actual physical room for the promised coins.
    _dialogue._menu.encounter_selected.emit(true) # Retry the same original issuer's still-pending reward.
    assert(_director.journal.get_record(key).state == "claimed" and coins(inventory) == int(offered.reward)) # Pay exactly the stable promised quantity once.
    _dialogue._menu.encounter_selected.emit(true) # Probe a repeated stale acceptance after completion.
    assert(coins(inventory) == int(offered.reward) and _director.topic_for(source).is_empty() and not _map.record.get_markers().has(key + ":return")) # Prevent duplicate payment and retire the completed objective.
    _dialogue.close_dialogue() # Release native conversation ownership after the paid confirmation.
    var paid: BountyJournal = BountyJournal.new() # Verify settled progress independently from live scene actors.
    paid.restore(roundtrip(_director.snapshot())) # Restore actual settled contract history through JSON and codec conversion.
    assert(not paid.claim(identity, inventory).success and paid.active_count() == 0) # Keep paid rewards consumed after a saved-state reload.
    var roadside: Villager = giver(2, 840001, Vector3(100.0, 0.04, 0.0), "radiant_challenger") # Supply a real temporary NPC that would ordinarily retire after its encounter.
    assert(not _director.prepare(roadside).is_empty() and _director.accept(roadside, inventory).success) # Let temporary NPCs issue the same explicit persistent bounty as residents.
    _director.set_process(false) # Keep recovered-source timing explicit.
    var roadside_id: String = roadside.get_social_record().npc_id # Retain exact original temporary issuer identity.
    var roadside_key: String = BountyJournal.key_for(roadside_id) # Resolve that individual's accepted contract.
    var original_stock: LootStorage = roadside.get_inventory() # Retain the real original actor's inventory ownership.
    _director.journal.mark_slain(roadside_key, true) # Set up a completed contract for independent original-issuer recovery coverage.
    var radiant: RadiantEventDirector = RadiantEventDirector.new() # Exercise production transient-record retirement rather than mocking deletion rules.
    _game.add_child(radiant) # Bind actual ordinary event composition.
    radiant.set_process(false) # Keep random unrelated encounter scheduling outside this return fixture.
    radiant._record_id = roadside_id # Select the actual accepted temporary issuer's record for retirement.
    radiant._reset() # Exercise ordinary event completion and record cleanup.
    assert(LootSession.records.has(roadside_id)) # Preserve an unpaid bounty's original source record after radiant retirement.
    roadside.free() # Remove the original loaded body while retaining its accepted identity and stock.
    await move_player(Vector3(100.0, 0.04, 2.0)) # Reach the original retired source's known return neighborhood.
    update() # Recover an unloaded issuer only when the player actually returns nearby.
    var recovered: Villager = _director._givers.get(roadside_key) as Villager # Resolve the actual recovered original source.
    assert(recovered != null and recovered.get_social_record().npc_id == roadside_id and recovered.get_inventory() == original_stock) # Restore exact original identity and stock without replacing the bounty source.
    recovered.set_physics_process(false) # Keep return transaction and streaming identity checks exact.
    var settlements: SettlementStreamer = Settlements.new() # Supply the ordinary streamer's typed settlement sibling.
    settlements.name = "Settlements" # Match production population paths.
    world.add_child(settlements) # Compose optional unrelated world placement ownership.
    var population: VillagerPopulationStreamer = Population.new() # Exercise actual recovered-source membership and native duplicate prevention.
    world.add_child(population) # Bind actual terrain, player and settlement paths.
    assert(population._villager_children().has(recovered)) # Count recovered sources against ordinary population identity and capacity.
    var returned: Dictionary = _director.journal.get_record(roadside_key) # Read stable original model and seed terms.
    var duplicate_route: Array[Vector2] = [Vector2(100.0, 0.0), Vector2(100.75, 0.0)] # Supply a normal deterministic original-source spawn definition.
    var duplicate_definitions: Array[Dictionary] = [{"model": returned.giver.model, "role": returned.giver.role, "seed": returned.giver.seed, "route": duplicate_route, "start": 0}] # Reuse the original saved actor identity exactly.
    population._spawn("bounty-return-fixture", duplicate_definitions, Vector2(100.0, 0.0)) # Attempt normal streaming while the recovered source already exists.
    var originals: int = 0 # Count actual instances retaining this original source identity.
    for node: Node in get_nodes_in_group("npc"): # Inspect the actual current native actor population.
        if node is Villager and str((node as Villager).get_social_record().get("npc_id", "")) == roadside_id: originals += 1 # Count only the same original issuer.
    assert(originals == 1) # Keep streaming and recovery from duplicating NPC inventory or reward ownership.
    var before_reward: int = coins(inventory) # Retain actual physical currency before settling the recovered issuer.
    assert(_director.accept(recovered, inventory).success and coins(inventory) == before_reward + int(returned.reward)) # Settle the exact accepted reward with the recovered original actor once.
    assert(not _director.accept(recovered, inventory).success) # Reject repeated paid consent from the recovered source.
    var bounded: BountyJournal = BountyJournal.new() # Exercise active encounter budget independently from live actor counts.
    for index: int in range(BountyJournal.MAXIMUM_ACTIVE + 1): # Prepare one more stable contract than simultaneous work permits.
        var owner: Dictionary = {"id": "npc:resident:0:%d" % index, "name": "Fixture Source", "role": "resident", "model": 0, "seed": index, "world": true, "position": Vector3.ZERO} # Supply a valid original actor identity.
        bounded.offer(owner, Vector3(float(index) * 300.0, 0.04, 0.0)) # Prepare concrete stable terms without activating work.
        assert(bounded.accept(BountyJournal.key_for(owner.id)) == (index < BountyJournal.MAXIMUM_ACTIVE)) # Admit accepted work only within the bounded encounter allowance.
    var persisted: Dictionary = roundtrip(bounded.snapshot()) # Exercise actual JSON state at the active work limit.
    assert(BountySave.valid_snapshot(persisted)) # Restore legitimate bounded accepted work without losing exact terms.
    var damaged: Dictionary = persisted.duplicate(true) # Isolate malformed reward state from the valid saved contracts.
    var damaged_key: String = damaged.keys()[0] # Resolve one stable original contract identity.
    damaged[damaged_key]["reward"] = -1 # Simulate a malformed persisted currency promise.
    assert(not BountySave.valid_snapshot(damaged)) # Reject unsafe reward data before restoring or paying a contract.
    for model: int in [8, 10]:
        var night_record: Dictionary = offered.duplicate(true)
        night_record.model = model
        night_record.state = "active"
        night_record.spawned = false
        night_record.armed = true
        night_record.attempt = 0
        night_record.position = Vector3(700.0, 0.04, 700.0)
        night_record.monster_position = night_record.position
        cycle.set_time_of_day_hours(12.0)
        var appearances: int = 0
        for seed_value: int in range(1000):
            night_record.seed = seed_value
            if _director._human_today(night_record): appearances += 1
        assert(appearances >= 65 and appearances <= 135)
        night_record.seed = 0
        while _director._human_today(night_record): night_record.seed += 1
        _director.journal.restore({key: night_record})
        await move_player(night_record.position + Vector3(0, 0, 9))
        update()
        assert(not _director._monsters.has(key)) # No daytime monster or human on a failed roll.
        while not _director._human_today(night_record): night_record.seed += 1
        _director.journal.restore(roundtrip({key: night_record}))
        update()
        var human: BountyMonster = _director._monsters[key] as BountyMonster
        human.set_physics_process(false)
        assert(human.human_form and human.model_index == 0 and human.can_talk())
        assert(human.combat.target == null and not human.can_adventure_with_player(_player))
        assert(human.get_dialogue_opening().contains(night_record.giver.name) and human.get_dialogue_opening().contains("falsely accusing"))
        await move_player(human.world_position + Vector3(0, 0, 2))
        assert(_dialogue.open_dialogue(human))
        assert(_dialogue._opening_line == human.get_dialogue_opening())
        _dialogue.close_dialogue()
        var human_identity: String = human.get_social_record().npc_id
        human.health.state.set_health(73.0)
        var human_position: Vector3 = human.world_position
        var human_inventory: LootStorage = human.get_inventory()
        assert(_dialogue.open_dialogue(human)) # Witness nightfall during the actual conversation.
        cycle.set_time_of_day_hours(18.0)
        update()
        await physics_frame
        var night_actor: BountyMonster = _director._monsters[key] as BountyMonster
        assert(night_actor == human and not human.is_queued_for_deletion())
        assert(night_actor.world_position == human_position and night_actor.get_inventory() == human_inventory)
        assert(not _dialogue.is_dialogue_open() and _player._gameplay_input_enabled)
        assert(night_actor.combat is BountyCombat and not night_actor.can_talk())
        night_actor.set_physics_process(false)
        assert(not night_actor.human_form and night_actor.model_index == model)
        assert(night_actor.get_social_record().npc_id == human_identity and night_actor.health.state.get_health() == 73.0)
        assert(night_actor.combat.target == _player)
        assert(_director.journal.get_record(key).state == "active")
        if model == 10:
            MagicImpact.damage(night_actor, _player, 1000.0, night_actor.global_position)
            assert(_director.journal.get_record(key).state == "slain") # The witnessed transformation continues the normal credited bounty path.
            assert(not _director._monsters.has(key))
            continue
        cycle.set_time_of_day_hours(6.0)
        _player._gameplay_input_enabled = false # Dawn retires the monster even during a menu.
        update()
        assert(not _director._monsters.has(key) and night_actor.is_queued_for_deletion())
        _player._gameplay_input_enabled = true
        await physics_frame
    _game.free() # Retire actual native actors, imported visuals, collision and UI together.
    print("PASS any talkable NPC bounty: native consent, map hint, real hostile visit, wounded JSON/revisit restoration, kill credit, original-source atomic rewards, roadside recovery, streaming deduplication, work limits and save validation") # Report the complete native hunt and return loop.
    quit() # Finish the production component regression.

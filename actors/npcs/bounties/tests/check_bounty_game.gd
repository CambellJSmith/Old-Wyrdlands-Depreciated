extends "res://actors/magic/tests/check_magic_game.gd" # Reuse full production startup and an isolated native save folder.

func _initialize() -> void: # Begin after the production game resources register.
    _folder = "user://bounty-game-test-" + str(Time.get_ticks_usec()) # Keep quest persistence checks separate from player saves.
    run.call_deferred() # Let native gameplay initialization proceed before snapshot checks.

func run() -> void: # Verify accepted, earned and paid contracts through actual game save files and complete reloads.
    var game: Node3D = await spawn() # Load actual terrain, actors, UI, quest composition and save readiness.
    var director: BountyDirector = game.get_node("Bounties") as BountyDirector # Resolve production persistent contract ownership.
    var player: FirstPersonPlayer = game.get_node("DynamicEntities/Player") as FirstPersonPlayer # Resolve authoritative player inventory and world position.
    var terrain: InfiniteTerrain = game.get_node("World/Terrain") as InfiniteTerrain # Use actual generated and loaded terrain coordinates.
    var world: Vector3 = terrain.local_to_world_position(player.global_position) # Keep source placement in absolute exterior coordinates.
    var ground: CampSampler = CampSampler.new(terrain) # Match actual terrain triangle grounding.
    var point: Vector2 = Vector2(world.x + 2.0, world.z) # Place a controlled original source near the actual spawned player.
    var source: Villager = Villager.new() # Compose a real persistent NPC with imported native art and ordinary behavior.
    source.name = "Saved Bounty Issuer" # Give the player a readable original return identity.
    var route: Array[Vector2] = [point, point + Vector2(0.75, 0.0)] # Retain an ordinary local original-source route.
    source.configure(terrain, {"model": 0, "role": "bounty_fixture_issuer", "seed": 940021, "route": route, "start": 0}) # Use a distinct deterministic source record without touching generated population identities.
    source.world_position = Vector3(point.x, ground.ground_height(point) + 0.04, point.y) # Start the source on actual generated terrain.
    game.get_node("DynamicEntities").add_child(source) # Initialize actual health, inventory, model and dialogue eligibility.
    source.set_physics_process(false) # Keep source coordinates stable during exact save assertions.
    var inventory: PlayerInventory = player.get_node("PlayerInventory") as PlayerInventory # Resolve authoritative physical reward receipt.
    assert(not director.prepare(source).is_empty() and director.accept(source, inventory).success) # Accept a concrete safe local report in the complete game.
    var identity: String = source.get_social_record().npc_id # Retain original issuer identity independently from its streamed body.
    var key: String = BountyJournal.key_for(identity) # Resolve the original individual's saved contract.
    var quote: Dictionary = director.journal.get_record(key) # Retain the exact accepted monster, location and reward terms.
    var save: SaveSystem = game.get_node("SaveSystem") as SaveSystem # Exercise the actual verified file writer and reader.
    assert(save.save_slot("current")) # Persist accepted work through real snapshot, codec and worker validation.
    var written: Dictionary = save.read_slot("current") # Read the actual serialized current save through production semantic validation.
    assert(not written.is_empty() and BountySave.valid_snapshot(written.bounties) and written.bounties[key].state == "active") # Require a usable actual JSON file containing accepted contract ownership.
    game.free() # Dispose every actual original scene body before restoring the saved game.
    game = await spawn() # Restore full production startup from the isolated accepted save.
    director = game.get_node("Bounties") as BountyDirector # Resolve the replacement persistent contract service.
    player = game.get_node("DynamicEntities/Player") as FirstPersonPlayer # Resolve restored actual player resources.
    inventory = player.get_node("PlayerInventory") as PlayerInventory # Resolve restored physical inventory ownership.
    save = game.get_node("SaveSystem") as SaveSystem # Resolve the restored verified file service.
    var restored: Dictionary = director.journal.get_record(key) # Read actual restored accepted progress.
    assert(restored.state == "active" and restored.position.is_equal_approx(quote.position) and restored.reward == quote.reward and director._monsters.is_empty()) # Restore exact terms without replaying an encounter before the player visits its marked site.
    var map: ExplorationTracker = game.get_node("ExplorationMap") as ExplorationTracker # Resolve actual restored independent map knowledge.
    assert(map.record.get_markers().has(key + ":hunt")) # Retain the accepted hunt marker through a complete game reload.
    director.journal.mark_slain(key, true) # Set up earned progress after native target kill attribution is covered by the encounter suite.
    director._sync_markers() # Replace the hunt icon with the exact original-source return hint.
    assert(save.save_slot("current")) # Persist earned but unclaimed reward ownership through the actual file transaction.
    game.free() # Dispose full gameplay before earned-state restoration.
    game = await spawn() # Restore the actual earned reward and original source record.
    director = game.get_node("Bounties") as BountyDirector # Resolve earned contract ownership in the new game.
    player = game.get_node("DynamicEntities/Player") as FirstPersonPlayer # Resolve the actual restored participant.
    inventory = player.get_node("PlayerInventory") as PlayerInventory # Resolve actual saved currency stock.
    save = game.get_node("SaveSystem") as SaveSystem # Resolve the replacement file transaction owner.
    assert(director.journal.get_record(key).state == "slain" and director._monsters.is_empty()) # Preserve earned progress without resurrecting the defeated monster.
    director._process(0.6) # Reconcile an unloaded original exterior source near its actual saved return point.
    var recovered: Villager = director._givers.get(key) as Villager # Resolve original-source recovery through the real loaded terrain and saved actor registry.
    assert(recovered != null and recovered.get_social_record().npc_id == identity) # Recover the same original source identity after full game reload.
    var before: int = count(inventory, &"coins") # Retain authoritative restored player currency before reward receipt.
    assert(director.accept(recovered, inventory).success) # Collect the earned reward through the original source's actual contract action.
    assert(count(inventory, &"coins") == before + int(quote.reward)) # Deliver exactly the advertised persistent reward amount.
    assert(save.save_slot("current")) # Persist consumed reward ownership and new physical player currency together.
    game.free() # Dispose the paid scene before checking repeat-payment protection.
    game = await spawn() # Restore the actual paid state from the verified current file.
    director = game.get_node("Bounties") as BountyDirector # Resolve settled source ownership in the restored game.
    inventory = game.get_node("DynamicEntities/Player/PlayerInventory") as PlayerInventory # Resolve actual restored reward stock.
    save = game.get_node("SaveSystem") as SaveSystem # Resolve actual saved-state validation.
    assert(director.journal.get_record(key).state == "claimed" and count(inventory, &"coins") == before + int(quote.reward)) # Preserve consumed reward ownership and exactly one physical payout across reloads.
    assert(not director.journal.claim(identity, inventory).success) # Reject any repeated claim after the original source's saved settlement.
    var legacy: Dictionary = save.snapshot().duplicate(true) # Exercise optional quest compatibility through the same game snapshot.
    legacy.erase("bounties") # Simulate a valid older save created before bounty contracts existed.
    assert(SaveFileJob.valid_state(legacy)) # Accept legacy save files without inventing active quest progress.
    game.free() # Retire complete native gameplay and isolated fixture ownership.
    print("PASS full-game bounty save files: accepted terms/marker without premature spawn, earned return without resurrection, original issuer recovery, one paid reward across reloads and legacy compatibility") # Report complete production file and reload coverage.
    quit() # Finish the actual game persistence regression.

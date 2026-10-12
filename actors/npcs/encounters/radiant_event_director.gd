extends Node3D # Own one bounded spontaneous encounter independently of ordinary population streamers.
class_name RadiantEventDirector # Schedule offscreen challengers and coordinate approach, consent and retirement.

enum State { IDLE, APPROACHING, TALKING, FIGHTING, LEAVING } # Keep the event lifecycle explicit.
const UPDATE_INTERVAL: float = 0.25 # Bound scheduling and approach steering outside actor physics updates.
const APPROACH_TIMEOUT: float = 60.0 # Abort a pursuit that cannot reach a moving or obstructed player.
const FIFTH_APPROACH_SEQUENCE: int = 5 # Reserve the fifth successful radiant approach for the authored sunset encounter.
const FIFTH_APPROACH_START_HOUR: float = 17.0 # Begin the fifth approach close enough to nightfall for the player to watch sunset with the NPC.
const FIFTH_APPROACH_END_HOUR: float = 17.5 # Leave enough natural daylight for the offscreen actor to reach the player before the transformation.
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player" # Resolve the participant through ordinary game composition.
@onready var _terrain: InfiniteTerrain = $"../World/Terrain" # Resolve the authoritative overworld terrain.
@onready var _cycle: DayNightCycle = $"../World" as DayNightCycle # Reuse the authoritative world clock for the fifth approach window.
@onready var _dialogue: DialogueInteraction = $"../Dialogue Interaction" # Reuse the conversation controller's ownership and consent handling.
var _sampler: RadiantSpawnSampler # Validate rare spawn attempts independently of scheduling.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new() # Vary encounter timing and human or orc appearance.
var _kind: String = "" # Retain the selected event type for this actor's full lifetime.
var _last_kind: String = "" # Avoid repeating the same invitation across encounter bag boundaries.
var _event_bag: Array[String] = [] # Cycle a shuffled finite variety pool without per-frame content work.
var _actor: Villager # Retain only the current radiant actor.
var _state: State = State.IDLE # Track whether this director is free to start another event.
var _elapsed: float = 0.0 # Accumulate bounded director update time.
var _remaining: float = 0.0 # Retain the next eligible spawn deadline.
var _age: float = 0.0 # Bound unsuccessful approach lifetime.
var _attempts: int = 0 # Bound placement retries without scanning a large region.
var _sequence: int = 0 # Keep event actor identities distinct within a game session.
var _session_seed: int = 0 # Separate new radiant actors from saved ordinary populations.
var _record_id: String = "" # Track the session-local social record for bounded retirement cleanup.
var _departure: Vector2 # Remember the original safe ground position for peaceful retreat.

func _ready() -> void: # Connect event completion and prepare session-local scheduling.
    _rng.randomize() # Vary encounters between play sessions.
    _session_seed = _rng.randi() # Keep event loot identities distinct from older sessions.
    _sampler = RadiantSpawnSampler.new(_terrain) # Prepare reusable spawn validation resources.
    _dialogue.encounter_resolved.connect(_resolved) # Apply consent outcomes after the conversation releases player input.
    _discard_retired_records.call_deferred() # Remove expired radiant records after the parent loads saved world state.
    _remaining = _rng.randf_range(60.0, 120.0) # Give fresh gameplay time before its first unsolicited encounter.

func _process(delta: float) -> void: # Update event state at a bounded cadence.
    _elapsed += delta # Retain elapsed scheduling time between updates.
    if _elapsed < UPDATE_INTERVAL: # Avoid per-frame geography and proximity work.
        return # Keep ordinary actor physics responsible for movement.
    var elapsed: float = _elapsed # Preserve the actual time consumed by this director update.
    _elapsed = 0.0 # Restart the bounded scheduling interval.
    if _state == State.IDLE: # Schedule only when no encounter actor is retained.
        if not _available(): # Wait during menus, loading, interiors and unavailable gameplay.
            return # Preserve the encounter cooldown until gameplay resumes.
        _remaining = maxf(0.0, _remaining - elapsed) # Advance the cooldown only during eligible outdoor gameplay.
        if _remaining <= 0.0: # Attempt one rare rear placement when the deadline arrives.
            _try_spawn() # Keep candidate validation bounded to one proposal per deadline.
        return # Avoid active actor work during idle scheduling.
    if not is_instance_valid(_actor): # Handle external actor removal or scene teardown safely.
        _reset() # Release the event slot and schedule a later event.
        return # Avoid accessing a previously freed actor.
    _age += elapsed # Track approach and retirement lifetime without affecting the NPC's combat clock.
    var world: Vector3 = _terrain.local_to_world_position(_player.global_position) # Resolve the current participant position after any origin shift.
    var destination: Vector2 = Vector2(world.x, world.z) # Keep pursuit steering in absolute coordinates.
    var distance: float = _player.global_position.distance_to(_actor.global_position) # Resolve current interaction and retirement reach.
    if _actor.health.is_dead() or _state == State.FIGHTING or _actor.is_in_combat(): # Leave battle motion and corpse interactions to ordinary actor systems.
        if distance > 80.0 and _offscreen(): # Retain nearby corpses for loot and avoid visible actor removal.
            _retire() # Release a departed event only after it is safely behind the camera.
        return # Do not overwrite combat targets or revive dead actors.
    if _state == State.TALKING: # Let the conversation controller own the speaker until a decision or cancellation.
        return # Avoid route changes while the event menu is active.
    if _state == State.APPROACHING: # Follow the player using ordinary NPC running and collision.
        if _age > APPROACH_TIMEOUT or distance > 120.0 or _actor.is_in_combat(): # Stop unsuccessful pursuits and interrupted invitations.
            _state = State.LEAVING # Convert the encounter into a peaceful departure unless ordinary combat has started.
        elif not _available(): # Wait rather than interrupt another menu or follow the player into an interior.
            _actor.set_encounter_destination(Vector2(_actor.world_position.x, _actor.world_position.z)) # Hold the actor at its current grounded position.
            return # Resume approaching when outdoor gameplay becomes available.
        elif distance <= 2.8 and _actor.combat.line_of_sight_to(_player): # Require actual arrival and an unobstructed participant before speaking.
            if _dialogue.open_encounter(_actor, _kind): # Reuse ordinary input, range and actor eligibility checks.
                _state = State.TALKING # Wait for explicit player acceptance or refusal.
            return # Keep a rejected opening from immediately mutating NPC hostility.
        else: # Continue chasing the participant's latest ground position.
            _actor.set_encounter_destination(destination) # Update the actor's run destination without teleporting it.
            return # Leave collision-backed movement to Villager physics.
    if _state == State.LEAVING: # Retreat after refusal, cancellation or an unsuccessful approach.
        _actor.set_encounter_destination(_departure) # Run back toward the originally validated spawn ground.
        if (distance > 24.0 or (_age > 120.0 and distance > 12.0)) and _offscreen(): # Let actors retire at their original rear spawn or after a distant blocked retreat.
            _retire() # Release the actor without popping it out of view.

func _available() -> bool: # Centralize outdoor encounter readiness through public gameplay capabilities.
    return _terrain.get_loaded_chunk_count() > 0 and _player.can_receive_radiant_encounter(_terrain) and _dialogue.can_start_encounter() # Respect terrain startup and all existing input owners.

func _try_spawn() -> bool: # Attempt exactly one candidate before allocating or loading an NPC.
    if _state != State.IDLE or not _available(): # Revalidate the event slot and gameplay state at the spawn deadline.
        return false # Avoid duplicate or unavailable encounters.
    var sunset_wait: bool = _next_is_sunset_wait() # Resolve special sequencing before any geography work.
    if sunset_wait and not _fifth_approach_window_open(): # Hold the fifth encounter until the authored pre-night period.
        return false # Preserve its position in the sequence without allocating or scanning terrain early.
    var point: Vector2 = _sampler.candidate(_player, _rng) # Propose one location behind the current camera.
    if not _sampler.valid(point, _player): # Reject unsafe or newly visible placement before actor creation.
        _attempts += 1 # Record the bounded failure count.
        _remaining = 30.0 if _attempts >= 6 else 5.0 # Spread retries instead of scanning terrain in one frame.
        if _attempts >= 6: # Finish an unsuccessful placement round.
            _attempts = 0 # Allow later outdoor gameplay to try a new bounded round.
        return false # Skip the event rather than forcing an invalid spawn.
    _kind = RadiantEventPhrases.SUNSET_WAIT if sunset_wait else _choose_kind() # Give only the fifth approach the authored sunset invitation.
    _sequence += 1 # Assign a distinct event identity before configuring the actor.
    var seed_value: int = hash("radiant:%d:%d" % [_session_seed, _sequence]) # Keep loot and relationships stable for this actor's lifetime.
    var model_index: int = _rng.randi_range(0, 1) if sunset_wait else _rng.randi_range(0, 2) # Keep the hidden vampire in an ordinary human day form before sunset.
    var role: String = "traveller" if sunset_wait else "radiant_challenger" # Reuse the existing traveller-only vampire carrier rules for the fifth actor.
    if sunset_wait: # Guarantee the special traveller uses the canonical vampire transformation path.
        seed_value = _guaranteed_vampire_seed(seed_value) # Select the nearest deterministic seed classified as a vampire carrier.
    var route: Array[Vector2] = [point, point + Vector2.RIGHT] # Supply the minimum initial actor route before live steering begins.
    _actor = Villager.new() # Reuse ordinary humanoid models, combat, collisions and loot.
    _actor.name = "Radiant Challenger %d" % _sequence # Identify event actors clearly in the scene tree.
    _actor.configure(_terrain, {"route": route, "seed": seed_value, "model": model_index, "role": role, "start": 0}) # Configure ordinary radiant actors or the guaranteed hidden fifth vampire through existing villager rules.
    _record_id = str(_actor.get_social_record().get("npc_id", "")) # Retain only this active transient actor record.
    _actor.set_affection(AffectionState.NEUTRAL) # Keep every invitation peaceful until the player explicitly accepts or night reveals the vampire.
    RadiantOfferService.prepare(_actor, _kind) # Stock real offered goods before the model and equipment enter the tree.
    add_child(_actor) # Register the actor only after placement has passed all checks.
    _departure = point # Retain a checked retreat destination.
    _state = State.APPROACHING # Begin the event's visible running approach.
    _age = 0.0 # Start the bounded pursuit timer.
    _attempts = 0 # Clear successful placement retry bookkeeping.
    var world: Vector3 = _terrain.local_to_world_position(_player.global_position) # Resolve the first live pursuit destination.
    _actor.set_encounter_destination(Vector2(world.x, world.z)) # Start running immediately instead of waiting on a patrol waypoint.
    return true # Confirm that one safely hidden encounter actor was created.

func _next_is_sunset_wait() -> bool: # Identify the one fixed sequence slot without consuming an encounter kind.
    return _sequence + 1 == FIFTH_APPROACH_SEQUENCE # Count only successfully spawned approaches toward the fifth encounter.

func _fifth_approach_window_open() -> bool: # Restrict the special approach to daylight immediately before sunset.
    if not is_instance_valid(_cycle): # Require the authoritative cycle so the event cannot mistime nightfall.
        return false # Defer the fifth approach until world time is available.
    var hour: float = _cycle.get_time_of_day_hours() # Read the normalized clock once per attempted fifth spawn.
    return hour >= FIFTH_APPROACH_START_HOUR and hour < FIFTH_APPROACH_END_HOUR # Leave a natural approach-and-conversation margin before the 18:00 transformation.

func _guaranteed_vampire_seed(seed_value: int) -> int: # Resolve a deterministic carrier while preserving the existing vampire lottery implementation.
    var candidate: int = seed_value # Begin from the event's ordinary stable identity seed.
    while not Villager.vampire_seed(candidate): # Advance only until the canonical traveller rule classifies the seed as a vampire.
        candidate += 1 # Keep the search allocation-free outside the existing one-off seed classifier.
    return candidate # Guarantee the fifth human traveller will transform through Villager's normal night logic.

func _resolved(npc: Villager, accepted: bool) -> void: # Transition only the actor currently owned by this director.
    if not is_instance_valid(_actor) or npc != _actor: # Ignore unrelated conversations and invalid actor callbacks.
        return # Preserve the current event state.
    _state = State.FIGHTING if accepted and _actor.get_affection() <= NpcCombat.HOSTILE_THRESHOLD else State.LEAVING # Retreat peacefully after gifts and trades while accepted battles or the revealed vampire enter combat.
    _age = 0.0 # Start the post-conversation lifetime after input has been released.

func _offscreen() -> bool: # Recheck current visibility before actor retirement.
    return RadiantSpawnSampler.is_offscreen(_player.get_view_camera(), _actor.global_position) # Never remove the actor while its bounds face the camera.

func _retire() -> void: # Release a safely departed radiant actor and restart the cooldown.
    _actor.queue_free() # Free the event subtree and its normal actor resources.
    _reset() # Release ownership before scheduling a later event.

func _reset() -> void: # Restore the single-event scheduler after completion or external actor removal.
    if not _record_id.is_empty(): # Remove social state only after this unique event actor has departed.
        if not LootSession.records.get(_record_id, {}).get("bounty_pending", false): LootSession.records.erase(_record_id) # Preserve an accepted bounty issuer until the player returns for its promised reward.
    _record_id = "" # Release the retired transient identity.
    _kind = "" # Release the completed event type while retaining the no-repeat history.
    _actor = null # Drop the prior event actor reference.
    _state = State.IDLE # Reopen the event slot after its cooldown.
    _age = 0.0 # Clear the completed event lifetime.
    _remaining = _rng.randf_range(180.0, 300.0) # Space repeated unsolicited encounters during eligible gameplay.

func _discard_retired_records() -> void: # Clear saved transient identities that are not reconstructed as active events.
    for key: String in LootSession.records.keys(): # Inspect loaded social records once after scene initialization.
        var record: Dictionary = LootSession.records[key] # Resolve the stored actor data without creating new social state.
        var offer: Dictionary = record.get("radiant_offer", {}) # Detect the fifth traveller even though it uses the canonical traveller role for transformation.
        var retired_radiant: bool = key.begins_with("npc:radiant_challenger:") or str(offer.get("kind", "")) == RadiantEventPhrases.SUNSET_WAIT # Include ordinary transient challengers and the special hidden vampire.
        if retired_radiant and key != _record_id and not record.get("bounty_pending", false): # Preserve active events and original unpaid bounty issuers across loading.
            LootSession.records.erase(key) # Keep repeated play and save loads from retaining unreachable event records.

func _choose_kind() -> String: # Cycle every authored encounter before reshuffling to keep spontaneous conversations varied.
    if _event_bag.is_empty(): # Refill only when the prior content round has been exhausted.
        _event_bag.assign(RadiantEventPhrases.kinds()) # Copy all supported ordinary encounter kinds into a bounded selection bag.
        for index: int in range(_event_bag.size() - 1, 0, -1): # Shuffle using this director's own reproducible random source.
            var swap_index: int = _rng.randi_range(0, index) # Select an earlier slot for the current bag element.
            var kind: String = _event_bag[index] # Preserve the displaced event identifier.
            _event_bag[index] = _event_bag[swap_index] # Move the selected earlier event into this position.
            _event_bag[swap_index] = kind # Complete the in-place swap without extra catalogue allocation.
        if _event_bag.size() > 1 and _event_bag.back() == _last_kind: # Avoid a repeated event at the boundary between shuffled rounds.
            var kind: String = _event_bag[0] # Preserve a different first candidate.
            _event_bag[0] = _event_bag.back() # Move the preceding event away from the next selection.
            _event_bag[_event_bag.size() - 1] = kind # Ensure the next selected encounter differs from the preceding one.
    _last_kind = _event_bag.pop_back() # Consume exactly one event from the varied bounded pool.
    return _last_kind # Keep this actor's invitation fixed throughout its approach.

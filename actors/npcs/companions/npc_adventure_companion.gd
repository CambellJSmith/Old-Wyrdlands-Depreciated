extends Node # Own player-party behaviour without expanding the villager controller.
class_name NpcAdventureCompanion # Expose reusable adventuring state to dialogue, movement and combat.

const AFFECTION_THRESHOLD: float = 175.0 # Require exceptional player affection before an NPC can join.
const ROYAL_ASSIGNMENT_KEY: String = "royal_shadow_assignment"
const ROYAL_RECRUITMENT_UPDATED: String = "royal_recruitment_updated"
const PARTY_GROUP: StringName = &"player_party" # Mark active allies for shared combat and gameplay queries.
const RECORD_KEY: String = "adventuring_with_player" # Persist party membership inside the NPC's existing save-backed social record.
const LOOT_RADIUS: float = 5.0 # Restrict automatic corpse looting to the companion's immediate surroundings.
const LOOT_SCAN_INTERVAL: float = 0.75 # Bound corpse searches independently of the physics frame rate.
const REJOIN_DISTANCE: float = 32.0 # Recover followers that become stranded by geometry or world-space transitions.

var _actor: Villager # Retain the composed NPC without introducing a second world actor.
var _record: Dictionary = {} # Reuse the NPC's save-backed loot and relationship record.
var _player: FirstPersonPlayer # Cache the protected party leader while the companion is active.
var _home_parent: WeakRef # Remember the NPC's owning population so ordinary dismissal can return control cleanly.
var _room_space: NpcAdventureSpace # Reuse one simple local frame for building interiors that expose collision but no walkability API.
var _watched_transition_id: int = 0 # Avoid reconnecting lifetime guards to the same active city or dungeon every physics frame.
var _loot_elapsed: float = 0.0 # Accumulate time between bounded corpse scans.

func configure(actor: Villager, record: Dictionary) -> void: # Bind this behaviour to one persistent villager record.
    _actor = actor # Retain the actor that owns movement, combat and inventory.
    _record = record # Keep membership in the same record already serialized by SaveSystem.
    update_royal_recruitment(_actor, _record)
    _remember_home_parent() # Capture the population or interior owner before any active companion is reparented.
    if is_active() and _actor.health != null and _actor.health.is_dead(): # Reject stale saved membership for an NPC that is already a corpse on load.
        leave(false) # Clear persistence and protection without relocating an already dead actor.
        return # Never restore a dead actor into the player party.
    if is_active(): # Restore saved membership without reparenting while the actor's ready callback is still running.
        _resolve_player() # Reconnect to the newly instantiated player when available.
        _set_party_membership(true) # Restore runtime discovery immediately; the first physics tick will transfer ownership safely.
        _sync_protection() # Reapply combat protection when the player already exists.

static func update_royal_recruitment(actor: Villager, record: Dictionary) -> void:
    if not bool(record.get(ROYAL_ASSIGNMENT_KEY, false)) or bool(record.get(ROYAL_RECRUITMENT_UPDATED, false)): return
    if actor.model_index != 12 or actor.role not in ["city_shadow", "royal_shadow"] or actor.health == null or actor.health.is_dead(): return
    actor.set_affection(maxf(actor.get_affection(), AFFECTION_THRESHOLD + 1.0))
    record[ROYAL_RECRUITMENT_UPDATED] = true # Correct existing assignments once without undoing later relationship changes.

func can_join(player: FirstPersonPlayer) -> bool: # Report whether this NPC can accept an adventure invitation now.
    if is_active() or not is_instance_valid(_actor) or not is_instance_valid(player): # Reject duplicate or invalid membership requests.
        return false # Preserve current state without side effects.
    if _actor.health == null or _actor.health.is_dead(): # Exclude dead actors from recruitment.
        return false # Keep corpse state independent from party state.
    return _actor.get_affection() > AFFECTION_THRESHOLD # Enforce the strict player-affection requirement requested by design.

func join(player: FirstPersonPlayer) -> bool: # Add an eligible NPC to the player's adventuring party.
    if not can_join(player): # Revalidate eligibility at the exact moment consent is accepted.
        return false # Avoid persisting an invalid membership transition.
    _remember_home_parent() # Preserve the current population owner before changing scene ownership.
    _record[RECORD_KEY] = true # Save the membership through the NPC's existing persistent record.
    _player = player # Cache the current party leader for movement and protection.
    _loot_elapsed = 0.0 # Allow the first nearby corpse check promptly after recruitment.
    _prepare_party_ownership() # Keep the companion outside world subtrees that cities and dungeons intentionally suspend.
    _sync_travel_context() # Align the villager's existing movement helpers with the player's current space.
    _set_party_membership(true) # Make the companion discoverable by party-aware systems.
    _sync_protection() # Tell existing NPC combat to defend the player.
    return true # Confirm that recruitment completed.

func leave(return_to_population: bool = true) -> void: # Remove this NPC from the active player party.
    if not _record.is_empty(): # Preserve safe teardown when the component is being released.
        _record[RECORD_KEY] = false # Persist dismissal so streaming or loading does not rejoin automatically.
    _set_party_membership(false) # Remove runtime party discovery immediately.
    if is_instance_valid(_actor) and _actor.combat != null: # Release only this component's protection contract.
        _actor.combat.clear_protected_actor() # Return combat targeting to ordinary relationship rules.
    if return_to_population and is_instance_valid(_actor): # Restore normal ownership only for a deliberate party exit.
        if _actor.health != null and _actor.health.is_dead(): # Keep a dead companion in the world space where death actually occurred.
            _return_dead_to_current_space() # Let that transition owner clean up its corpse naturally when the space unloads.
        else: # Return a living dismissed or hostile companion to ordinary population ownership.
            _return_to_population() # Reattach to an active home population or release the detached actor for deterministic respawn.
    _player = null # Drop the party leader reference after protection and ownership are settled.
    _loot_elapsed = 0.0 # Reset bounded scanning for any future recruitment.

func is_active() -> bool: # Read persistent membership without duplicating state in the component.
    return bool(_record.get(RECORD_KEY, false)) # Treat absent legacy save data as not recruited.

func get_player() -> FirstPersonPlayer: # Supply the current party leader to villager movement.
    if not is_active(): # Avoid resolving a player for ordinary villagers.
        return null # Keep inactive NPCs independent from player movement.
    _resolve_player() # Recover after scene loading or player replacement.
    return _player # Return the cached valid party leader when available.

func needs_immediate_update() -> bool: # Keep companions responsive even when ordinary distant-NPC cadence would throttle them.
    return is_active() # Active followers must track the player and combat every physics frame.

func is_player_in_overworld() -> bool: # Distinguish terrain travel from city, building and dungeon pocket coordinates.
    return _get_active_transition_space().is_empty() # The absence of a transition owner means normal terrain movement is authoritative.

func tick(delta: float) -> void: # Maintain party ownership, travel context, protection and bounded corpse looting from the owner's physics update.
    if not is_active() or not is_instance_valid(_actor): # Skip all party work for ordinary or released villagers.
        return # Avoid spatial queries for the common inactive case.
    if _actor.health == null or _actor.health.is_dead() or _actor.get_affection() <= NpcCombat.HOSTILE_THRESHOLD: # End membership when the companion dies or becomes genuinely hostile to the player.
        leave(true) # Preserve a corpse in its current space or return a hostile living actor to ordinary ownership.
        return # Stop processing the former companion immediately.
    _resolve_player() # Reconnect to the player after loading or scene replacement.
    if not is_instance_valid(_player): # Preserve saved membership while the player is temporarily unavailable during scene setup.
        return # Retry on a later actor update instead of discarding persisted state.
    _prepare_party_ownership() # Repair dynamic-entity ownership after streaming, restore or transition changes.
    _sync_travel_context() # Give existing villager movement the correct city, room, dungeon or overworld coordinate frame.
    if _actor.global_position.distance_squared_to(_player.global_position) > REJOIN_DISTANCE * REJOIN_DISTANCE: # Detect transitions, teleports or a follower stranded too far behind.
        _rejoin_player() # Recover beside the player instead of simulating kilometres of impossible catch-up.
        NearbyActorIndex.invalidate() # Rebuild local combat and looting buckets after the discontinuous move.
    _set_party_membership(true) # Repair runtime group membership after streaming re-entry.
    _sync_protection() # Keep the player's defence target current without changing ordinary aggression rules.
    if _actor.combat != null and _actor.combat.active: # Prioritize surviving the current fight over collecting items.
        return # Avoid inventory scans while combat owns behaviour.
    _loot_elapsed += delta # Accumulate only peaceful active-companion time.
    if _loot_elapsed < LOOT_SCAN_INTERVAL: # Bound spatial work independently from the companion's forced physics cadence.
        return # Keep following without scanning every frame.
    _loot_elapsed = 0.0 # Restart the bounded corpse-search interval.
    _loot_nearby_corpses() # Transfer available nearby corpse inventory into the companion's own persistent inventory.

func _remember_home_parent() -> void: # Capture the NPC's normal scene owner exactly once per instantiated actor.
    if _home_parent != null or not is_instance_valid(_actor) or _actor.get_parent() == null: # Preserve the original owner after reparenting begins.
        return # Avoid replacing it with DynamicEntities.
    _home_parent = weakref(_actor.get_parent()) # Retain population ownership without preventing that streamed owner from being freed.

func _resolve_player() -> void: # Recover the party leader without repeated tree searches while the cache is valid.
    if is_instance_valid(_player) and _player.is_inside_tree(): # Reuse the current player whenever possible.
        return # Avoid a scene-tree lookup on ordinary companion updates.
    if not is_instance_valid(_actor) or not _actor.is_inside_tree(): # Require an owning scene before searching groups.
        _player = null # Clear stale references during teardown.
        return # Defer resolution until the actor is inside the tree again.
    _player = _actor.get_tree().get_first_node_in_group("player") as FirstPersonPlayer # Resolve the canonical player group once after invalidation.

func _game_root() -> Node: # Resolve the game composition root from the canonical player hierarchy.
    if not is_instance_valid(_player) or _player.get_parent() == null: # Require the live DynamicEntities owner.
        return null # Support focused tests and setup phases without a full game scene.
    return _player.get_parent().get_parent() # DynamicEntities is a direct child of the game root in production.

func _prepare_party_ownership() -> void: # Keep active companions alive across world subtrees that transitions suspend or destroy.
    if not is_instance_valid(_actor) or not is_instance_valid(_player): # Require both live party members before scene ownership changes.
        return # Retry once scene setup resolves both actors.
    var game: Node = _game_root() # Resolve the current game composition root.
    if game != null: # Supply an overworld fallback even for companions originally recruited inside cities or dungeons.
        var terrain: InfiniteTerrain = game.get_node_or_null("World/Terrain") as InfiniteTerrain # Resolve the canonical terrain service without storing another global singleton.
        if terrain != null: # Require a valid overworld before installing fallback conversion and path services.
            _actor._terrain = terrain # Give city- or cave-origin followers the same absolute/local terrain conversion used by overworld villagers.
            if _actor._sampler == null: # Avoid rebuilding the settlement service for normal overworld villagers.
                _actor._sampler = SettlementSampler.for_terrain(terrain) # Supply terrain-aware geography for later overworld behaviour.
            if _actor._route_sampler == null: # Avoid duplicating path sampling services already owned by overworld villagers.
                _actor._route_sampler = VillagerPopulationSampler.new(terrain) # Supply bridge, obstruction and path-height queries after leaving an interior.
            if not terrain.origin_shifted.is_connected(_actor._synchronize_world_position): # Rebase a follower recruited inside a city or dungeon once it travels outside.
                terrain.origin_shifted.connect(_actor._synchronize_world_position) # Keep the detached active actor aligned with floating-origin shifts.
    var party_parent: Node = _player.get_parent() # Use DynamicEntities so dungeon and city world suspension does not stop the companion.
    if party_parent != null and _actor.get_parent() != party_parent: # Reparent only when the NPC is still owned by an ordinary population or interior.
        _actor.reparent(party_parent, true) # Preserve the current scene transform while transferring lifecycle ownership.
        NearbyActorIndex.invalidate() # Release any spatial snapshot captured before scene ownership changed.

func _get_active_transition_space() -> Dictionary: # Resolve the single world-space owner currently containing the player.
    var game: Node = _game_root() # Read transition systems only from the live game composition.
    if game == null: # Focused tests and alternate scenes default to ordinary terrain space.
        return {} # Avoid inventing transition ownership outside production composition.
    var interiors: Node = game.get_node_or_null("BuildingInteriors") # Building rooms take precedence because they can exist while a generated city remains active.
    if interiors != null: # Inspect the optional room owner without requiring a specific scene subclass.
        var room: Node3D = interiors.get("_active_room") as Node3D # Read the currently generated room through its existing runtime state.
        if is_instance_valid(room): # Detect the isolated building pocket around the fixed interior origin.
            return {"kind":"room", "owner":room} # Preserve the live room so a companion corpse can be cleaned up with it.
    var dungeon_system: Node = game.get_node_or_null("DungeonSystem") # Resolve the optional procedural dungeon transition owner.
    if dungeon_system != null: # Inspect its active generated world only when the system exists.
        var dungeon: ProceduralDungeonWorld = dungeon_system.get("_active_dungeon") as ProceduralDungeonWorld # Reuse the exact generated dungeon already owning player collision.
        if is_instance_valid(dungeon): # Detect the isolated dungeon pocket.
            return {"kind":"dungeon", "owner":dungeon} # Let existing villager cave movement reuse dungeon walkability and height data.
    var city_travel: Node = game.get_node_or_null("CityTravel") # Resolve the optional generated-city transition owner.
    if city_travel != null: # Inspect its active generated city only when the system exists.
        var city: Node3D = city_travel.get("active") as Node3D # Reuse the actual city space and its walkability contract.
        if is_instance_valid(city): # Detect the isolated city pocket.
            return {"kind":"city", "owner":city} # Let existing city-villager movement helpers operate unchanged.
    return {} # No active transition means the player is on ordinary infinite terrain.

func _sync_travel_context() -> void: # Point the villager's existing movement helpers at the player's current world-space contract.
    if not is_instance_valid(_actor) or not is_instance_valid(_player): # Require both party actors before changing movement context.
        return # Retry after scene initialization completes.
    var transition: Dictionary = _get_active_transition_space() # Resolve at most one authoritative isolated space.
    var kind: String = str(transition.get("kind", "")) # Keep the branch compact and explicit.
    var owner: Node3D = transition.get("owner") as Node3D # Read the live transition owner when one exists.
    if kind == "city" or kind == "dungeon": # These contexts are stored directly on Villager and must be cleared before their owner is freed.
        _watch_transition_owner(owner, kind) # Protect the next physics update from touching a previously freed space reference.
    match kind: # Reuse the villager's existing city, cave and terrain movement contracts instead of adding another navigation system.
        "room": # Building interiors expose collision but not the city-style walkability API.
            _ensure_room_space() # Create one simple local frame centred on the fixed room origin.
            _actor._space = _room_space # Let ordinary villager transforms and grounding work in room-local coordinates.
            _actor._dungeon = null # Remove stale dungeon ownership before following inside a building.
        "dungeon": # Procedural dungeon worlds already expose the layout used by cave NPC movement.
            _actor._space = null # Remove stale city or room ownership.
            _actor._dungeon = owner as ProceduralDungeonWorld # Reuse existing dungeon path and height handling.
        "city": # Generated CitySpace already exposes `is_walkable` and local transforms.
            _actor._space = owner # Reuse the exact city navigation frame.
            _actor._dungeon = null # Remove stale dungeon ownership before city movement.
        _: # Ordinary terrain travel needs neither interior context reference.
            _actor._space = null # Release destroyed or stale city and room owners before their queued free completes.
            _actor._dungeon = null # Release destroyed or stale dungeon owners before returning to terrain conversion.

func _watch_transition_owner(owner: Node3D, kind: String) -> void: # Clear direct Villager context references before a generated transition space is destroyed.
    if not is_instance_valid(owner): # Ignore a transition that disappeared between lookup and synchronization.
        return # Let the ordinary-context branch clear stale actor references.
    var owner_id: int = owner.get_instance_id() # Use stable object identity without retaining another strong owner reference.
    if owner_id == _watched_transition_id: # Avoid reconnecting the same lifetime callback every physics frame.
        return # Keep one one-shot listener per generated city or dungeon.
    _watched_transition_id = owner_id # Remember the currently guarded direct context.
    owner.tree_exiting.connect(_on_transition_space_exiting.bind(owner, kind), CONNECT_ONE_SHOT) # Clear actor references synchronously before Godot invalidates the context object.

func _on_transition_space_exiting(owner: Node3D, kind: String) -> void: # Release context references at the transition owner's final safe lifecycle point.
    if is_instance_valid(owner) and owner.get_instance_id() == _watched_transition_id: # Reset duplicate-connection tracking for the space that is leaving.
        _watched_transition_id = 0 # Allow the next generated transition owner to register its own lifetime guard.
    if not is_instance_valid(_actor): # Stop if the party actor has already been released.
        return # Avoid touching composition during teardown.
    if kind == "city" and _actor._space == owner: # Release the direct CitySpace reference before it becomes invalid.
        _actor._space = null # Fall back to terrain conversion until the next player-space synchronization.
    elif kind == "dungeon" and _actor._dungeon == owner: # Release the direct procedural dungeon reference before it becomes invalid.
        _actor._dungeon = null # Fall back to terrain conversion until the next player-space synchronization.

func _ensure_room_space() -> void: # Build one collision-only room frame without runtime navigation geometry.
    if is_instance_valid(_room_space): # Reuse the adapter across repeated building transitions.
        return # Avoid per-entry allocation.
    var game: Node = _game_root() # Keep the adapter independent from the room node that is destroyed on exit.
    if game == null: # Require a stable owner before creating the helper.
        return # Defer until production composition is available.
    _room_space = NpcAdventureSpace.new() # Supply only the method contract ordinary city-villager movement expects.
    _room_space.name = "NpcAdventureSpace" # Keep the runtime helper identifiable in the remote scene tree.
    game.add_child(_room_space) # Give the adapter stable lifetime across individual room rebuilds.
    _room_space.global_position = BuildingInteriors.INTERIOR_ORIGIN # Make local floor height align with the fixed room pocket used by the player.

func _rejoin_player() -> void: # Recover a companion beside the player after teleports or impossible separation.
    if not is_instance_valid(_actor) or not is_instance_valid(_player): # Require both live party actors.
        return # Leave current movement state untouched during teardown.
    var behind: Vector3 = _player.global_basis.z # Use the player's backward direction so recovery does not appear directly in front of the camera.
    behind.y = 0.0 # Keep recovery on the horizontal plane.
    if behind.length_squared() <= 0.0001: # Handle a degenerate basis defensively.
        behind = Vector3.BACK # Fall back to a stable horizontal offset.
    else: # Normalize a valid player-relative direction.
        behind = behind.normalized() # Keep the recovery gap independent from basis scale.
    _actor.global_position = _player.global_position + behind * 2.5 + Vector3.UP * 0.04 # Place the follower within its ordinary stopping distance and just above floor contact.
    _actor.velocity = Vector3.ZERO # Remove stale momentum from the previous world space.
    _actor.world_position = _actor._to_world(_actor.global_position) # Align the villager's authoritative movement coordinate with its new context.
    _actor._blocked = 0.0 # Clear obstruction history inherited from the previous location.
    _actor._combat_path.clear() # Discard cave chase waypoints expressed in the preceding space.

func _return_to_population() -> void: # Hand a dismissed NPC back to its original live owner when that world space still exists.
    if _home_parent == null: # Handle actors created without a normal population owner.
        _actor.queue_free() # Release the detached actor and let deterministic world systems recreate it later when applicable.
        return # Avoid leaving an unmanaged ordinary NPC under DynamicEntities.
    var home: Node = _home_parent.get_ref() # Resolve the weak population owner without extending its streamed lifetime.
    if not is_instance_valid(home) or not home.is_inside_tree() or not home.can_process(): # Detect a city, dungeon or overworld owner that was destroyed or deliberately suspended by transition state.
        _actor.queue_free() # Remove the detached instance; its persistent record remains available to its normal generator on revisit.
        return # Never attach ordinary AI beneath an inactive world subtree.
    if _actor.get_parent() != home: # Return to normal ownership only when currently detached for party travel.
        _actor.reparent(home, true) # Preserve the current location so a dismissed NPC can naturally resume its retained route.
        NearbyActorIndex.invalidate() # Refresh nearby actor ownership after the reparent.

func _return_dead_to_current_space() -> void: # Keep a companion corpse owned by the space where the fatal hit occurred.
    var transition: Dictionary = _get_active_transition_space() # Prefer the currently active city, room or dungeon over the NPC's original spawning population.
    var owner: Node = transition.get("owner") as Node # Resolve the transition owner without extending its lifetime.
    if not is_instance_valid(owner) and _home_parent != null: # Fall back to the original population for an overworld death.
        owner = _home_parent.get_ref() # Reuse the normal streaming owner when it still exists.
    if is_instance_valid(owner) and owner.is_inside_tree() and _actor.get_parent() != owner: # Reparent before Villager creates its sibling ragdoll corpse.
        _actor.reparent(owner, true) # Preserve the exact fatal scene transform while transferring cleanup ownership.
        NearbyActorIndex.invalidate() # Drop spatial buckets expressed through the old scene owner.

func _sync_protection() -> void: # Connect active party membership to the existing NPC combat component.
    if is_instance_valid(_actor) and _actor.combat != null and is_instance_valid(_player): # Require both composed combat and a live leader.
        _actor.combat.set_protected_actor(_player) # Prefer enemies that are threatening the player while preserving normal hostile targets.

func _set_party_membership(enabled: bool) -> void: # Keep runtime group membership aligned with persistent state.
    if not is_instance_valid(_actor) or not _actor.is_inside_tree(): # Defer group changes until the actor belongs to a scene tree.
        return # Avoid invalid group operations during construction or teardown.
    if enabled: # Add active adventurers to the shared party group.
        if not _actor.is_in_group(PARTY_GROUP): # Avoid duplicate group operations on every tick.
            _actor.add_to_group(PARTY_GROUP) # Expose the active companion to party-aware systems.
    elif _actor.is_in_group(PARTY_GROUP): # Remove only actors currently registered as companions.
        _actor.remove_from_group(PARTY_GROUP) # Return the villager to ordinary NPC membership.

func _loot_nearby_corpses() -> void: # Collect all transferable stacks from nearby dead NPC inventories.
    if not is_instance_valid(_actor) or _actor.health == null or _actor.health.is_dead(): # Require a living inventory owner.
        return # Avoid item mutation after death.
    var destination: LootStorage = _actor.get_inventory() # Reuse the NPC's persistent inventory so looted equipment can be equipped normally.
    if destination == null: # Guard malformed or partially constructed actors.
        return # Leave source inventories unchanged when no destination exists.
    var candidates: Array[Node3D] = NearbyActorIndex.nearby(_actor.get_tree(), _actor.global_position, LOOT_RADIUS) # Reuse the shared spatial index instead of scanning all NPCs.
    for candidate: Node3D in candidates: # Inspect only nearby actors from the bounded spatial result.
        if candidate == _actor or not candidate.has_method("get_loot_inventory"): # Ignore self, player and living-only actors without corpse inventory access.
            continue # Preserve non-corpse gameplay state.
        if candidate.has_method("get_social_space") and _actor.get_social_space() != candidate.get_social_space() and not _actor.is_in_group(PARTY_GROUP): # Keep ordinary NPCs space-isolated while active companions rely on actual spatial proximity across transition pockets.
            continue # Prevent unrelated cross-space inventory transfer.
        var source: LootStorage = candidate.get_loot_inventory() as LootStorage # Resolve only inventories exposed by actual dead actors.
        if source == null or source == destination: # Ignore living actors, empty ownership contracts and self-aliases.
            continue # Leave invalid transfer pairs untouched.
        _transfer_all(source, destination) # Move each available corpse stack into the companion's persistent inventory.

func _transfer_all(source: LootStorage, destination: LootStorage) -> void: # Move complete stacks while safely handling source-array mutation.
    var index: int = 0 # Track the current source stack as successful transfers remove entries.
    while index < source.get_stack_count(): # Continue until every remaining stack has been considered.
        var stack: InventoryStack = source.get_stack_at(index) # Read the current stable stack before attempting transfer.
        if stack == null: # Recover safely from an unexpected sparse storage implementation.
            index += 1 # Advance past the invalid slot.
            continue # Keep other corpse items eligible.
        var quantity: int = stack.get_quantity() # Capture the whole current stack for one atomic transfer.
        if quantity > 0 and LootStorage.transfer(source, destination, stack.get_item_id(), quantity): # Reuse the canonical transfer contract so metadata remains consistent.
            continue # Recheck the same index because removing the stack shifts the next item into it.
        index += 1 # Skip an incompatible stack without blocking later corpse items.

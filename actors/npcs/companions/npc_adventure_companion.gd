extends Node # Own persistent player-party behaviour without expanding the villager controller.
class_name NpcAdventureCompanion # Expose the reusable adventuring state to dialogue and actor movement.

const AFFECTION_THRESHOLD: float = 175.0 # Require exceptional player affection before an NPC can join.
const PARTY_GROUP: StringName = &"player_party" # Mark active allies for shared combat and gameplay queries.
const RECORD_KEY: String = "adventuring_with_player" # Persist party membership inside the NPC's existing save-backed social record.
const LOOT_RADIUS: float = 5.0 # Restrict automatic corpse looting to the companion's immediate surroundings.
const LOOT_SCAN_INTERVAL: float = 0.75 # Bound corpse searches independently of the physics frame rate.

var _actor: Villager # Retain the composed NPC without introducing a second world actor.
var _record: Dictionary = {} # Reuse the NPC's save-backed loot and relationship record.
var _player: FirstPersonPlayer # Cache the protected party leader while the companion is active.
var _loot_elapsed: float = 0.0 # Accumulate time between bounded corpse scans.

func configure(actor: Villager, record: Dictionary) -> void: # Bind this behaviour to one persistent villager record.
    _actor = actor # Retain the actor that owns movement, combat and inventory.
    _record = record # Keep membership in the same record already serialized by SaveSystem.
    if is_active() and _actor.health != null and _actor.health.is_dead(): # Reject stale saved membership for an NPC that is already a corpse on load.
        leave() # Clear persistence, runtime grouping and protection before ordinary corpse setup continues.
        return # Never restore a dead actor into the player party.
    if is_active(): # Restore a saved living companion without requiring the recruitment dialogue again.
        _resolve_player() # Reconnect to the newly instantiated player when available.
        _set_party_membership(true) # Restore the runtime party group immediately.
        _sync_protection() # Reapply combat protection when the player already exists.

func can_join(player: FirstPersonPlayer) -> bool: # Report whether this NPC can accept an adventure invitation now.
    if is_active() or not is_instance_valid(_actor) or not is_instance_valid(player): # Reject duplicate or invalid membership requests.
        return false # Preserve current state without side effects.
    if _actor.health == null or _actor.health.is_dead(): # Exclude dead actors from recruitment.
        return false # Keep corpse state independent from party state.
    return _actor.get_affection() > AFFECTION_THRESHOLD # Enforce the strict player-affection requirement requested by design.

func join(player: FirstPersonPlayer) -> bool: # Add an eligible NPC to the player's adventuring party.
    if not can_join(player): # Revalidate eligibility at the exact moment consent is accepted.
        return false # Avoid persisting an invalid membership transition.
    _record[RECORD_KEY] = true # Save the membership through the NPC's existing persistent record.
    _player = player # Cache the current party leader for movement and protection.
    _loot_elapsed = 0.0 # Allow the first nearby corpse check promptly after recruitment.
    _set_party_membership(true) # Make the companion discoverable by party-aware systems.
    _sync_protection() # Tell existing NPC combat to defend the player.
    return true # Confirm that recruitment completed.

func leave() -> void: # Remove this NPC from the active player party.
    if not _record.is_empty(): # Preserve safe teardown when the component is being released.
        _record[RECORD_KEY] = false # Persist dismissal so streaming or loading does not rejoin automatically.
    _set_party_membership(false) # Remove runtime party discovery immediately.
    if is_instance_valid(_actor) and _actor.combat != null: # Release only this component's protection contract.
        _actor.combat.clear_protected_actor() # Return combat targeting to ordinary relationship rules.
    _player = null # Drop the party leader reference after protection is cleared.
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

func tick(delta: float) -> void: # Maintain party protection and bounded corpse looting from the owner's physics update.
    if not is_active() or not is_instance_valid(_actor): # Skip all party work for ordinary or released villagers.
        return # Avoid spatial queries for the common inactive case.
    if _actor.health == null or _actor.health.is_dead() or _actor.get_affection() <= NpcCombat.HOSTILE_THRESHOLD: # End membership when the companion dies or becomes genuinely hostile to the player.
        leave() # Persist the safe party exit and release protection.
        return # Stop processing the former companion immediately.
    _resolve_player() # Reconnect to the player after loading or scene replacement.
    if not is_instance_valid(_player): # Preserve saved membership while the player is temporarily unavailable during scene setup.
        return # Retry on a later actor update instead of discarding persisted state.
    _set_party_membership(true) # Repair runtime group membership after streaming re-entry.
    _sync_protection() # Keep the player's defence target current without changing ordinary aggression rules.
    if _actor.combat != null and _actor.combat.active: # Prioritize surviving the current fight over collecting items.
        return # Avoid inventory scans while combat owns behaviour.
    _loot_elapsed += delta # Accumulate only peaceful active-companion time.
    if _loot_elapsed < LOOT_SCAN_INTERVAL: # Bound spatial work independently from the companion's forced physics cadence.
        return # Keep following without scanning every frame.
    _loot_elapsed = 0.0 # Restart the bounded corpse-search interval.
    _loot_nearby_corpses() # Transfer available nearby corpse inventory into the companion's own persistent inventory.

func _resolve_player() -> void: # Recover the party leader without repeated tree searches while the cache is valid.
    if is_instance_valid(_player) and _player.is_inside_tree(): # Reuse the current player whenever possible.
        return # Avoid a scene-tree lookup on ordinary companion updates.
    if not is_instance_valid(_actor) or not _actor.is_inside_tree(): # Require an owning scene before searching groups.
        _player = null # Clear stale references during teardown.
        return # Defer resolution until the actor is inside the tree again.
    _player = _actor.get_tree().get_first_node_in_group("player") as FirstPersonPlayer # Resolve the canonical player group once after invalidation.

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
        if candidate.has_method("get_social_space") and _actor.get_social_space() != candidate.get_social_space(): # Reject actors from another streamed social space.
            continue # Prevent cross-interior or cross-world inventory transfer.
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

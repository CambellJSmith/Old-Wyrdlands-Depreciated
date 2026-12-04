extends Node # Apply lasting spell effects through the same health and movement rules for every actor.
class_name MagicEffects # Compose temporary magic with an actor's authoritative health state.
var _actor: Node3D # Retain the affected scene actor.
var _health: HealthState # Retain the actor's existing health model rather than creating another pool.
var _effects: Dictionary[StringName, ActiveMagicEffect] = {} # Keep one refreshable status per supported kind.
var _revision: int = 0 # Expose status changes to the HUD without rebuilding hidden interfaces.

func configure(actor: Node3D, health: HealthState) -> void: # Bind effects to an already composed actor and health resource.
    _actor = actor # Retain the affected actor for damage attribution.
    _health = health # Share authoritative death and developer protection state.
    _health.set_damage_filter(filter_damage) # Apply wards and resistance to all health damage paths.
    _health.died.connect(clear) # Remove timed effects when their actor dies.

func has_effect(id: StringName) -> bool: # Expose presence checks without sharing mutable status objects.
    return _effects.has(id) # Keep status mutation inside this component.
func is_active() -> bool: # Let the caster disable idle effect work.
    return not _effects.is_empty() # Avoid per-frame ticking without any statuses.
func get_revision() -> int: # Expose cheap HUD change detection.
    return _revision # Preserve internal effect ownership.
func get_remaining(id: StringName) -> float: # Expose expiry state for UI and NPC decisions.
    return _effects[id].remaining if _effects.has(id) else 0.0 # Report absent statuses without allocating a placeholder.
func get_power(id: StringName) -> float: # Expose potency without returning the mutable effect instance.
    return _effects[id].power if _effects.has(id) else 0.0 # Report absent potency safely.

func apply(id: StringName, power: float, duration: float, source: Node3D) -> bool: # Refresh a supported lasting status without multiplying duplicate applications.
    if _health == null or _health.is_dead() or not MagicEffectRules.TITLES.has(id) or not is_finite(power) or not is_finite(duration) or power <= 0.0 or duration <= 0.0: return false # Reject malformed and post-death status application.
    if id in MagicEffectRules.HARMFUL and _health.is_infinite_health_enabled(): return false # Keep developer invulnerability free from hostile status effects.
    if not MagicEffectRules.valid({String(id): [power, minf(duration, 60.0), 1.0, ""]}): return false # Keep runtime effect data compatible with persistence validation.
    if id == &"silence" and get_parent().has_method("cancel_cast"): get_parent().cancel_cast() # Interrupt preparation immediately when silence lands.
    var effect: ActiveMagicEffect = _effects[id] if _effects.has(id) else ActiveMagicEffect.new() # Retain existing tick phase when refreshing a status.
    if power >= effect.power: # Attribute the strongest refreshed application to its actual caster.
        effect.power = power # Refresh or strengthen without additive stacking.
        effect.source = weakref(source) if is_instance_valid(source) else null # Avoid retaining a departed caster.
        effect.source_id = "player" if is_instance_valid(source) and source.is_in_group("player") else str(source.get_social_record().get("npc_id", "")) if is_instance_valid(source) and source.has_method("get_social_record") else "" # Preserve canonical attacker identity for restored damage.
    effect.remaining = maxf(effect.remaining, minf(duration, 60.0)) # Refresh lifetime without shortening a stronger existing status.
    _effects[id] = effect # Store only one active instance of this kind.
    _revision += 1 # Notify status UI and persistence of a changed application.
    if _actor is FirstPersonPlayer and id in MagicEffectRules.HARMFUL: OddityHaptics.pattern([[0.6, 0.2, 0.08], [0.0, 0.0, 0.05], [0.45, 0.15, 0.08], [0.0, 0.0, 0.05], [0.25, 0.1, 0.1]]) # A curse takes hold.
    _wake() # Enable actor-local simulation only while needed.
    return true # Report a valid refreshed or new status.

func cleanse() -> void: # Remove hostile timed effects without disturbing beneficial magic.
    for id: StringName in MagicEffectRules.HARMFUL: _effects.erase(id) # Remove only explicitly classified harmful statuses.
    _revision += 1 # Refresh status presentation after cleansing.

func clear() -> void: # Remove all statuses after death or an explicit reset.
    _effects.clear() # Release weak attribution and temporary modifiers together.
    _revision += 1 # Invalidate status presentation without changing permanent health ranges.

func movement_multiplier() -> float: # Combine movement buffs and slows through one bounded actor rule.
    if has_effect(&"root"): return 0.0 # Stop voluntary movement while retaining gravity, combat and status simulation.
    var value: float = get_power(&"haste") if has_effect(&"haste") else 1.0 # Read a personal movement enhancement when active.
    if has_effect(&"frost"): value *= 1.0 - get_power(&"frost") # Apply hostile slowing independently from haste.
    return clampf(value, 0.25, 2.0) # Keep locomotion finite and bounded under combined effects.

func filter_damage(amount: float) -> float: # Apply resistance and consumable shielding before health is removed.
    var result: float = amount * (1.0 + get_power(&"vulnerability")) * (1.0 - get_power(&"stone_skin")) # Apply timed damage reduction without changing maximum health.
    if has_effect(&"ward"): # Consume a protective barrier only when damage reaches it.
        var ward: ActiveMagicEffect = _effects[&"ward"] # Read the actor-owned remaining absorption pool.
        var absorbed: float = minf(result, ward.power) # Absorb only the damage and protection actually available.
        ward.power -= absorbed # Consume shielding without spending health.
        result -= absorbed # Pass any overflow to the authoritative health model.
        if ward.power <= 0.0: _effects.erase(&"ward") # Remove a broken ward immediately.
        _revision += 1 # Refresh remaining protection in status UI.
    return maxf(result, 0.0) # Prevent protective effects from becoming accidental healing.

func advance(delta: float) -> void: # Tick only active statuses while respecting exact expiry and actor availability.
    if _health == null or _health.is_dead() or delta <= 0.0: return # Never regenerate or damage a dead actor through status ticks.
    for id: StringName in _effects.keys(): # Use stable keys because ticks can remove statuses or kill their actor.
        if not _effects.has(id): continue # Skip statuses removed by an earlier death or cleanse callback.
        var effect: ActiveMagicEffect = _effects[id] # Retain this actor-owned status state.
        var elapsed: float = minf(delta, effect.remaining) # Never tick beyond the actual remaining status duration.
        effect.remaining -= elapsed # Advance effect expiry by simulation time alone.
        if id in [&"burn", &"poison", &"regrowth", &"leech"]: # Tick only periodic health effects.
            effect.next_tick -= elapsed # Preserve fractional timing across frames and saves.
            while effect.next_tick <= 0.000001 and not _health.is_dead(): # Apply every elapsed pulse without restarting tick phase on refresh.
                effect.next_tick += 1.0 # Advance the next periodic pulse.
                if id == &"regrowth": _health.heal(effect.power) # Restore living health through the shared capped pool.
                else: # Route hostile pulses through shared protection and attribution.
                    var source: Node3D = _resolve_source(effect) # Resolve the actual original caster for this pulse.
                    var dealt: float = MagicImpact.damage(_actor, source, effect.power, _actor.global_position) # Measure health actually removed after protection.
                    if id == &"leech": MagicImpact.heal_source(source, dealt * 0.5) # Recover life only from actual periodic health loss.
        if effect.remaining <= 0.0: _effects.erase(id) # Expire modifiers without permanently changing base actor stats.
    _revision += 1 # Refresh status durations only while there are active effects.

func _resolve_source(effect: ActiveMagicEffect) -> Node3D: # Reconnect persisted attacker identity only when a periodic tick needs it.
    var source: Node3D = effect.get_source() # Prefer the original weak scene reference.
    if is_instance_valid(source): return source # Avoid repeated group searches for a live caster.
    if effect.source_id == "player": source = get_tree().get_first_node_in_group("player") as Node3D # Preserve player kill credit after a save restoration.
    elif not effect.source_id.is_empty(): # Resolve an NPC only when its persistent identity is available.
        for candidate: Node in get_tree().get_nodes_in_group("npc"): # Restrict attribution recovery to already streamed actors.
            if candidate.has_method("get_social_record") and candidate.get_social_record().get("npc_id", "") == effect.source_id: # Match actual saved identity rather than species or proximity.
                source = candidate as Node3D # Retain the currently streamed original caster.
                break # Stop after resolving a unique persistent actor.
    if is_instance_valid(source): effect.source = weakref(source) # Cache a restored source weakly for subsequent ticks.
    return source # Allow unattributed damage when the original caster remains absent.

func snapshot() -> Dictionary: # Freeze only supported active statuses for persistence.
    var data: Dictionary = {} # Build a detached primitive status collection.
    for id: StringName in _effects: data[String(id)] = _effects[id].snapshot() # Preserve potency, remaining lifetime, tick phase and attacker identity.
    return data # Keep runtime references out of background saves.

func restore(data: Dictionary) -> void: # Restore already validated effects without reapplying their spell's initial impact.
    clear() # Remove temporary state from the previous session.
    if not MagicEffectRules.valid(data) or _health.is_dead(): return # Reject malformed statuses and avoid restoring buffs on corpses.
    for id: String in data: # Reconstruct only persisted active status kinds.
        var row: Array = data[id] # Read the detached compact effect tuple.
        var effect: ActiveMagicEffect = ActiveMagicEffect.new() # Create actor-owned mutable timing state.
        effect.power = float(row[0]) # Restore remaining absorption or authored potency.
        effect.remaining = float(row[1]) # Restore the exact saved lifetime.
        effect.next_tick = float(row[2]) # Restore the fractional periodic pulse phase.
        effect.source_id = str(row[3]) # Restore attribution without retaining old scene instances.
        _effects[StringName(id)] = effect # Restore one status per supported kind.
    if is_active(): _wake() # Resume only the work required by restored active statuses.

func summary() -> String: # Format a compact current status description for the player's HUD.
    var labels: PackedStringArray = PackedStringArray() # Build readable labels only when the interface refreshes.
    for id: StringName in _effects: labels.append("%s %.0fs" % [MagicEffectRules.TITLES[id], _effects[id].remaining]) # Show active statuses and their actual remaining durations.
    return " · ".join(labels) # Present effects without exposing mutable internals.

func _wake() -> void: # Enable the composed caster's active simulation loop.
    if get_parent() is MagicCaster: (get_parent() as MagicCaster).wake() # Keep idle actor magic components asleep until something changes.

func _exit_tree() -> void: # Release the actor-specific filter before its health resource can be reused by streamed replacements.
    if _health != null: _health.clear_damage_filter(filter_damage) # Avoid retaining departed effect components through persistent health state.

func dispel() -> void: # Remove beneficial magic without accidentally curing hostile curses.
    for id: StringName in _effects.keys(): # Visit only actual actor-local active statuses.
        if id not in MagicEffectRules.HARMFUL: _effects.erase(id) # Strip protection and buffs while retaining hostile effects.
    _revision += 1 # Refresh displayed protection and status ownership.

func outgoing_multiplier() -> float: # Combine offensive enhancements and weakening through a bounded shared rule.
    return (1.0 + get_power(&"empower")) * (1.0 - get_power(&"weakness")) # Apply enhancement and weakening independently without permanent stat mutation.

extends Node # Owns authoritative player health, stamina, mana, and experience values independently from their interface presentation.
class_name PlayerVitals # Makes the player resource model available to HUD, inventory, combat, developer controls, and future gameplay systems.

const MINIMUM_MAXIMUM_VALUE: float = 0.001 # Prevents invalid zero-range resources when a maximum is changed dynamically.
const DEFAULT_MAXIMUM_HEALTH: float = HealthState.DEFAULT_MAXIMUM # Defines the initial maximum health displayed by the existing red status bar.
const DEFAULT_MAXIMUM_STAMINA: float = 100.0 # Defines the initial maximum stamina and therefore the initial inventory weight capacity.
const DEFAULT_MAXIMUM_MANA: float = 100.0 # Defines the initial maximum mana displayed by the existing blue status bar.
const EXPERIENCE_TO_LEVEL: float = 100.0 # Defines the initial XP required before the first level can be spent.

var skill_tree: SkillProgression = SkillProgression.new()
var _base_maximum_health: float = DEFAULT_MAXIMUM_HEALTH # Preserves permanent health growth independently from timed ingredient bonuses.
var _base_maximum_stamina: float = DEFAULT_MAXIMUM_STAMINA # Preserves permanent stamina growth independently from timed ingredient bonuses.
var _base_maximum_mana: float = DEFAULT_MAXIMUM_MANA # Preserves permanent mana growth independently from timed ingredient bonuses.
var _ingredient_effects: Dictionary[StringName, float] = {} # Stores remaining seconds for each distinct active ingredient.
var _stamina: float = DEFAULT_MAXIMUM_STAMINA # Stores the player's current stamina.
var _maximum_stamina: float = DEFAULT_MAXIMUM_STAMINA # Stores the authoritative current maximum stamina copied by inventory capacity.
var _mana: float = DEFAULT_MAXIMUM_MANA # Stores the player's current mana.
var _maximum_mana: float = DEFAULT_MAXIMUM_MANA # Stores the authoritative current maximum mana.
var _infinite_stamina_enabled: bool = false # Tracks whether developer controls currently prevent stamina from being consumed.
var _infinite_mana_enabled: bool = false # Tracks whether developer controls currently prevent mana from dropping below maximum.
var _revision: int = 0 # Increments whenever any displayed resource changes so polling interfaces can refresh without signals.
var _experience: float = 0.0 # Stores all banked XP, including surplus earned after the current level bar is full.
var _experience_to_level: float = EXPERIENCE_TO_LEVEL # Stores the current XP cost required to fill the visible level bar.
var _health_regen_delay: float = 0.0
var _last_health: float = HealthState.DEFAULT_MAXIMUM
const HEALTH_REGEN_DELAY := 3.0
const HEALTH_REGEN_RATE := 2.0

var _health_state: HealthState = HealthState.new()
func _init(): _health_state.changed.connect(func(): _revision += 1)
func _process(delta: float) -> void:
    if not _ingredient_effects.is_empty(): # Advances active ingredient timers during gameplay.
        var expired: Array[StringName] = [] # Defers removals until the timer iteration finishes.
        for item_id: StringName in _ingredient_effects: # Advances every distinct ingredient independently.
            _ingredient_effects[item_id] -= delta # Reduces only this ingredient's remaining duration.
            if _ingredient_effects[item_id] <= 0.0: expired.append(item_id) # Marks elapsed bonuses for removal.
        if not expired.is_empty(): # Recalculates maxima only when an effect actually expires.
            for item_id: StringName in expired: _ingredient_effects.erase(item_id) # Removes each elapsed ingredient.
            _refresh_ingredient_maxima() # Removes expired bonuses and clamps resource pools.
    var current_health := get_health()
    if current_health < _last_health:
        _health_regen_delay = HEALTH_REGEN_DELAY
    _last_health = current_health
    if _health_regen_delay > 0.0:
        _health_regen_delay -= delta
    elif not is_dead() and get_health() < get_maximum_health():
        heal(HEALTH_REGEN_RATE * (1.0 + skill_tree.bonus("health_recovery")) * delta)
func get_health_state() -> HealthState: return _health_state
func heal(amount: float) -> float: return _health_state.heal(amount)
func is_dead() -> bool: return _health_state.is_dead()
func get_health_ratio() -> float: return _health_state.get_health_ratio()
func get_experience() -> float: return _experience # Returns the complete banked XP pool, including hidden rollover above a full bar.
func get_experience_to_level() -> float: return _experience_to_level # Returns the current XP cost required to fill the visible bar.
func get_experience_ratio() -> float: return clampf(_experience / maxf(_experience_to_level, MINIMUM_MAXIMUM_VALUE), 0.0, 1.0) # Keeps the visible XP ring full while surplus XP remains banked in the background.
func set_experience_to_level(value: float) -> void: # Replaces the current XP cost without discarding any already banked rollover XP.
    if not is_finite(value): return # Rejects invalid persisted or gameplay-supplied thresholds.
    var next_value: float = maxf(value, MINIMUM_MAXIMUM_VALUE) # Guarantees a positive XP range for HUD ratio calculations.
    if is_equal_approx(next_value, _experience_to_level): return # Avoids unnecessary revision changes for an unchanged threshold.
    _experience_to_level = next_value # Stores the authoritative current level cost while leaving the banked XP pool untouched.
    _revision += 1 # Refreshes HUD and leveling availability after the threshold changes.
func add_experience(amount: float) -> void: # Adds positive XP to the persistent bank even when the visible bar is already full.
    if not is_finite(amount) or amount <= 0.0: return # Rejects invalid and non-positive awards without mutating progression.
    var next_experience: float = _experience + amount # Preserves every valid award instead of capping at the current level cost.
    if not is_finite(next_experience): return # Rejects overflow rather than corrupting the progression state with infinity.
    _experience = next_experience # Stores the complete accumulated XP pool for later chained level-ups.
    _revision += 1 # Refreshes the XP ring and level-up availability after every accepted award.

func get_base_maximum_health() -> float: return _base_maximum_health # Exposes permanent health growth for leveling and saving.
func get_base_maximum_stamina() -> float: return _base_maximum_stamina # Exposes permanent stamina growth for leveling and saving.
func get_base_maximum_mana() -> float: return _base_maximum_mana # Exposes permanent mana growth for leveling and saving.
func get_ingredient_effects() -> Dictionary: # Exposes JSON-compatible identities and remaining durations for save snapshots.
    var result: Dictionary = {} # Builds a detached primitive mapping.
    for item_id: StringName in _ingredient_effects: result[String(item_id)] = _ingredient_effects[item_id] # Converts stable identities into validated save keys.
    return result # Keeps runtime timer storage private.

func get_ingredient_remaining(item_id: StringName) -> float: # Reads the active duration for inventory status.
    return _ingredient_effects.get(item_id, 0.0) # Reports an inactive ingredient without changing state.

func apply_ingredient(item_id: StringName) -> bool: # Applies a unique effect or refreshes the matching ingredient's timer.
    var effect: Dictionary = IngredientStatBoosts.get_effect(item_id) # Resolves the canonical ingredient definition.
    if effect.is_empty(): return false # Rejects unknown items without creating an effect.
    var was_active: bool = _ingredient_effects.has(item_id) # Distinguishes a refresh from a new stackable ingredient.
    _ingredient_effects[item_id] = float(effect["duration"]) # Restarts the full duration for this identity.
    if not was_active: _refresh_ingredient_maxima() # Adds the bonus once while retaining other active ingredients.
    _revision += 1 # Refreshes inventory status even when maxima remain unchanged.
    return true # Confirms a valid ingredient was activated.

func restore_ingredient_effects(effects: Dictionary) -> void: # Recreates still-active timers after permanent vitals have been restored.
    _ingredient_effects.clear() # Discards effects from any previous state.
    for key: Variant in effects: # Validates each saved identity and remaining duration.
        var item_id: StringName = StringName(str(key)) # Normalizes save keys to stable item identities.
        var duration: float = float(effects[key]) # Reads remaining gameplay seconds.
        if not IngredientStatBoosts.get_effect(item_id).is_empty() and is_finite(duration) and duration > 0.0: # Rejects unknown or elapsed effects.
            _ingredient_effects[item_id] = minf(duration, float(IngredientStatBoosts.get_effect(item_id)["duration"])) # Bounds restored timers by authored duration.
    _refresh_ingredient_maxima() # Restores combined effective maxima without replaying consumption.

func _refresh_ingredient_maxima() -> void: # Computes additive bonuses from distinct active ingredient identities.
    var health_bonus: float = skill_tree.bonus("health") # Accumulates independent health bonuses.
    var stamina_bonus: float = skill_tree.bonus("stamina") # Accumulates independent stamina bonuses.
    var mana_bonus: float = skill_tree.bonus("mana") # Accumulates independent mana bonuses.
    for item_id: StringName in _ingredient_effects: # Visits each distinct active item once.
        var effect: Dictionary = IngredientStatBoosts.get_effect(item_id) # Reads the ingredient's immutable bonuses.
        health_bonus += float(effect["health"]) # Adds its health contribution.
        stamina_bonus += float(effect["stamina"]) # Adds its stamina contribution.
        mana_bonus += float(effect["mana"]) # Adds its mana contribution.
    _health_state.set_maximum_health(_base_maximum_health + health_bonus) # Applies the combined health ceiling.
    _set_maximum_stamina_effective(_base_maximum_stamina + stamina_bonus) # Applies the combined carrying and stamina ceiling.
    _set_maximum_mana_effective(_base_maximum_mana + mana_bonus) # Applies the combined mana ceiling.

func get_health() -> float: # Returns the current health value.
    return _health_state.get_health()

func get_maximum_health() -> float: # Returns the current maximum health value.
    return _health_state.get_maximum_health()

func get_stamina() -> float: # Returns the current stamina value.
    return _stamina # Exposes the authoritative current stamina.

func get_maximum_stamina() -> float: # Returns the current maximum stamina value used as inventory capacity.
    return _maximum_stamina # Supplies one shared stamina maximum to both status and inventory interfaces.

func has_stamina() -> bool: # Reports whether exertion systems may still spend stamina.
    return _infinite_stamina_enabled or _stamina > 0.0 # Treats infinite stamina as permanently available while preserving ordinary empty-pool behavior otherwise.

func get_mana() -> float: # Returns the current mana value.
    return _mana # Exposes the authoritative current mana.

func get_maximum_mana() -> float: # Returns the current maximum mana value.
    return _maximum_mana # Exposes the authoritative mana range.

func get_revision() -> int: # Reports whether any resource has changed since a caller last refreshed.
    return _revision # Returns the monotonically increasing resource revision.

func is_infinite_health_enabled() -> bool: # Reports whether the developer infinite-health mode is active.
    return _health_state.is_infinite_health_enabled()

func is_infinite_stamina_enabled() -> bool: # Reports whether the developer infinite-stamina mode is active.
    return _infinite_stamina_enabled # Exposes the current stamina-cheat state without allowing direct mutation.

func is_infinite_mana_enabled() -> bool: # Reports whether the developer infinite-mana mode is active.
    return _infinite_mana_enabled # Exposes the authoritative mana-cheat state without allowing direct mutation.

func set_infinite_health_enabled(enabled: bool) -> void: # Enables or disables authoritative prevention of player health loss.
    _health_state.set_infinite_health_enabled(enabled)

func set_infinite_stamina_enabled(enabled: bool) -> void: # Enables or disables authoritative prevention of player stamina consumption.
    if enabled == _infinite_stamina_enabled: # Detects a developer request that would not change cheat state.
        return # Avoids redundant resource work for an unchanged mode.
    _infinite_stamina_enabled = enabled # Stores the requested stamina-cheat state before normalizing the current value.
    if _infinite_stamina_enabled: # Detects activation that must immediately restore the protected resource.
        _set_stamina_internal(_maximum_stamina) # Restores stamina to maximum through the shared revision-tracked mutation path.

func set_infinite_mana_enabled(enabled: bool) -> void: # Enables or disables authoritative prevention of player mana loss.
    if enabled == _infinite_mana_enabled: # Detects a developer request that would not change cheat state.
        return # Avoids redundant resource work for an unchanged mode.
    _infinite_mana_enabled = enabled # Stores the requested mana-cheat state before normalizing the current value.
    if _infinite_mana_enabled: # Detects activation that must immediately restore the protected resource.
        _set_mana_internal(_maximum_mana) # Restores mana to maximum through the shared clamped revision-tracked mutation path.

func apply_damage(amount: float) -> float: # Removes positive health through the existing clamped revision-tracked player resource model and reports actual damage applied.
    var applied := _health_state.apply_damage(amount)
    if applied > 0.0: _health_regen_delay = HEALTH_REGEN_DELAY
    return applied

func set_health(value: float) -> void: # Changes current health while respecting its current maximum and developer protection state.
    _health_state.set_health(value)

func set_maximum_health(value: float) -> void: # Changes maximum health and clamps current health into the new range.
    if not is_finite(value): return # Rejects invalid permanent health growth.
    _base_maximum_health = maxf(value, MINIMUM_MAXIMUM_VALUE) # Stores the permanent maximum independently.
    _refresh_ingredient_maxima() # Retains active bonuses while changing the base.

func set_stamina(value: float) -> void: # Changes current stamina while respecting its current maximum and developer protection state.
    var requested_value: float = _maximum_stamina if _infinite_stamina_enabled else value # Forces maximum stamina while developer infinite-stamina protection is active.
    _set_stamina_internal(requested_value) # Applies the normalized request through the shared clamped revision-tracked mutation path.

func consume_stamina(amount: float) -> float: # Spends up to the requested stamina and reports the amount gameplay may treat as successfully consumed.
    var requested_amount: float = maxf(amount, 0.0) # Rejects negative consumption without turning it into recovery.
    if is_zero_approx(requested_amount): # Detects a no-op resource request before ordinary or protected handling.
        return 0.0 # Reports that no stamina operation was required.
    if _infinite_stamina_enabled: # Detects developer stamina protection before exertion can alter the resource pool.
        return requested_amount # Reports the spend as satisfied so sprint, climb, swim, and jump logic continues while stored stamina remains full.
    if is_zero_approx(_stamina): # Detects an ordinary stamina pool that is already empty.
        return 0.0 # Reports that no stamina could be consumed.
    var previous_stamina: float = _stamina # Retains the prior value so partial final-frame spending can be reported accurately.
    set_stamina(_stamina - requested_amount) # Uses the ordinary clamped setter so HUD revision tracking remains authoritative.
    return previous_stamina - _stamina # Returns the exact amount removed, including a partial final spend at exhaustion.

func restore_stamina(amount: float) -> float: # Restores up to the requested stamina and reports the amount actually recovered.
    var requested_amount: float = maxf(amount, 0.0) * (1.0 + skill_tree.bonus("stamina_recovery")) # Rejects negative recovery without turning it into consumption.
    if is_zero_approx(requested_amount) or is_equal_approx(_stamina, _maximum_stamina): # Detects a no-op request or a full stamina pool.
        return 0.0 # Reports that no stamina needed to be restored.
    var previous_stamina: float = _stamina # Retains the prior value so capped recovery can be reported accurately.
    set_stamina(_stamina + requested_amount) # Uses the ordinary clamped setter so HUD revision tracking remains authoritative.
    return _stamina - previous_stamina # Returns the exact amount restored before the maximum cap.

func set_maximum_stamina(value: float) -> void: # Changes maximum stamina and therefore the inventory's live weight limit.
    if not is_finite(value): return # Rejects invalid permanent stamina growth.
    _base_maximum_stamina = maxf(value, MINIMUM_MAXIMUM_VALUE) # Stores the permanent maximum independently.
    _refresh_ingredient_maxima() # Retains active ingredient bonuses.

func _set_maximum_stamina_effective(value: float) -> void: # Applies the combined permanent and temporary stamina ceiling.
    var next_maximum: float = maxf(value, MINIMUM_MAXIMUM_VALUE) # Guarantees a valid positive maximum.
    if is_equal_approx(next_maximum, _maximum_stamina): # Detects a no-op maximum assignment.
        return # Leaves the revision unchanged when nothing changed.
    _maximum_stamina = next_maximum # Stores the authoritative capacity-defining stamina maximum.
    _stamina = _maximum_stamina if _infinite_stamina_enabled else minf(_stamina, _maximum_stamina) # Keeps protected stamina full while ordinary stamina only clamps to the new capacity.
    _revision += 1 # Marks both the HUD and inventory capacity as changed.

func set_mana(value: float) -> void: # Changes current mana while respecting its current maximum and developer protection state.
    var requested_value: float = _maximum_mana if _infinite_mana_enabled else value # Forces maximum mana while developer infinite-mana protection is active.
    _set_mana_internal(requested_value) # Applies the normalized request through the shared clamped revision-tracked mutation path.

func set_maximum_mana(value: float) -> void: # Changes maximum mana and clamps current mana into the new range.
    if not is_finite(value): return # Rejects invalid permanent mana growth.
    _base_maximum_mana = maxf(value, MINIMUM_MAXIMUM_VALUE) # Stores the permanent maximum independently.
    _refresh_ingredient_maxima() # Retains active ingredient bonuses.

func _set_maximum_mana_effective(value: float) -> void: # Applies the combined permanent and temporary mana ceiling.
    var next_maximum: float = maxf(value, MINIMUM_MAXIMUM_VALUE) # Guarantees a valid positive maximum.
    if is_equal_approx(next_maximum, _maximum_mana): # Detects a no-op maximum assignment.
        return # Leaves the revision unchanged when nothing changed.
    _maximum_mana = next_maximum # Stores the validated maximum mana.
    _mana = _maximum_mana if _infinite_mana_enabled else minf(_mana, _maximum_mana) # Keeps protected mana full while ordinary mana only clamps to the new maximum.
    _revision += 1 # Marks both the range and potentially current mana as changed.

func _set_health_internal(value: float) -> void: # Applies one health mutation without re-evaluating developer cheat policy.
    _health_state.set_health(value)

func _set_stamina_internal(value: float) -> void: # Applies one stamina mutation without re-evaluating developer cheat policy.
    var next_value: float = clampf(value, 0.0, _maximum_stamina) # Restricts stamina to its valid range.
    if is_equal_approx(next_value, _stamina): # Detects a no-op assignment.
        return # Avoids unnecessary interface refreshes.
    _stamina = next_value # Stores the validated stamina value.
    _revision += 1 # Marks the resource model as changed.

func _set_mana_internal(value: float) -> void: # Applies one mana mutation without re-evaluating developer cheat policy.
    var next_value: float = clampf(value, 0.0, _maximum_mana) # Restricts mana to its valid range.
    if is_equal_approx(next_value, _mana): # Detects a no-op assignment.
        return # Avoids unnecessary interface refreshes.
    var previous_mana: float = _mana # Retain the actual resource change for composed recovery timing.
    _mana = next_value # Stores the validated mana value.
    var caster: Node = get_parent().get_node_or_null("MagicCaster") if get_parent() != null else null # Resolve optional actor-local mana recovery.
    if caster != null: caster.mana_changed(previous_mana, _mana) # Resume recovery after depletion without restarting its delay during regeneration.
    _revision += 1 # Marks the resource model as changed.

func try_purchase_skill(id: String) -> bool:
    var ratios: Vector3 = Vector3(get_health_ratio(), get_stamina() / get_maximum_stamina(), get_mana() / get_maximum_mana())
    if not skill_tree.purchase(id): return false
    _refresh_ingredient_maxima()
    set_health(get_maximum_health() * ratios.x)
    set_stamina(get_maximum_stamina() * ratios.y)
    set_mana(get_maximum_mana() * ratios.z)
    _revision += 1
    return true

func restore_skill_progress(data: Dictionary, legacy_points: int = 0) -> void:
    skill_tree.restore(data, legacy_points)
    _refresh_ingredient_maxima()

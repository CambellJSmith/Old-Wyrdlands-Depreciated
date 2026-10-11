extends PlayerVitals # Extends the existing authoritative vitals model with XP spending and compounded stat upgrades.
class_name PlayerLevelingVitals # Exposes typed leveling operations while remaining compatible with every PlayerVitals consumer.

const LEVEL_UP_MULTIPLIER: float = 1.05 # Defines the compounded growth applied to both the selected maximum resource and the next XP requirement.

enum UpgradeStat { # Provides stable typed identifiers for each resource the player may improve.
    HEALTH, # Selects health as the resource upgraded by a completed level.
    MANA, # Selects mana as the resource upgraded by a completed level.
    STAMINA, # Selects stamina as the resource upgraded by a completed level.
} # Completes the fixed set of leveling choices.

func can_level_up() -> bool: # Reports whether the banked experience pool can pay the current level cost.
    return _experience >= get_experience_to_level() # Enables another stat choice whenever enough rollover XP remains for the current threshold.

func get_upgraded_maximum(stat: UpgradeStat) -> float: # Calculates the next compounded maximum for one displayed upgrade option.
    match stat: # Routes the request to the authoritative maximum belonging to the chosen resource.
        UpgradeStat.HEALTH: # Handles the health upgrade preview.
            return get_base_maximum_health() * LEVEL_UP_MULTIPLIER # Compounds from the player's current health maximum.
        UpgradeStat.MANA: # Handles the mana upgrade preview.
            return get_base_maximum_mana() * LEVEL_UP_MULTIPLIER # Compounds from the player's current mana maximum.
        UpgradeStat.STAMINA: # Handles the stamina upgrade preview.
            return get_base_maximum_stamina() * LEVEL_UP_MULTIPLIER # Compounds from the player's current stamina maximum.
    return 0.0 # Supplies a safe fallback if an invalid enum value is forced in dynamically.

func try_level_up(stat: UpgradeStat) -> bool: # Spends exactly one current level cost, applies one stat increase, and preserves all surplus XP for subsequent choices.
    if not can_level_up(): # Rejects attempts made before the banked pool can pay the current scaled requirement.
        return false # Leaves XP, XP cost, and player resources unchanged when no level is available.
    var current_experience_cost: float = get_experience_to_level() # Captures the exact cost paid by this level before the next threshold compounds.
    var next_experience_cost: float = current_experience_cost * LEVEL_UP_MULTIPLIER # Calculates the next level's requirement from the level being purchased.
    if not is_finite(next_experience_cost): # Rejects pathological progression that would overflow the authoritative XP threshold.
        return false # Leaves XP and stats untouched rather than creating an unusable infinite level cost.
    match stat: # Applies the selected upgrade through the existing public resource mutation API.
        UpgradeStat.HEALTH: # Handles a health level choice.
            _upgrade_health() # Raises maximum and current health proportionally.
        UpgradeStat.MANA: # Handles a mana level choice.
            _upgrade_mana() # Raises maximum and current mana proportionally.
        UpgradeStat.STAMINA: # Handles a stamina level choice.
            _upgrade_stamina() # Raises maximum and current stamina proportionally.
        _: # Handles an invalid dynamically supplied choice without spending XP.
            return false # Preserves the complete XP bank until a valid upgrade is selected.
    _experience = maxf(0.0, _experience - current_experience_cost) # Removes only this level's cost so every point of surplus XP rolls into the next bar.
    set_experience_to_level(next_experience_cost) # Stores the compounded requirement without clamping or discarding the remaining XP bank.
    return true # Confirms that one level was spent while preserving any additional affordable levels for the same activation sequence.

func _upgrade_health() -> void: # Compounds health while preserving the player's current health percentage.
    var previous_health: float = get_health() # Captures the current pool before its maximum changes.
    var next_maximum: float = get_base_maximum_health() * LEVEL_UP_MULTIPLIER # Calculates the compounded health ceiling from the authoritative maximum.
    set_maximum_health(next_maximum) # Applies the larger health range through the existing HealthState model.
    set_health(previous_health * LEVEL_UP_MULTIPLIER) # Scales current health by the same factor so its fill percentage is preserved.

func _upgrade_mana() -> void: # Compounds mana while preserving the player's current mana percentage.
    var previous_mana: float = get_mana() # Captures the current pool before its maximum changes.
    var next_maximum: float = get_base_maximum_mana() * LEVEL_UP_MULTIPLIER # Calculates the compounded mana ceiling from the authoritative maximum.
    set_maximum_mana(next_maximum) # Applies the larger mana range through the existing clamped setter.
    set_mana(previous_mana * LEVEL_UP_MULTIPLIER) # Scales current mana by the same factor while respecting infinite-mana policy.

func _upgrade_stamina() -> void: # Compounds stamina while preserving the player's current stamina percentage.
    var previous_stamina: float = get_stamina() # Captures the current pool before its maximum changes.
    var next_maximum: float = get_base_maximum_stamina() * LEVEL_UP_MULTIPLIER # Calculates the compounded stamina ceiling used by movement and carrying capacity.
    set_maximum_stamina(next_maximum) # Applies the larger stamina range through the existing authoritative setter.
    set_stamina(previous_stamina * LEVEL_UP_MULTIPLIER) # Scales current stamina by the same factor while respecting infinite-stamina policy.

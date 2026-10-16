extends SceneTree # Checks timed ingredient stacking, refresh, expiry, and permanent leveling.

func _initialize() -> void: # Waits for global classes to load before testing.
    _run.call_deferred() # Runs checks after initialization.

func _run() -> void: # Exercises the authoritative player resource model without a game scene.
    var vitals: PlayerLevelingVitals = PlayerLevelingVitals.new() # Creates a standalone player stat model.
    var bread: StringName = &"bread" # Exercise the legacy bread stocked by bakeries, NPCs and loot.
    var garlic: StringName = &"garlic_bulb" # Selects a distinct ingredient with an independent timer.
    var bread_effect: Dictionary = IngredientStatBoosts.get_effect(bread) # Reads the first authored effect.
    assert(not bread_effect.is_empty() and bread_effect == IngredientStatBoosts.get_effect(&"country_bread"))
    var garlic_effect: Dictionary = IngredientStatBoosts.get_effect(garlic) # Reads the second authored effect.
    var base_health: float = vitals.get_base_maximum_health() # Captures permanent health for comparison.
    var base_stamina: float = vitals.get_base_maximum_stamina() # Captures permanent stamina for comparison.
    var base_mana: float = vitals.get_base_maximum_mana() # Captures permanent mana for comparison.
    assert(vitals.apply_ingredient(bread)) # Activates the first ingredient.
    vitals._process(60.0) # Advances its timer without requiring a running scene.
    assert(vitals.apply_ingredient(bread)) # Refreshes the same identity.
    assert(is_equal_approx(vitals.get_ingredient_remaining(bread), float(bread_effect["duration"]))) # Requires the full timer to restart.
    assert(is_equal_approx(vitals.get_maximum_health(), base_health + float(bread_effect["health"]))) # Prevents a second bread from stacking.
    assert(vitals.apply_ingredient(garlic)) # Activates a different ingredient.
    assert(is_equal_approx(vitals.get_maximum_health(), base_health + float(bread_effect["health"]) + float(garlic_effect["health"]))) # Adds independent health bonuses.
    assert(is_equal_approx(vitals.get_maximum_stamina(), base_stamina + float(bread_effect["stamina"]) + float(garlic_effect["stamina"]))) # Adds independent stamina bonuses.
    assert(is_equal_approx(vitals.get_maximum_mana(), base_mana + float(bread_effect["mana"]) + float(garlic_effect["mana"]))) # Adds independent mana bonuses.
    var saved: Dictionary = vitals.get_ingredient_effects() # Captures remaining timers for a reload check.
    var restored: PlayerLevelingVitals = PlayerLevelingVitals.new() # Creates a fresh model as though loading a save.
    restored.restore_ingredient_effects(saved) # Restores each identity once.
    assert(is_equal_approx(restored.get_maximum_health(), vitals.get_maximum_health())) # Preserves combined boosts after reload.
    vitals.add_experience(vitals.get_experience_to_level()) # Prepares a permanent stat increase while bonuses are active.
    assert(vitals.try_level_up(PlayerLevelingVitals.UpgradeStat.HEALTH)) # Applies one permanent upgrade.
    assert(is_equal_approx(vitals.get_base_maximum_health(), base_health * PlayerLevelingVitals.LEVEL_UP_MULTIPLIER)) # Excludes ingredient bonuses from permanent growth.
    vitals._process(maxf(float(bread_effect["duration"]), float(garlic_effect["duration"])) + 1.0) # Expires both effects.
    assert(is_equal_approx(vitals.get_maximum_health(), vitals.get_base_maximum_health())) # Leaves only permanent health after expiry.
    assert(is_equal_approx(vitals.get_maximum_stamina(), base_stamina)) # Removes temporary stamina.
    assert(is_equal_approx(vitals.get_maximum_mana(), base_mana)) # Removes temporary mana.
    vitals.free() # Releases the first standalone node.
    restored.free() # Releases the restored standalone node.
    print("PASS ingredient bonuses stack by identity, refresh, restore, and expire") # Reports success for headless runs.
    quit() # Ends the check.

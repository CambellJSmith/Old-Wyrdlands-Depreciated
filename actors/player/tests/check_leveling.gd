extends SceneTree # Runs a focused headless regression check for compounded leveling progression.

func _initialize() -> void: # Starts the check after the SceneTree finishes its initial setup.
    _run.call_deferred() # Defers execution so globally named gameplay classes are fully available.

func _run() -> void: # Verifies XP gating, XP-cost compounding, and stat compounding across consecutive levels.
    var vitals: PlayerLevelingVitals = PlayerLevelingVitals.new() # Creates the authoritative leveling model without requiring the full game scene.
    var initial_health: float = vitals.get_maximum_health() # Captures the starting health maximum for proportional-growth verification.
    assert(is_equal_approx(vitals.get_experience_to_level(), PlayerVitals.EXPERIENCE_TO_LEVEL)) # Requires the first bar to use the authored initial XP cost.
    vitals.add_experience(vitals.get_experience_to_level()) # Fills the first XP bar through the public award path.
    assert(vitals.can_level_up()) # Requires a completely filled first bar to enable leveling.
    assert(vitals.try_level_up(PlayerLevelingVitals.UpgradeStat.HEALTH)) # Spends the first bar on a health upgrade.
    assert(is_zero_approx(vitals.get_experience())) # Requires successful leveling to consume the filled XP bar.
    assert(is_equal_approx(vitals.get_maximum_health(), initial_health * PlayerLevelingVitals.LEVEL_UP_MULTIPLIER)) # Requires the selected stat to retain its compounded growth rule.
    assert(is_equal_approx(vitals.get_experience_to_level(), PlayerVitals.EXPERIENCE_TO_LEVEL * PlayerLevelingVitals.LEVEL_UP_MULTIPLIER)) # Requires the second bar to cost 1.05x the first bar.
    var second_level_cost: float = vitals.get_experience_to_level() # Captures the second bar requirement before the next level is spent.
    vitals.add_experience(second_level_cost - 1.0) # Fills the second bar to just below its current requirement.
    assert(not vitals.can_level_up()) # Prevents leveling before the scaled XP requirement is completely met.
    vitals.add_experience(1.0) # Completes the second XP bar exactly.
    assert(vitals.can_level_up()) # Enables leveling once the full scaled requirement is present.
    assert(vitals.try_level_up(PlayerLevelingVitals.UpgradeStat.MANA)) # Spends the second bar on another valid stat choice.
    assert(is_equal_approx(vitals.get_experience_to_level(), second_level_cost * PlayerLevelingVitals.LEVEL_UP_MULTIPLIER)) # Requires the third bar to compound from the second bar rather than the original cost.
    vitals.free() # Releases the standalone Node after the progression checks finish.
    print("PASS leveling XP cost compounds by 1.05x per completed level") # Reports successful completion for command-line test runs.
    quit() # Ends the headless regression check cleanly.

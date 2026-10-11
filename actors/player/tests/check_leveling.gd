extends SceneTree # Runs a focused headless regression check for compounded leveling progression and XP rollover.

func _initialize() -> void: # Starts the check after the SceneTree finishes its initial setup.
    _run.call_deferred() # Defers execution so globally named gameplay classes are fully available.

func _run() -> void: # Verifies banked XP, visible-bar capping, sequential spending, and compounded level costs.
    var vitals: PlayerLevelingVitals = PlayerLevelingVitals.new() # Creates the authoritative leveling model without requiring the full game scene.
    var initial_health: float = vitals.get_maximum_health() # Captures the starting health maximum for proportional-growth verification.
    var initial_mana: float = vitals.get_maximum_mana() # Captures the starting mana maximum for the second banked level choice.
    var first_level_cost: float = vitals.get_experience_to_level() # Captures the initial authored XP requirement.
    var second_level_cost: float = first_level_cost * PlayerLevelingVitals.LEVEL_UP_MULTIPLIER # Calculates the requirement that follows the first purchased level.
    var rollover_remainder: float = 30.0 # Leaves partial progress after two complete banked levels are consumed.
    var banked_experience: float = first_level_cost + second_level_cost + rollover_remainder # Builds a pool containing two complete scaled levels plus progress toward the third.
    assert(is_equal_approx(first_level_cost, PlayerVitals.EXPERIENCE_TO_LEVEL)) # Requires the first bar to use the authored initial XP cost.
    vitals.add_experience(banked_experience) # Awards more than one level at once through the public XP path.
    assert(is_equal_approx(vitals.get_experience(), banked_experience)) # Requires XP above a full bar to remain stored instead of being capped or discarded.
    assert(is_equal_approx(vitals.get_experience_ratio(), 1.0)) # Requires the visible ring to stay full while rollover XP remains hidden behind it.
    assert(vitals.can_level_up()) # Requires the first complete cost inside the banked pool to enable leveling.
    assert(vitals.try_level_up(PlayerLevelingVitals.UpgradeStat.HEALTH)) # Spends only the first level cost on a health upgrade.
    assert(is_equal_approx(vitals.get_experience(), second_level_cost + rollover_remainder)) # Preserves every point left after paying the first level cost.
    assert(is_equal_approx(vitals.get_maximum_health(), initial_health * PlayerLevelingVitals.LEVEL_UP_MULTIPLIER)) # Requires the selected stat to retain its compounded growth rule.
    assert(is_equal_approx(vitals.get_experience_to_level(), second_level_cost)) # Requires the second bar to cost 1.05x the first bar.
    assert(is_equal_approx(vitals.get_experience_ratio(), 1.0)) # Keeps the visible XP ring full because the remaining bank still covers the second level.
    assert(vitals.can_level_up()) # Requires the rollover pool to expose the next banked level immediately.
    assert(vitals.try_level_up(PlayerLevelingVitals.UpgradeStat.MANA)) # Spends the second scaled level cost on a mana upgrade.
    assert(is_equal_approx(vitals.get_experience(), rollover_remainder)) # Leaves only the partial third-bar progress after two sequential level purchases.
    assert(is_equal_approx(vitals.get_maximum_mana(), initial_mana * PlayerLevelingVitals.LEVEL_UP_MULTIPLIER)) # Applies the second banked level's chosen stat increase independently.
    var third_level_cost: float = second_level_cost * PlayerLevelingVitals.LEVEL_UP_MULTIPLIER # Calculates the next compounded requirement after both banked levels are processed.
    assert(is_equal_approx(vitals.get_experience_to_level(), third_level_cost)) # Requires the third bar to compound from the second bar rather than the original cost.
    assert(not vitals.can_level_up()) # Stops the chained sequence once the remaining bank can no longer pay the current level cost.
    assert(vitals.get_experience_ratio() > 0.0 and vitals.get_experience_ratio() < 1.0) # Displays the leftover rollover as partial progress toward the next level.
    vitals.add_experience(third_level_cost - rollover_remainder + 0.5) # Completes the third bar with a small additional rollover surplus.
    assert(vitals.can_level_up()) # Enables the next level after the accumulated pool crosses the current scaled requirement.
    assert(vitals.try_level_up(PlayerLevelingVitals.UpgradeStat.STAMINA)) # Spends exactly the third level cost without erasing its surplus.
    assert(is_equal_approx(vitals.get_experience(), 0.5)) # Preserves XP earned beyond the third complete bar after the purchase.
    vitals.free() # Releases the standalone Node after the progression checks finish.
    print("PASS leveling banks rollover XP and chains every affordable scaled level") # Reports successful completion for command-line test runs.
    quit() # Ends the headless regression check cleanly.

extends SceneTree # Check stable wizard definitions without requiring imported character assets.

func _initialize() -> void: # Wait until global classes are registered.
    _run.call_deferred() # Run deterministic population checks after startup.

func _run() -> void: # Audit village and city teachers independently from rare traffic choices.
    var town_route: Array[Vector2] = [Vector2(-4.0, 2.0), Vector2(4.0, 2.0), Vector2(4.0, 8.0), Vector2(-4.0, 8.0)] # Represent an already validated ordinary village walking route.
    for seed_value: int in [-200000, 0, 300, 123456, 200000]: # Cover deterministic settlement identities across different seed ranges.
        var wizard: Dictionary = SettlementWizardPopulation.town_resident(town_route, seed_value) # Resolve the persistent village teacher.
        assert(wizard.model == SettlementWizardPopulation.MODEL_INDEX and wizard.role == "resident") # Require standard resident streaming with the wizard appearance.
        assert(wizard.route == town_route and wizard.start == 0) # Reuse the checked village route rather than introducing unchecked terrain placement.
        assert(wizard == SettlementWizardPopulation.town_resident(town_route, seed_value)) # Keep wizard identity stable across refreshes and traffic waves.
        for resident_index: int in range(6): # Inspect all historical ordinary resident identities.
            assert(wizard.seed != seed_value + resident_index * 113) # Keep prior resident save records distinct.
        for guard_index: int in range(2): # Inspect all historical village guard identities.
            assert(wizard.seed != seed_value + 7919 + guard_index * 113) # Keep prior guard save records distinct.
        var city_wizard: Dictionary = SettlementWizardPopulation.city_resident(seed_value) # Resolve the persistent city-square teacher.
        assert(city_wizard.model == SettlementWizardPopulation.MODEL_INDEX and city_wizard.role == "city_wizard") # Use existing wizard appearance with a dedicated persistent city role.
        assert(city_wizard == SettlementWizardPopulation.city_resident(seed_value)) # Keep teacher identity stable after city reconstruction.
        for resident_index: int in range(1, 53): # Inspect all historical city household identities.
            assert(city_wizard.seed != seed_value + resident_index * 113) # Keep every existing peasant record distinct.
        for guard_index: int in range(6): # Inspect all historical city guard identities.
            assert(city_wizard.seed != seed_value + 900100 + guard_index * 113) # Keep every existing guard record distinct.
        assert(city_wizard.seed != seed_value + 900001 and city_wizard.seed != seed_value + 900050) # Keep king and shadow identities distinct.
        _check_square_route(city_wizard.route) # Check every segment against the central square's real obstacle bounds.
    var first: Dictionary = SettlementWizardPopulation.city_resident(300) # Resolve one caller-owned city route.
    first.route.clear() # Simulate a consumer changing its private route.
    assert(SettlementWizardPopulation.city_resident(300).route.size() == 4) # Keep later city builds independent from caller mutation.
    print("PASS deterministic village and city wizard identities, preserved legacy population identities, clear central-square routes and caller-owned city route definitions") # Report focused definition validation.
    quit() # Finish the bounded population check.

func _check_square_route(points: Array[Vector2]) -> void: # Check central-square routes using the same obstacle bounds and navigation margin as the city.
    assert(points.size() == 4) # Require a complete walking circuit.
    var obstacles: Array[Rect2] = [Rect2(9.0, 9.0, 6.0, 6.0), Rect2(-15.0, -14.0, 6.0, 4.0), Rect2(9.0, -14.0, 6.0, 4.0)] # Match the fountain and both market-stall navigation bounds.
    for index: int in range(points.size()): # Visit every segment including the closing leg.
        var start: Vector2 = points[index] # Resolve the segment origin.
        var end: Vector2 = points[(index + 1) % points.size()] # Resolve the next waypoint around the circuit.
        for sample_index: int in range(25): # Inspect the full route at intervals finer than normal movement steps.
            var point: Vector2 = start.lerp(end, float(sample_index) / 24.0) # Resolve a point on the actual walking segment.
            assert(absf(point.x) < 8.0 and point.y >= 0.0 and point.y < 8.0) # Stay within the reserved central square and away from houses or the castle.
            for obstacle: Rect2 in obstacles: # Check each central-square scenery obstruction.
                assert(not obstacle.grow(0.4).has_point(point)) # Respect the same actor-clearance margin as city navigation.

extends SceneTree # Verify actual household furniture is connected to entrances through physical storeys.

func _initialize() -> void: # Begin after production class registration.
    run.call_deferred() # Compose the native room fixtures after initialization.

func run() -> void: # Inspect compact and large homes across every supported family.
    var count: int = 0 # Count actual household navigation fixtures.
    for layout: int in range(1, 8): # Cover domestic and wizard architecture.
        for floors: int in [1, 3]: # Include single-storey sleeping rooms and upper-floor bedrooms.
            for dimensions: Vector2 in [Vector2(4.6, 5.5), Vector2(8.0, 9.0)]: # Cover compact settlement and spacious city footprints.
                var recipe: HouseRecipe = HouseRecipe.new() # Compose the production source recipe.
                recipe.layout = layout # Select the current building family.
                recipe.width = dimensions.x # Select the tested footprint width.
                recipe.depth = dimensions.y # Select the tested footprint depth.
                recipe.floors = 1 if layout == HouseRecipe.Layout.COTTAGE else floors # Preserve ordinary cottage scale.
                recipe.seed_value = 29 # Keep architectural fixtures repeatable.
                var exterior: Node3D = HouseGeometry.new().build(recipe) # Generate actual main and annex module metadata.
                var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate() # Keep room construction independent from exterior metadata mutation.
                parameters["modules"] = exterior.get_meta("house_modules") # Match every exact exterior wing.
                var room: Node3D = HouseInteriorBuilder.build(parameters) # Compose production furniture, floors and stairs.
                var navigation: HouseholdInteriorNavigation = HouseholdInteriorNavigation.new() # Compose the real NPC walking graph.
                navigation.build(room) # Resolve actual body-clear floor cells and returning flights.
                var activities: Array[Dictionary] = HouseholdFurnitureActivities.create(room, navigation) # Inspect reachable real furnishing uses.
                var beds: int = 0 # Require a resident's actual accessible bed.
                for activity: Dictionary in activities: # Verify every admitted furniture approach.
                    var path: PackedVector3Array = navigation.path(room.get_meta("spawn_position"), activity.approach) # Resolve the actual floor-and-stair route.
                    assert(not path.is_empty(), "Household Furniture Disconnected") # Reject unreachable furniture rather than admitting teleport use.
                    if String(activity.kind) == "sleep": beds += 1 # Count accessible actual sleeping furniture.
                if beds == 0: print("NO BED ", layout, " floors ", recipe.floors, " dimensions ", dimensions, " graph ", navigation.graph.get_point_count(), " activities ", activities) # Expose failing architectural anchors for correction.
                assert(beds > 0, "Household Has No Accessible Bed") # Give every supported residence real sleeping space.
                assert(navigation.graph.get_point_count() < 12000) # Bound active-room navigation memory.
                room.free() # Retire native architecture and furnishings.
                exterior.free() # Retire source exterior geometry.
                count += 1 # Record the completed household fixture.
    print("PASS %d household graphs: accessible own beds, real furniture routes, every family and bounded navigation" % count) # Report completed production navigation checks.
    quit() # Finish the focused graph verification.

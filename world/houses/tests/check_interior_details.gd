extends SceneTree # Verify coherent room dressing preserves architecture, collision and deterministic rendering.

func _initialize() -> void: # Start after production global classes register.
    run.call_deferred() # Compose native geometry after scene initialization.

func run() -> void: # Exercise small, medium and large houses in every architectural family.
    var checked: int = 0 # Count verified furnished room recipes.
    var themes: Dictionary = {} # Require actual variety among deterministic household identities.
    for layout: int in range(HouseRecipe.Layout.COTTAGE, HouseRecipe.Layout.WIZARD_TOWER + 1): # Cover every supported house family.
        for dimensions: Vector2 in [Vector2(4.0, 4.0), Vector2(8.0, 9.0), Vector2(14.0, 18.0)]: # Include compact and spacious floor footprints.
            for seed_value: int in range(4): # Exercise multiple stable household themes in each footprint.
                var recipe: HouseRecipe = HouseRecipe.new() # Use the production architectural recipe.
                recipe.layout = layout # Select the current family.
                recipe.width = dimensions.x # Set the tested room width.
                recipe.depth = dimensions.y # Set the tested room depth.
                recipe.floors = 1 if layout == HouseRecipe.Layout.COTTAGE else 3 # Exercise upper floor dressing where supported.
                recipe.seed_value = seed_value + layout * 91 # Retain reproducible household identities.
                var exterior: Node3D = HouseGeometry.new().build(recipe) # Derive exact production exterior modules.
                var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate() # Keep exterior metadata detached.
                parameters["modules"] = exterior.get_meta("house_modules") # Match real annexes and projecting storeys.
                var room: Node3D = HouseInteriorBuilder.build(parameters) # Build the expanded production interior.
                var repeated: Node3D = HouseInteriorBuilder.build(parameters) # Rebuild the same house independently.
                var plan: Dictionary = room.get_meta("interior_plan") # Read exact circulation and room volumes.
                var baseline: Node3D = Node3D.new() # Compose the existing shell and furniture without the new dressing.
                var geometry: InteriorGeometry = InteriorGeometry.new(baseline) # Use the same production static batching.
                HouseInteriorShell.build(geometry, plan) # Retain original shell and window components.
                HouseInteriorStairs.build(geometry, plan) # Retain original native stair collision.
                HouseInteriorFurniture.build(geometry, plan) # Retain original physical furniture envelopes.
                geometry.finish() # Upload the undressed baseline geometry.
                var original: Array = baseline.get_meta("interior_features") # Read original semantic collision and furniture bounds.
                var features: Array = room.get_meta("interior_features") # Inspect expanded deterministic room details.
                assert(features.size() > original.size()) # Require actual added household decoration.
                assert(features.slice(0, original.size()) == original) # Preserve every original architecture and furniture placement.
                assert(features == repeated.get_meta("interior_features")) # Keep dressing deterministic across room reconstruction.
                assert(room.get_meta("interior_theme") == repeated.get_meta("interior_theme")) # Keep household identity stable across visits.
                themes[room.get_meta("interior_theme")] = true # Record realized household variety.
                var body: StaticBody3D = room.get_node("Interior Collision") # Resolve expanded native physical ownership.
                var original_body: StaticBody3D = baseline.get_node("Interior Collision") # Resolve the original physical envelope.
                assert(body.get_child_count() == original_body.get_child_count()) # Add no new collision that could obstruct movement.
                for index: int in range(body.get_child_count()): # Compare each retained shape and transform.
                    var collider: CollisionShape3D = body.get_child(index) # Read the expanded physical shape.
                    var source: CollisionShape3D = original_body.get_child(index) # Read its undressed counterpart.
                    assert(collider.transform == source.transform and collider.shape.get_class() == source.shape.get_class()) # Preserve collision position and type.
                    if collider.shape is BoxShape3D: assert((collider.shape as BoxShape3D).size == (source.shape as BoxShape3D).size) # Preserve every physical furniture dimension.
                    elif collider.shape is ConvexPolygonShape3D: assert((collider.shape as ConvexPolygonShape3D).points == (source.shape as ConvexPolygonShape3D).points) # Preserve native stair hulls exactly.
                for index: int in range(original.size(), features.size()): # Inspect only the newly added visible details.
                    var feature: Dictionary = features[index] # Resolve this added object's semantic bounds.
                    assert(not bool(feature.solid)) # Keep all new dressing outside collision ownership.
                    var bounds: AABB = feature.bounds # Read the new object's actual visible dimensions.
                    var inside: bool = false # Require a real room to contain this decoration.
                    for module: Dictionary in plan.modules: # Inspect every exact main or annex volume.
                        for level: int in range(int(module.floors)): # Resolve the containing storey independently.
                            var rect: Rect2 = HouseInteriorPlan.floor_rect(module, level, layout).grow(0.01) # Allow only tiny edge tolerances around authored room boundaries.
                            if rect.encloses(Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))) and bounds.position.y >= float(level) * float(plan.height) and bounds.end.y <= float(level + 1) * float(plan.height) - 0.08: inside = true # Keep decoration inside a real room and below its ceiling.
                    assert(inside, "Interior Detail Outside Room: %s" % String(feature.name)) # Reject decorations that clip beyond the architectural envelope.
                var mesh: ArrayMesh = room.get_node("Interior Geometry").mesh # Read the final opaque room batch.
                var arrays: Array = mesh.surface_get_arrays(0) # Inspect expanded native rendering buffers.
                var repeated_arrays: Array = repeated.get_node("Interior Geometry").mesh.surface_get_arrays(0) # Inspect an independent deterministic rebuild.
                assert(mesh.get_surface_count() == 1 and arrays == repeated_arrays) # Keep opaque room dressing deterministic in one draw batch.
                room.free() # Retire the expanded disposable interior.
                repeated.free() # Release the independent rebuild.
                baseline.free() # Release original geometry and container instances.
                exterior.free() # Release source architectural geometry.
                checked += 1 # Record the completed production recipe check.
    assert(themes.size() == HouseInteriorDetails.THEMES.size() + 1) # Require every domestic identity and the wizard theme to appear.
    print("PASS %d expanded interiors: household variety, deterministic native mesh, contained details and unchanged collision" % checked) # Report completed expansion checks.
    quit() # Finish the focused production geometry regression.

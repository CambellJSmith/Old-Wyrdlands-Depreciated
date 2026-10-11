extends SceneTree # Verify complete deterministic interiors against actual generated building footprints.

func _initialize() -> void: # Begin checks after global class registration.
    run.call_deferred() # Permit actual room ready callbacks and physics synchronization.

func count_features(room: Node3D, title: String) -> int: # Inspect semantic furniture and structure inside the static draw batch.
    var count: int = 0 # Track matching authored room features.
    for feature: Dictionary in room.get_meta("interior_features"): # Read detached construction observations.
        if feature.name == title: count += 1 # Count only the requested physical or decorative feature.
    return count # Return the observed room content.

func run() -> void: # Exercise every house family with actual exterior modules and native physics queries.
    var checked: int = 0 # Count completed independent house fixtures.
    for layout: int in range(1, 8): # Cover cottages, halls, wings, jetties, ordinary towers and wizard towers.
        for seed_value: int in range(6): # Cover varying real recipe footprints and material palettes.
            var recipe: HouseRecipe = HouseRecipe.new() # Compose the production building resource.
            recipe.layout = layout # Select the currently verified architectural family.
            recipe.seed_value = seed_value + layout * 91 # Retain stable independent fixture identities.
            if layout == HouseRecipe.Layout.WIZARD_TOWER: WizardTowerPlacement.configure(recipe, false) # Use the real generated wizard tower footprint.
            var exterior: Node3D = HouseGeometry.new().build(recipe) # Read actual generated wing dimensions rather than inventing an interior approximation.
            var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate() # Keep fixture context separate from exterior metadata.
            parameters["modules"] = exterior.get_meta("house_modules") # Supply exact generated main and annex volumes.
            parameters["interior_key"] = "interior-fixture:%d:%d" % [layout, seed_value] # Isolate real container ownership for each fixture.
            var room: Node3D = HouseInteriorBuilder.build(parameters) # Build actual connected architecture, stairs and furnishings.
            var repeated: Node3D = HouseInteriorBuilder.build(parameters) # Reconstruct the same house independently.
            var plan: Dictionary = room.get_meta("interior_plan") # Inspect resolved circulation and room volumes.
            assert(plan.modules.size() == (3 if layout == HouseRecipe.Layout.CROSS else 2 if layout == HouseRecipe.Layout.L_SHAPED else 1)) # Preserve every actual exterior wing inside the building.
            assert(count_features(room, "Floor") >= int(parameters.floors)) # Build usable surfaces on every storey.
            assert(count_features(room, "Floorboard") > 5 and count_features(room, "Window Frame") > 4) # Require architectural finishes rather than an empty box.
            assert(count_features(room, "Ceiling Beam") >= int(parameters.floors) * 2) # Retain visible timber structure at every level.
            assert(room.get_meta("interior_features") == repeated.get_meta("interior_features")) # Preserve room identity across independent visits.
            assert(room.get_node("Interior Geometry").mesh.get_surface_count() == 1) # Keep opaque structural and furniture geometry in one native draw batch.
            assert(room.get_node("Household Chest").loot_key == parameters.interior_key) # Tie storage to stable house identity.
            root.add_child(room) # Execute native glazing, lighting, container and physics ownership.
            await physics_frame # Allow static shapes to enter the actual physics space.
            await physics_frame # Complete broadphase synchronization before capsule queries.
            var space: PhysicsDirectSpaceState3D = room.get_world_3d().direct_space_state # Inspect actual room collision.
            var capsule: CapsuleShape3D = CapsuleShape3D.new() # Match the authored first-person player's physical dimensions.
            capsule.radius = 0.4 # Match the player's existing horizontal body extent.
            capsule.height = 1.8 # Match the player's existing standing height.
            var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new() # Probe usable spawn and circulation positions.
            query.shape = capsule # Use a real capsule instead of point-only clearance checks.
            query.transform.origin = room.to_global(plan.spawn + Vector3.UP * 0.9) # Match the player's feet-relative collision centre.
            assert(space.intersect_shape(query).is_empty()) # Keep the entrance spawn clear of furniture and stairs.
            for level: int in range(int(parameters.floors)): # Check the reserved aisle on every storey.
                for fraction: float in [0.15, 0.35, 0.55, 0.65]: # Preserve a capsule-clear route toward rear household storage.
                    var point: Vector3 = Vector3(plan.corridor, float(level) * plan.height + 0.2, -float(plan.modules[0].depth) * 0.5 + fraction * float(plan.modules[0].depth)) # Resolve the actual reserved corridor location.
                    query.transform.origin = room.to_global(point + Vector3.UP * 0.9) # Probe the full player body at this floor.
                    assert(space.intersect_shape(query).is_empty()) # Prevent furniture and rails from blocking the main aisle.
            if layout == HouseRecipe.Layout.WIZARD_TOWER: assert(count_features(room, "Alchemy Phial") > 0 and count_features(room, "Library Spellbook") > 0) # Give wizard storeys distinct alchemy and library purposes.
            checked += 1 # Record a fully validated house fixture.
            room.free() # Retire interactive storage, lights, meshes and collision together.
            repeated.free() # Retire detached deterministic comparison geometry.
            exterior.free() # Release source architecture and recipe metadata.
    _check_persistent_storage() # Verify actual storage survives disposable room reconstruction.
    print("PASS %d detailed interiors: exact wings, all floors, static batches, deterministic furnishings, capsule-clear circulation, wizard themes and persistent storage" % checked) # Report completed production interior checks.
    quit() # Finish the focused suite successfully.

func _check_persistent_storage() -> void: # Verify room visits do not reroll or refill household containers.
    var parameters: Dictionary = {"layout": HouseRecipe.Layout.COTTAGE, "seed": 81031, "width": 5.5, "depth": 5.5, "floors": 1, "interior_key": "interior-persistence-fixture"} # Supply stable detached household ownership.
    var room: Node3D = HouseInteriorBuilder.build(parameters) # Build the first visited room.
    root.add_child(room) # Initialize the actual persistent LootChest.
    var chest: LootChest = room.get_node("Household Chest") # Resolve native interactive room storage.
    var stock: LootStorage = chest.get_loot_inventory() # Read actual retained container contents.
    assert(stock.get_stack_count() > 0) # Require usable initially populated storage.
    var id: StringName = stock.get_stack_at(0).get_item_id() # Select a real generated stock entry.
    stock.remove_item(id, stock.get_stack_at(0).get_quantity()) # Remove actual goods before revisiting the house.
    chest.set_loot_open(true) # Exercise the real interactive lid behavior.
    assert(chest._lid.rotation.x < 0.0) # Require actual visual container opening.
    var saved_count: int = stock.get_stack_count() # Capture the changed persistent stock count.
    room.free() # Remove the disposable room without discarding its persistent container record.
    room = HouseInteriorBuilder.build(parameters) # Rebuild the same household independently.
    root.add_child(room) # Restore the actual native chest from retained ownership.
    chest = room.get_node("Household Chest") # Resolve the replacement container instance.
    assert(chest.get_loot_inventory() == stock and stock.get_stack_count() == saved_count) # Preserve the changed contents without generating replacement goods.
    room.free() # Retire the replacement room after persistence validation.

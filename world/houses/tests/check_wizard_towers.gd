extends SceneTree # Verify wizard tower geometry, placement and composed study furniture.

class ImmediateScheduler extends GenerationScheduler: # Keep detached generator comparisons deterministic.
    func checkpoint(_owner: Node = null) -> bool: # Admit generation steps without depending on rendered frames.
        return true # Allow the controlled fixture to finish.
    func operation_checkpoint(_owner: Node = null) -> bool: # Admit deterministic mesh uploads.
        return true # Keep source geometry identical across build paths.

func _initialize() -> void: # Start after global class registration.
    run.call_deferred() # Permit asynchronous native geometry checks.

func signature(building: Node3D) -> Array: # Compare native roof primitives, batched walls and shared collision.
    var result: Array = [] # Retain ordered native geometry observations.
    for child: Node in building.get_children(): # Inspect all directly composed building parts.
        if child is MeshInstance3D: # Capture visible geometry and its local placement.
            result.append(child.transform) # Include roof scaling and entrance marker orientation.
            result.append(hash(var_to_bytes(child.mesh.surface_get_arrays(0)))) # Compare actual vertex and triangle buffers.
        elif child is StaticBody3D: # Capture all collision shapes owned by the shared house body.
            for collider: CollisionShape3D in child.get_children(): # Inspect ordinary walls and the convex wizard roof.
                result.append(collider.transform) # Require physical placement to match across paths.
                if collider.shape is BoxShape3D: result.append(collider.shape.size) # Compare wall and foundation extents.
                elif collider.shape is ConvexPolygonShape3D: result.append(collider.shape.points) # Compare the actual wizard roof hull.
    result.append(building.get_meta("bounds")) # Include complete spire culling bounds.
    return result # Supply a deterministic source geometry signature.

func run() -> void: # Exercise both procedural build paths and reusable tower composition.
    assert(HouseRecipe.Layout.TOWER == 6 and HouseRecipe.Layout.WIZARD_TOWER == 7) # Preserve existing recipe enum identities when adding the new building.
    var scheduler: ImmediateScheduler = ImmediateScheduler.new() # Supply deterministic generation checkpoints.
    for seed_value: int in range(8): # Cover varied rectangular validated footprints and masonry palettes.
        var recipe: HouseRecipe = HouseRecipe.new() # Compose the ordinary authored recipe resource.
        recipe.seed_value = seed_value # Keep every direct and scheduled pair deterministic.
        recipe.width = 4.6 + float(seed_value % 4) * 0.5 # Cover compact and wider town plots.
        recipe.depth = 5.5 + float(seed_value % 3) # Cover retained rectangular town foundations.
        WizardTowerPlacement.configure(recipe) # Reuse the actual placement conversion rule.
        var tower: Node3D = HouseGeometry.new().build(recipe) # Build ordinary stone walls and the composed wizard spire.
        var scheduled: Node3D = await HouseGeometry.new().build_incremental(recipe, true, scheduler) # Exercise the actual streaming generator path.
        assert(scheduled != null and signature(tower) == signature(scheduled)) # Require matching meshes, bounds and physical roof geometry.
        assert(tower.get_meta("house_parameters").layout == HouseRecipe.Layout.WIZARD_TOWER) # Preserve enterable building identity for interior selection.
        assert(tower.get_meta("bounds").size.y > 17.0) # Require a visibly tall tower silhouette.
        var footprint: Rect2 = SettlementSampler.house_bounds(recipe) # Read the exact terrain reservation used by generation.
        var actual: AABB = tower.get_meta("bounds") # Read combined masonry, roof and ornament bounds.
        assert(actual.position.x >= footprint.position.x and actual.end.x <= footprint.end.x) # Keep every horizontal roof component inside its validated ground bounds.
        assert(actual.position.z >= footprint.position.y and actual.end.z <= footprint.end.y) # Keep the entrance ornament and roof depth inside the plot.
        var room: Node3D = Node3D.new() # Compose a disposable study fixture independently from travel orchestration.
        WizardTowerInterior.decorate(room, Vector3.ZERO, recipe.resolve()) # Exercise actual bounded wizard furniture placement.
        assert(room.get_child_count() == 1 and room.get_child(0).get_child_count() > 20) # Require a furnished study rather than an empty tower room.
        room.free() # Release furniture and native collision together.
        tower.free() # Release direct geometry and physical hulls.
        scheduled.free() # Release scheduled geometry and physical hulls.
    var selected: int = 0 # Observe stable wilderness tower selection across detached homestead identities.
    for seed_value: int in range(240): # Cover repeated recipe identities without allocating scene geometry.
        if WizardTowerPlacement.is_wilderness_tower(seed_value): selected += 1 # Count actual isolated tower policy results.
        assert(WizardTowerPlacement.is_wilderness_tower(seed_value) == WizardTowerPlacement.is_wilderness_tower(seed_value)) # Keep placement deterministic for a stable save/world identity.
    assert(selected > 0 and selected < 120) # Keep isolated towers occasional rather than absent or universal.
    assert(WizardTowerPlacement.is_city_plot(Vector2(60, 60)) and not WizardTowerPlacement.is_city_plot(Vector2(12, 12))) # Reserve a residential city block instead of the busy central square.
    var scene: Node3D = load("res://world/houses/wizard_tower/wizard_tower.tscn").instantiate() # Verify the reusable editor-ready tower scene.
    root.add_child(scene) # Execute its normal procedural ready lifecycle.
    assert(scene.get_meta("house_parameters").layout == HouseRecipe.Layout.WIZARD_TOWER) # Expose the same building identity for hand-placed towers.
    scene.free() # Retire editor-ready generated geometry after validation.
    scheduler.free() # Release the detached deterministic scheduler.
    print("PASS wizard tower recipes, direct/scheduled geometry and collision parity, conservative plot bounds, study furniture, wilderness selection and reusable scene") # Report completed building checks.
    quit() # Finish the focused suite successfully.

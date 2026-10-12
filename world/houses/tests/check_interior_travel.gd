extends SceneTree # Verify detached building visits preserve exterior simulation and return collision.

class TrackedExterior extends Node3D: # Model streaming callbacks that must never observe interior coordinates.
    var frames: int = 0 # Count real exterior process callbacks.
    func _process(_delta: float) -> void: # Observe native process-mode ownership.
        frames += 1 # Record every admitted exterior update.

class TravelPlayer extends FirstPersonPlayer: # Isolate travel ownership from unrelated player scene dependencies.
    func _ready() -> void: pass # Leave authored movement nodes outside this focused travel fixture.
    func _physics_process(_delta: float) -> void: pass # Let production travel own physics admission without running unrelated movement.

func _initialize() -> void: # Run after native global class registration.
    run.call_deferred() # Let the scene tree initialize before composing gameplay fixtures.

func run() -> void: # Exercise production building travel with native geometry and a minimal exterior hierarchy.
    var game: Node3D = Node3D.new() # Own the same sibling composition used by gameplay.
    root.add_child(game) # Admit the fixture to native processing.
    var world: Node3D = Node3D.new() # Own terrain and exterior streaming.
    world.name = "World" # Match the production world path.
    game.add_child(world) # Attach exterior ownership.
    var terrain: InfiniteTerrain = InfiniteTerrain.new() # Exercise actual coordinate conversion without starting world generation.
    terrain.name = "Terrain" # Match the production terrain path.
    terrain.set_process(false) # Keep uninitialized terrain generation outside this focused fixture.
    terrain.set_physics_process(false) # Keep uninitialized origin rebasing outside this focused fixture.
    world.add_child(terrain) # Retain terrain under the suspended world root.
    terrain.set("_world_origin_offset", Vector2(12000.0, -8000.0)) # Exercise a retained entrance after a nonzero floating-origin offset.
    var settlements: TrackedExterior = TrackedExterior.new() # Observe real exterior callback suspension.
    settlements.name = "Settlements" # Match the production streamer path.
    world.add_child(settlements) # Attach a streaming root that must survive indoor visits.
    var light: DirectionalLight3D = DirectionalLight3D.new() # Retain the game's shared outdoor light.
    world.add_child(light) # Keep light separate from the suspended streamers.
    var entities: Node3D = Node3D.new() # Own actors separately from exterior geometry.
    entities.name = "DynamicEntities" # Match the production actor path.
    game.add_child(entities) # Attach the player's simulation owner.
    var player: FirstPersonPlayer = TravelPlayer.new() # Use the production player type while isolating authored movement dependencies.
    var vitals: PlayerVitals = PlayerVitals.new() # Supply the player's inherited authoritative resource reference.
    vitals.name = "PlayerVitals" # Match the inherited onready path.
    vitals.set_process(false) # Keep unrelated resource simulation outside the travel fixture.
    player.add_child(vitals) # Satisfy the production player's inherited scene dependency.
    var player_collider: CollisionShape3D = CollisionShape3D.new() # Supply the player's inherited body reference.
    player_collider.name = "CollisionShape3D" # Match the inherited onready collider path.
    var capsule: CapsuleShape3D = CapsuleShape3D.new() # Compose a native player-sized body.
    capsule.radius = 0.4 # Match the standing player's horizontal profile.
    capsule.height = 1.8 # Match the standing player's headroom.
    player_collider.shape = capsule # Bind physical player collision.
    player_collider.position.y = 0.9 # Keep the body feet-relative.
    player.add_child(player_collider) # Register the minimal standing actor body.
    var head: Node3D = Node3D.new() # Supply inherited look ownership.
    head.name = "Head" # Match the inherited head path.
    player.add_child(head) # Satisfy the production player's look reference.
    var camera: Camera3D = Camera3D.new() # Supply inherited interaction-view ownership.
    camera.name = "Camera3D" # Match the inherited view path beneath the head.
    head.add_child(camera) # Keep the player type's onready paths complete.
    player.set_process(false) # Avoid unrelated movement composition in this travel fixture.
    entities.add_child(player) # Keep the player separate from suspended actors.
    player.set_physics_process(false) # Avoid uninitialized movement callbacks during fixture setup.
    var actor: TrackedExterior = TrackedExterior.new() # Observe native outside-actor suspension.
    entities.add_child(actor) # Compose an exterior actor beside the player.
    var hidden: Node3D = Node3D.new() # Retain an intentionally hidden exterior subsystem.
    hidden.name = "GroundFlora" # Match a sibling streamer path.
    hidden.visible = false # Exercise restoration of existing visibility ownership.
    hidden.process_mode = Node.PROCESS_MODE_DISABLED # Exercise preservation of an already-disabled subsystem.
    game.add_child(hidden) # Attach the optional exterior root.
    var interiors: BuildingInteriors = BuildingInteriors.new() # Exercise production room travel and suspension together.
    interiors.name = "BuildingInteriors" # Match the production controller path.
    game.add_child(interiors) # Retain the controller outside suspended exterior roots.
    interiors.initialize(player, terrain) # Bind the actual travel dependencies.
    var exterior: Node3D = Node3D.new() # Compose a retained doorway far from the interior origin.
    exterior.name = "Travel Fixture House" # Supply deterministic household storage identity.
    exterior.position = Vector3(280.0, 4.0, -310.0) # Keep the entrance distinct from detached room coordinates.
    exterior.rotation.y = 0.7 # Exercise rotated outward doorway facing.
    exterior.set_meta("house_parameters", {"width": 5.5, "depth": 5.5, "floors": 1, "seed": 730019}) # Supply a compact real furnished room.
    settlements.add_child(exterior) # Make the house share its streamer's native lifetime.
    var ground: StaticBody3D = StaticBody3D.new() # Supply native exterior entrance collision.
    exterior.add_child(ground) # Give the doorway collision the streamer's suspension ownership.
    var collider: CollisionShape3D = CollisionShape3D.new() # Retain a simple physical entrance floor.
    var shape: BoxShape3D = BoxShape3D.new() # Compose bounded native floor geometry.
    shape.size = Vector3(8.0, 0.2, 12.0) # Cover the retained entry and exit footprint.
    collider.shape = shape # Bind the physical exterior floor.
    collider.position.y = -0.1 # Place the floor beneath the exterior return point.
    ground.add_child(collider) # Register entrance collision beneath the suspended root.
    var return_position: Vector3 = terrain.local_to_world_position(exterior.to_global(Vector3(0.0, 1.0, -4.75))) # Resolve the expected exterior doorway before suspending streaming.
    await interiors._enter_room(exterior) # Enter through the production detached-room flow.
    assert(interiors._active_room != null and is_instance_valid(exterior)) # Retain both the usable room and its real exterior.
    assert(player.is_physics_processing() and light.can_process()) # Keep gameplay and shared lighting admitted indoors.
    assert(not terrain.can_process() and not settlements.can_process() and not actor.can_process()) # Prevent outdoor terrain and actors from observing detached room coordinates.
    var updates: int = settlements.frames # Capture the last exterior streaming update.
    for frame: int in range(4): await process_frame # Let real process frames advance while the player occupies the room.
    assert(settlements.frames == updates) # Prove suspension stops actual exterior callbacks.
    player.rotation.y = -1.2 # Simulate turning inside the room independently from the return doorway.
    assert(interiors.get_save_position().is_equal_approx(return_position)) # Save the retained entrance instead of detached room coordinates.
    assert(is_equal_approx(interiors.get_save_yaw(), exterior.global_rotation.y)) # Save outward doorway facing independently from interior look input.
    player.set_physics_process(false) # Avoid unrelated player movement in the isolated native fixture.
    await interiors._leave_room() # Restore the real retained exterior through production travel.
    player.set_physics_process(false) # Finish travel assertions without activating uninitialized movement dependencies.
    assert(player.global_position.is_equal_approx(terrain.world_to_local_position(return_position))) # Return to the original retained entrance.
    assert(terrain.can_process() and settlements.can_process() and actor.can_process()) # Restore exterior simulation ownership.
    assert(hidden.process_mode == Node.PROCESS_MODE_DISABLED and not hidden.visible) # Preserve originally disabled and hidden subsystems.
    assert(interiors._active_room == null and not interiors._busy) # Release room and travel ownership after exit.
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 0.5, player.global_position - Vector3.UP * 2.0) # Probe the returned doorway after native physics synchronization.
    query.exclude = [player.get_rid()] # Probe exterior floor collision independently from the player's own body.
    var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query) # Exercise actual restored exterior collision.
    assert(not hit.is_empty() and hit.collider == ground) # Require a real floor beneath the restored player before movement resumes.
    var city: Node3D = Node3D.new() # Model the active native city exterior.
    city.name = "CitySpace" # Match the production city root path.
    game.add_child(city) # Retain the city beside wilderness ownership.
    terrain.process_mode = Node.PROCESS_MODE_DISABLED # Model city-owned wilderness suspension.
    terrain.visible = false # Retain the city travel controller's prior visibility state.
    var state: InteriorExteriorState = InteriorExteriorState.new() # Exercise nested city and building ownership directly.
    state.suspend(game, player) # Freeze the active city and already-paused wilderness.
    assert(not city.can_process() and not city.visible) # Keep city actors outside the detached room.
    state.restore() # Leave the building while remaining inside the city.
    assert(city.can_process() and city.visible) # Restore the city exterior.
    assert(not terrain.can_process() and not terrain.visible) # Keep wilderness under existing city travel ownership.
    state.suspend(game, player) # Retain exterior state through independent subtree removal.
    city.free() # Model a city root removed during scene teardown.
    state.restore() # Tolerate the freed root while restoring all surviving exterior roots.
    assert(not terrain.can_process() and not terrain.visible) # Preserve surviving prior ownership through partial teardown.
    game.free() # Retire fixture nodes and retained room state together.
    print("PASS building travel suspends exterior callbacks, retains entrances, preserves save facing and restores nested city ownership") # Report production travel coverage.
    quit() # Finish the focused regression.

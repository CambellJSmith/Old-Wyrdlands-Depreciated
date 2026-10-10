extends SceneTree # Verify real camp weapon collection, interaction and persistent removal.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve integrated actor and equipment dependencies before isolated camp checks.

func _initialize() -> void: # Wait for ordinary project autoload initialization.
    run.call_deferred() # Exercise the production pickup through a controlled player and camp.

func run() -> void: # Check real scenery, interaction rays, atomic inventory transfer and camp reconstruction.
    assert(GAME != null) # Require the complete game composition to compile.
    LootSession.records.clear() # Begin with untouched camp pickup records.
    var game: Node3D = Node3D.new() # Own the controlled camp, player and existing loot interface.
    root.add_child(game) # Activate normal scene and physics ownership.
    var terrain: InfiniteTerrain = InfiniteTerrain.new() # Provide real terrain sampling for grounded camp furniture.
    game.add_child(terrain) # Initialize the ordinary terrain sampler dependencies.
    terrain.set_process(false) # Keep procedural streaming outside the pickup regression.
    terrain.set_physics_process(false) # Drive camp rebasing explicitly instead of following a moving player.
    var sampler: CampSampler = CampSampler.new(terrain) # Use the same grounding source as streamed camps.
    var centre: Vector2 = Vector2(100.0, 100.0) # Supply a stable absolute camp anchor.
    var camp: Node3D = CampGeometry.new().build(sampler, centre, 0.7, 41) # Build actual terrain-aware stumps and weapon pickups.
    camp.position = Vector3(30.0, 2.0, 40.0) # Exercise embedded weapons beneath a transformed camp root.
    game.add_child(camp) # Activate persistent pickup stock and interaction areas.
    var first: WeaponPickup = camp.get_node("ChoppingStump0/Axe") # Resolve the first actual camp axe.
    var second: WeaponPickup = camp.get_node("ChoppingStump1/Axe") # Resolve the independently collectable second axe.
    var first_stock: LootStorage = first.get_loot_inventory() # Retain stock independently of the camp scene lifetime.
    assert(first_stock != second.get_loot_inventory() and first_stock.get_stack_count() == 1) # Give each stump separate single-weapon stock without chest clutter.
    assert(first_stock.get_stack_at(0).get_item_id() == EquipmentCatalog.WOODSMAN_AXE.item_id) # Match the existing usable weapon definition.
    var entities: Node3D = Node3D.new() # Match the existing player interface dependency path.
    entities.name = "DynamicEntities" # Resolve the production loot interface's player owner.
    game.add_child(entities) # Install the player container before the interface.
    var player: FirstPersonPlayer = load("res://actors/player/first_person_player.tscn").instantiate() # Use actual inventory, equipment and camera composition.
    player.name = "Player" # Match the existing interaction interface path.
    entities.add_child(player) # Initialize the real player-owned inventory and equipment models.
    player.set_fly_mode_enabled(true) # Keep the test camera stationary without generated terrain collision.
    var inventory: PlayerInventory = player.get_node("PlayerInventory") # Resolve actual capacity-enforcing inventory storage.
    var vitals: PlayerVitals = player.get_node("PlayerVitals") # Resolve the live carrying-limit source.
    var equipment: PlayerEquipment = player.get_node("PlayerEquipment") # Resolve the actual held-weapon implementation.
    var ui: LootUI = LootUI.new() # Exercise the existing interaction input and prompt owner.
    game.add_child(ui) # Resolve player dependencies through normal native UI composition.
    ui.set_process(false) # Drive prompts and interaction explicitly for deterministic checks.
    _aim(player, first) # Aim at the exposed handle of the embedded axe.
    await physics_frame # Register the camp's passive pickup areas in the physics world.
    await process_frame # Finish pending scene and collider setup.
    assert(ui._ray_target() == first) # Resolve the real axe through the same occlusion-aware ray used in gameplay.
    var wall: StaticBody3D = StaticBody3D.new() # Reproduce a solid obstacle between camera and pickup.
    var blocker: CollisionShape3D = CollisionShape3D.new() # Own the temporary solid occluder shape.
    var box: BoxShape3D = BoxShape3D.new() # Use a cheap solid box across the interaction ray.
    box.size = Vector3(0.5, 0.5, 0.1) # Cover the targeted line without touching the axe itself.
    blocker.shape = box # Install the temporary occlusion geometry.
    wall.add_child(blocker) # Compose normal world collision ownership.
    game.add_child(wall) # Activate the obstacle in the player's physics world.
    wall.global_position = player.get_view_camera().global_position.lerp(first.global_transform * Vector3(0.0, -0.1, 0.0), 0.5) # Place it directly between the camera and handle.
    await physics_frame # Synchronize the newly installed solid collider.
    await process_frame # Finish the physics step before querying interaction.
    assert(ui._ray_target() == null) # Keep weapons inaccessible through solid scenery.
    wall.free() # Remove the temporary occluder.
    camp.position += Vector3(256.0, 0.0, -256.0) # Simulate a streamed scenery origin translation.
    _aim(player, first) # Move the controlled camera with the transformed pickup.
    await physics_frame # Synchronize the translated passive interaction target.
    await process_frame # Complete the translated physics state.
    assert(ui._ray_target() == first and first.get_loot_inventory() == first_stock) # Preserve interaction and persistent stock through origin rebasing.
    vitals.set_maximum_stamina(0.1) # Reproduce insufficient carrying capacity.
    var revision: int = first_stock.get_revision() # Snapshot stock before a rejected collection.
    ui._collect_weapon(first) # Exercise the actual direct-pickup handler without requiring headless pointer capture.
    assert(first.is_visible_in_tree() and first_stock.get_revision() == revision and inventory.get_stack_count() == 0) # Preserve weapon and player inventories after a capacity failure.
    assert("Cannot Take" in ui._prompt.text and not ui._panel.visible) # Report the failure without opening a loot menu.
    vitals.set_maximum_stamina(100.0) # Restore enough carrying capacity for the real weapon.
    ui._collect_weapon(first) # Collect the axe through the same direct-pickup handler used by interaction input.
    assert(not first.is_visible_in_tree() and first.collision_layer == 0 and first_stock.get_stack_count() == 0) # Remove the collected weapon and its interaction target immediately.
    assert(inventory.get_stack_count() == 1 and inventory.get_stack_at(0).get_quantity() == 1) # Add exactly one canonical weapon to the actual player inventory.
    assert(not first.try_take(inventory) and inventory.get_stack_at(0).get_quantity() == 1) # Reject repeat collection without duplicating equipment.
    assert(second.get_loot_inventory() != null) # Leave the other camp stump's axe independently available.
    assert(equipment.equip_item(&"woodsman_axe") and equipment.get_equipped_definition() == EquipmentCatalog.WOODSMAN_AXE) # Equip the collected axe through the existing real weapon system.
    assert(equipment._equipped_item.primary_use()) # Start the weapon's actual melee swing rather than treating it as decorative clutter.
    var saved: Variant = SaveCodec.encode(LootSession.records) # Serialize both collected and untouched pickup inventories.
    assert(SaveCodec.valid(saved)) # Require existing save encoding to accept persistent weapon pickup records.
    camp.free() # Simulate unloading the original camp scene.
    LootSession.records = SaveCodec.decode(saved) # Restore pickup records through the actual save decoder.
    camp = CampGeometry.new().build(sampler, centre, 0.7, 41) # Rebuild the same camp from stable absolute identity.
    game.add_child(camp) # Activate restored pickup availability.
    first = camp.get_node("ChoppingStump0/Axe") # Resolve the newly created first stump pickup owner.
    second = camp.get_node("ChoppingStump1/Axe") # Resolve the restored untouched second axe.
    assert(not first.is_visible_in_tree() and first.get_loot_inventory() == null and first.get_child_count() == 0) # Keep the taken axe absent without allocating its model or collider again.
    assert(second.get_loot_inventory() != null and camp.has_node("ChoppingStump0")) # Preserve the stump and independently untouched weapon after restoration.
    game.free() # Release controlled equipment, scenery, terrain and interface resources.
    LootSession.records.clear() # Leave no regression pickup stock in the current session.
    print("PASS camp axes use real weapon models, collection feedback, wall occlusion, rebasing, capacity rejection, single collection, usable melee equipment and persistent independent stump removal") # Report verified pickup and weapon behaviour without rendered appearance claims.
    quit() # Finish the bounded regression.

func _aim(player: FirstPersonPlayer, pickup: WeaponPickup) -> void: # Keep a stationary camera aligned with the exposed embedded handle.
    var point: Vector3 = pickup.global_transform * Vector3(0.0, -0.1, 0.0) # Select the visible handle above the chopping stump.
    var head: Node3D = player.get_node("Head") # Resolve the actual first-person camera pivot.
    player.global_position = point + Vector3(0.0, -head.position.y, 2.0) # Place the camera horizontally in front of the exposed weapon.
    player.rotation = Vector3.ZERO # Keep the view facing the ordinary forward direction.
    player._pitch = 0.0 # Align the camera controller with the explicitly horizontal view.
    head.rotation = Vector3.ZERO # Match the active head pivot to the test aiming direction.
    player.get_view_camera().rotation = Vector3.ZERO # Avoid residual camera-local aim rotations.

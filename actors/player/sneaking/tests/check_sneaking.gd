extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")
const PLAYER: PackedScene = preload("res://actors/player/first_person_player.tscn")
func _initialize() -> void: run.call_deferred()
func run() -> void:
    var player: FirstPersonPlayer = PLAYER.instantiate()
    root.add_child(player)
    player.set_physics_process(false)
    var floor_body: StaticBody3D = StaticBody3D.new()
    var floor_shape: CollisionShape3D = CollisionShape3D.new()
    var floor_box: BoxShape3D = BoxShape3D.new()
    floor_box.size = Vector3(10, 0.2, 10)
    floor_shape.shape = floor_box
    floor_body.add_child(floor_shape)
    root.add_child(floor_body)
    floor_body.position.y = -0.1
    await physics_frame
    await physics_frame
    var sneak: PlayerSneaking = player.sneaking
    var crouch: InputEventJoypadButton = InputEventJoypadButton.new()
    crouch.device = 2
    crouch.button_index = JOY_BUTTON_B
    crouch.pressed = true
    player._unhandled_input(crouch)
    sneak.tick(1.0)
    assert(sneak.crouched and sneak.is_sneaking())
    assert(is_equal_approx(player.get_detection_multiplier(), 0.45))
    var capsule: CapsuleShape3D = player.get_collision_shape()
    assert(is_equal_approx(capsule.height, 1.1))
    assert(is_equal_approx(player._collision_shape.position.y - capsule.height * 0.5, 0.0))
    assert(is_equal_approx(player.get_node("Head").position.y, 0.95))
    Input.action_press("StickLeft_East")
    Input.action_press("StickLeft_Click")
    var stamina: float = player._vitals.get_stamina()
    player._apply_horizontal_movement(1.0)
    assert(is_equal_approx(player.velocity.x, PlayerSneaking.SPEED))
    assert(is_equal_approx(player._vitals.get_stamina(), stamina))
    Input.action_release("StickLeft_East")
    Input.action_release("StickLeft_Click")
    player.velocity = Vector3(3, -0.1, 0)
    player.move_and_slide()
    player.stealth._footstep = 0.0
    player.stealth._noise_time = 0.0
    player.stealth.tick(0.1)
    assert(player.stealth.noise_radius == 2.0, "Crouched footsteps were loud")
    sneak.restore_posture(false)
    player.velocity.x = 12.0
    player.stealth._footstep = 0.0
    player.stealth._noise_time = 0.0
    player.stealth.tick(0.1)
    assert(player.stealth.noise_radius == 16.0, "Running did not emit louder noise")
    sneak.restore_posture(true)
    var ceiling: StaticBody3D = StaticBody3D.new()
    var shape: CollisionShape3D = CollisionShape3D.new()
    var box: BoxShape3D = BoxShape3D.new()
    box.size = Vector3(3, 0.2, 3)
    shape.shape = box
    ceiling.add_child(shape)
    root.add_child(ceiling)
    ceiling.position.y = 1.5
    await physics_frame
    await physics_frame
    sneak.toggle()
    sneak.tick(1.0)
    assert(sneak.crouched, "Stood into a ceiling")
    ceiling.queue_free()
    await physics_frame
    await physics_frame
    sneak.tick(1.0)
    assert(not sneak.crouched and is_equal_approx(capsule.height, 1.8))
    sneak.toggle()
    sneak.tick(1.0)
    Input.action_press("EquipmentPrimary")
    sneak.tick(0.1)
    assert(not sneak.is_sneaking() and player.get_detection_multiplier() == 1.0)
    Input.action_release("EquipmentPrimary")
    sneak.tick(3.1)
    assert(sneak.is_sneaking())
    player.set_gameplay_input_enabled(false)
    player._unhandled_input(crouch)
    sneak.tick(1.0)
    assert(sneak.crouched, "Menu cancellation changed posture")
    player.set_gameplay_input_enabled(true)
    player.set_fly_mode_enabled(true)
    sneak.tick(1.0)
    assert(not sneak.crouched and not sneak.is_sneaking())
    floor_body.queue_free()
    player.queue_free()
    await process_frame
    print("PASS sneaking: posture, feet/eye height, ceiling clearance, attack reveal/recovery, incompatible movement")
    quit()

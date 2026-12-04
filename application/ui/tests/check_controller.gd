extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")
const PLAYER: PackedScene = preload("res://actors/player/first_person_player.tscn")

func _initialize() -> void: run.call_deferred()

func run() -> void:
    var button: InputEventJoypadButton = InputEventJoypadButton.new()
    button.device = 2
    button.button_index = JOY_BUTTON_RIGHT_STICK
    button.pressed = true
    assert(button.is_action_pressed("Button_LevelUp"))
    assert(not button.is_action_pressed("Button_R1"))
    var player: FirstPersonPlayer = PLAYER.instantiate()
    root.add_child(player)
    player.set_physics_process(false)
    var axis: InputEventJoypadMotion = InputEventJoypadMotion.new()
    axis.device = 2
    axis.axis = JOY_AXIS_LEFT_X
    axis.axis_value = 0.6
    Input.parse_input_event(axis.duplicate())
    Input.flush_buffered_events()
    player._apply_horizontal_movement(1.0)
    var slow: float = player.velocity.length()
    assert(slow > 0 and slow < player.WALK_SPEED)
    axis.axis_value = 1.0
    Input.parse_input_event(axis.duplicate())
    Input.flush_buffered_events()
    player._apply_horizontal_movement(1.0)
    assert(player.velocity.length() > slow)
    axis.axis_value = 0
    Input.parse_input_event(axis.duplicate())
    Input.flush_buffered_events()
    axis.axis = JOY_AXIS_RIGHT_X
    axis.axis_value = 0.1
    Input.parse_input_event(axis.duplicate())
    Input.flush_buffered_events()
    var yaw: float = player.rotation.y
    player._apply_controller_look(1.0)
    assert(is_equal_approx(yaw, player.rotation.y))
    axis.axis_value = 1.0
    Input.parse_input_event(axis.duplicate())
    Input.flush_buffered_events()
    MenuSettings.look_sensitivity = 0.2
    MenuSettings.controller_sensitivity = 1.0
    player._apply_controller_look(0.1)
    assert(is_equal_approx(yaw - player.rotation.y, 0.26))
    axis.axis_value = 0
    Input.parse_input_event(axis.duplicate())
    Input.flush_buffered_events()
    var ui: PlayerInventoryUi = load("res://application/ui/player_inventory_ui.tscn").instantiate()
    root.add_child(ui)
    ui.initialize(player, player.get_node("PlayerInventory"), player.get_node("PlayerEquipment"))
    ui._set_inventory_open(true)
    assert(root.gui_get_focus_owner() == ui._item_tree)
    var tab: int = ui._category_tabs.current_tab
    button.button_index = JOY_BUTTON_RIGHT_SHOULDER
    ui._unhandled_input(button)
    assert(ui._category_tabs.current_tab == wrapi(tab + 1, 0, ui._category_tabs.tab_count))
    button.button_index = JOY_BUTTON_LEFT_SHOULDER
    ui._unhandled_input(button)
    assert(ui._category_tabs.current_tab == tab)
    button.button_index = JOY_BUTTON_START
    ui._unhandled_input(button)
    assert(not ui.is_open() and player._gameplay_input_enabled)
    ui.queue_free()
    var settings: Control = load("res://application/ui/main_menu/settings_panel.tscn").instantiate()
    root.add_child(settings)
    settings.present()
    assert(settings.get_node("Layout/Scroll/Rows/ControllerSensitivity").value == MenuSettings.controller_sensitivity)
    assert(settings.get_node("Layout/Scroll/Rows/ControllerDeadzone").value == MenuSettings.controller_deadzone)
    await process_frame
    assert(settings.get_combined_minimum_size().y <= 600)
    settings.queue_free()
    player.queue_free()
    await process_frame
    print("PASS controller: device reconnect, dedicated skills, analog walking, drift, independent look, inventory focus/category/close, settings layout")
    quit()

extends CanvasLayer
class_name LootUI
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player"
@onready var _inventory: PlayerInventory = $"../DynamicEntities/Player/PlayerInventory"
var _close_button: Button
var _target: Node3D
var _storage: LootStorage
var _panel: PanelContainer
var _title: Label
var _message: Label
var _prompt: Label
var _lists: Array[ItemList] = []
var _revision: Vector2i = Vector2i(-1,-1)
var _pickup_notice: String = "" # Retain brief collection feedback without opening the loot menu.
var _pickup_notice_until: int = 0 # Expire collection feedback using elapsed real time.
func _ready():
    layer = 30
    _prompt = Label.new()
    _prompt.position = Vector2(25,120)
    add_child(_prompt)
    _panel = PanelContainer.new()
    _panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    _panel.position = Vector2(100,75)
    _panel.size = Vector2(940,550)
    add_child(_panel)
    var column = VBoxContainer.new()
    _panel.add_child(column)
    _title = Label.new()
    column.add_child(_title)
    var columns = HBoxContainer.new()
    column.add_child(columns)
    for side in range(2):
        var group = VBoxContainer.new()
        columns.add_child(group)
        var label = Label.new()
        label.text = "Contents" if side == 0 else "Your inventory"
        group.add_child(label)
        var list = ItemList.new()
        list.custom_minimum_size = Vector2(440,385)
        group.add_child(list)
        _lists.append(list)
        list.item_activated.connect(func(index): _move(side,index,1))
        var buttons = HBoxContainer.new()
        group.add_child(buttons)
        for all in [false,true]:
            var button = Button.new()
            button.text = ("Take" if side == 0 else "Store")+(" stack" if all else " one")
            button.pressed.connect(func():
                var selected = list.get_selected_items()
                if not selected.is_empty(): _move(side,selected[0],-1 if all else 1))
            buttons.add_child(button)
    _message = Label.new()
    column.add_child(_message)
    var close = Button.new()
    _close_button = close
    close.pressed.connect(close_loot)
    column.add_child(close)
    _panel.hide()
    add_to_group(OddityManifest.PROMPT_GROUP)
    refresh_prompts()
func _input(event: InputEvent):
    if event is InputEventKey and event.echo: return
    if _panel.visible and (event.is_action_pressed("Button_L1") or event.is_action_pressed("Button_R1")):
        _lists[0 if event.is_action_pressed("Button_L1") else 1].grab_focus()
        get_viewport().set_input_as_handled()
        return
    if _panel.visible and event.is_action_pressed("Button_A"):
        var focus: Control = get_viewport().gui_get_focus_owner()
        if focus is ItemList and focus in _lists:
            var selected: PackedInt32Array = (focus as ItemList).get_selected_items()
            if not selected.is_empty(): _move(_lists.find(focus), selected[0], 1)
        elif focus is Button: (focus as Button).pressed.emit()
        get_viewport().set_input_as_handled()
        return
    if _panel.visible and (event.is_action_pressed("Button_Start") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("Interact") or event.is_action_pressed("Inventory")):
        close_loot()
        get_viewport().set_input_as_handled()
func _unhandled_input(event: InputEvent):
    if event is InputEventKey and event.echo: return
    if not event.is_action_pressed("Interact") or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: return
    var target = _ray_target()
    if target != null:
        if target is WeaponPickup: # Collect a loose weapon directly through the shared interaction input.
            _collect_weapon(target as WeaponPickup) # Route the targeted loose weapon into direct collection and feedback.
        else: # Keep containers and corpses on their existing search-menu interaction.
            open_loot(target) # Open the ordinary two-sided inventory menu for a searchable container.
        get_viewport().set_input_as_handled()
func _collect_weapon(pickup: WeaponPickup) -> void: # Apply direct collection and feedback through the shared loot interaction owner.
    var title: String = pickup.get_loot_title() # Retain the item title before disabling the collected world target.
    _pickup_notice = "Taken " + title if pickup.try_take(_inventory) else "Cannot Take " + title + ". Check Your Carry Weight." # Report actual collection success or preserved stock after rejection.
    _pickup_notice_until = Time.get_ticks_msec() + 2000 # Retain brief feedback after the weapon disappears.
    if _pickup_notice.begins_with("Taken"): OddityHaptics.pattern([[0.35, 0.3, 0.07], [0.0, 0.0, 0.04], [0.55, 0.2, 0.08]])
    else: OddityHaptics.pattern([[0.4, 0.0, 0.04], [0.0, 0.0, 0.05], [0.4, 0.0, 0.04]])
    _prompt.text = _pickup_notice # Present immediate collection feedback through the existing native control.
    _prompt.show() # Show feedback without opening a container menu.

func _process(_delta):
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        _profile__process(_delta)
        return
    var _profile_token = RuntimeProfiler.begin("ui.loot")
    _profile__process(_delta)
    RuntimeProfiler.end(_profile_token)

func _profile__process(_delta):
    if _panel.visible:
        _panel.position = (get_viewport().get_visible_rect().size-_panel.size)*.5
        if not is_instance_valid(_target) or not _target.is_visible_in_tree() or not _target.can_process() or _target.get_loot_inventory() == null or _player.global_position.distance_to(_target.global_position) > 4.5:
            close_loot()
            return
        _player.set_gameplay_input_enabled(false)
        var revision = Vector2i(_storage.get_revision(),_inventory.get_revision())
        if revision != _revision: _refresh()
        _prompt.hide()
    else:
        var target = _ray_target() if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _player.is_physics_processing() else null
        var notice_active: bool = Time.get_ticks_msec() < _pickup_notice_until # Resolve brief direct-pickup feedback without timers or extra nodes.
        _prompt.visible = target != null or notice_active # Keep a successful pickup confirmation visible after collection.
        if notice_active: # Prioritize collection feedback until its short expiry.
            _prompt.text = _pickup_notice # Display the last pickup result through the existing prompt control.
        elif target is WeaponPickup: # Distinguish loose weapons from containers in interaction wording.
            _prompt.text = OddityManifest.interact_prompt("Take " + target.get_loot_title()) # Describe the direct collection action for the existing interaction binding.
        elif target != null: # Retain the ordinary container interaction prompt.
            _prompt.text = OddityManifest.interact_prompt("Search " + target.get_loot_title()) # Describe the unchanged container search action.
func _ray_target() -> Node3D:
    if not _player.is_physics_processing(): return null
    var camera = _player.get_view_camera()
    var start = camera.global_position
    var query = PhysicsRayQueryParameters3D.create(start,start-camera.global_basis.z*3.0)
    query.exclude = [_player.get_rid()]
    query.collide_with_areas = true
    var hit = camera.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty(): return null
    var node = hit.collider
    for i in range(5):
        if node == null: return null
        if node.has_method("get_loot_inventory"):
            if node.is_visible_in_tree() and node.can_process() and node.get_loot_inventory() != null: return node
            return null
        if node.has_meta("loot_target") and is_instance_valid(node.get_meta("loot_target")):
            return node.get_meta("loot_target")
        node = node.get_parent()
    return null
func open_loot(target: Node3D):
    var storage = target.get_loot_inventory()
    if storage == null: return
    _target = target
    _storage = storage
    _panel.show()
    _message.text = _controls_hint()
    _player.set_gameplay_input_enabled(false)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if target.has_method("set_loot_open"): target.set_loot_open(true)
    if target is LootChest: OddityHaptics.pattern([[0.3, 0.15, 0.08], [0.08, 0.2, 0.12], [0.35, 0.55, 0.09]]) # Creaking lid and its stop.
    else: OddityHaptics.pulse(0.25, 0.3, 0.09)
    _refresh()
    _lists[0].grab_focus()
func close_loot():
    if not _panel.visible: return
    if is_instance_valid(_target) and _target.has_method("set_loot_open"): _target.set_loot_open(false)
    _panel.hide()
    _target = null
    _storage = null
    _player.set_gameplay_input_enabled(true)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _refresh():
    _title.text = _target.get_loot_title()+"   ·   Carrying %.1f / %.1f kg"%[_inventory.get_total_weight(),_inventory.get_maximum_weight()]
    for side in range(2):
        var list = _lists[side]
        var selected = list.get_selected_items()
        var selected_id = list.get_item_metadata(selected[0]) if not selected.is_empty() else null
        list.clear()
        var inventory: Object = _storage if side == 0 else _inventory
        for i in range(inventory.get_stack_count()):
            var stack: InventoryStack = inventory.get_stack_at(i)
            list.add_item("%s ×%d   (%.2f kg each)"%[stack.get_display_name(),stack.get_quantity(),stack.get_unit_weight()])
            list.set_item_metadata(i,stack.get_item_id())
            list.set_item_tooltip(i, SpellCatalogue.description(stack.get_item_id()) if not SpellCatalogue.spell_from_tome(stack.get_item_id()).is_empty() else FantasyItemCatalogue.get_description(stack.get_item_id())) # Show the same item descriptions while searching containers or NPC belongings.
            if stack.get_item_id() == selected_id: list.select(i)
        if list.get_selected_items().is_empty() and list.item_count > 0: list.select(0)
    _revision = Vector2i(_storage.get_revision(),_inventory.get_revision())
func _move(side: int,index: int,amount: int):
    if not is_instance_valid(_target) or not _target.can_process() or _target.get_loot_inventory() == null:
        close_loot()
        return
    if not _panel.visible or index < 0 or index >= _lists[side].item_count: return
    var id: StringName = _lists[side].get_item_metadata(index)
    var source: Object = _storage if side == 0 else _inventory
    var destination: Object = _inventory if side == 0 else _storage
    var moved_stack: InventoryStack = source.get_stack_at(index)
    var quantity = amount
    if amount == -1:
        quantity = 0
        for i in range(source.get_stack_count()):
            if source.get_stack_at(i).get_item_id() == id: quantity = source.get_stack_at(i).get_quantity()
    var moved := LootStorage.transfer(source,destination,id,quantity)
    if moved and side == 0:
        var player_vitals = _player.get_node_or_null("PlayerVitals")
        if player_vitals != null and moved_stack != null and moved_stack.get_unit_weight() >= 1.0:
            player_vitals.add_experience(minf(15.0, moved_stack.get_unit_weight() * 2.0))
    _message.text = "Items moved." if moved else "Cannot move that quantity. Check your carrying capacity."
    if moved: OddityHaptics.pulse(0.3, 0.1 if amount == 1 else 0.3, 0.05 if amount == 1 else 0.09)
    else: OddityHaptics.pattern([[0.4, 0.0, 0.04], [0.0, 0.0, 0.05], [0.4, 0.0, 0.04]])
    _refresh()
func _controls_hint() -> String:
    return OddityManifest.prompt("A: Move one · LB / RB: Contents / Inventory · Buttons: Move stack · B: Close", "Space / Double-click: Move one · R / Q: Contents / Inventory · Buttons: Move stack · Esc / E: Close")
func refresh_prompts() -> void:
    _close_button.text = OddityManifest.prompt("Close [B]", "Close [Esc / E]")
    if _panel.visible: _message.text = _controls_hint()

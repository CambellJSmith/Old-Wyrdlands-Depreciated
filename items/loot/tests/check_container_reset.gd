extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")

class Clock extends DayNightCycle:
    func _init() -> void:
        var environment: WorldEnvironment = WorldEnvironment.new()
        environment.name = "WorldEnvironment"
        add_child(environment)
        for title: String in ["Sun", "Moon"]:
            var light: DirectionalLight3D = DirectionalLight3D.new()
            light.name = title
            add_child(light)
    func tick_seconds(seconds: float) -> void: super._process(seconds)
    func _ready() -> void: add_to_group(GROUP_NAME)
    func _process(_delta: float) -> void: pass
    func _update_celestial_lights() -> void: pass

func _initialize() -> void: run.call_deferred()

func empty(storage: LootStorage) -> void:
    while storage.get_stack_count() > 0:
        var stack: InventoryStack = storage.get_stack_at(0)
        storage.remove_item(stack.get_item_id(), stack.get_quantity())

func chest(holder: Node3D, key: String, seed_value: int) -> LootChest:
    var result: LootChest = LootChest.new()
    result.loot_key = key
    result.seed_value = seed_value
    holder.add_child(result)
    return result

func run() -> void:
    LootSession.records.clear()
    var holder: Node3D = Node3D.new()
    root.add_child(holder)
    var clock: Clock = Clock.new()
    holder.add_child(clock)
    clock.set_speed_multiplier(2.0)
    clock.tick_seconds(DayNightCycle.DEFAULT_FULL_DAY_SECONDS * 0.5)
    assert(is_equal_approx(clock.get_elapsed_world_hours(), 24.0))
    clock.set_speed_multiplier(0.0)
    clock.tick_seconds(DayNightCycle.DEFAULT_FULL_DAY_SECONDS)
    assert(is_equal_approx(clock.get_elapsed_world_hours(), 24.0))
    clock.set_speed_multiplier(1.0)
    clock.restore_elapsed_world_hours(0.0)
    clock.set_time_of_day_hours(23.0)
    var first: LootChest = chest(holder, "camp:reset-first", 302)
    var storage: LootStorage = first.get_loot_inventory()
    var initial: Variant = SaveCodec.encode(storage)
    first.set_loot_open(true)
    empty(storage)
    first.set_loot_open(false)
    clock.advance_hours(23.999)
    assert(first.get_loot_inventory().get_stack_count() == 0)
    assert(storage.try_add_item(&"test_deposit", "Deposited Item", 0.1, 1))
    clock.advance_hours(0.001)
    assert(first.get_loot_inventory() == storage)
    assert(SaveCodec.encode(storage) == initial, "Exactly 24 hours must restore seeded contents")
    assert(is_equal_approx(clock.get_time_of_day_hours(), 23.0))
    first.set_loot_open(true)
    empty(storage)
    clock.advance_hours(48.0)
    assert(first.get_loot_inventory().get_stack_count() == 0, "Never refill an open container")
    first.set_loot_open(false)
    clock.advance_hours(23.0)
    first.set_loot_open(true)
    first.set_loot_open(false)
    clock.advance_hours(23.0)
    assert(first.get_loot_inventory().get_stack_count() == 0, "Opening an empty chest must restart its timer")
    clock.advance_hours(1.0)
    assert(SaveCodec.encode(first.get_loot_inventory()) == initial)
    empty(storage)
    var record: Dictionary = LootSession.records[first.loot_key]
    var encoded: Variant = SaveCodec.encode(record)
    first.free()
    clock.advance_hours(23.0)
    LootSession.records["camp:reset-first"] = SaveCodec.decode(JSON.parse_string(JSON.stringify(encoded)))
    first = chest(holder, "camp:reset-first", 302)
    assert(first.get_loot_inventory().get_stack_count() == 0)
    clock.advance_hours(1.0)
    assert(SaveCodec.encode(first.get_loot_inventory()) == initial, "Unloaded/saved containers still age")
    var second: LootChest = chest(holder, "house:reset-second", 401)
    var second_storage: LootStorage = second.get_loot_inventory()
    empty(second_storage)
    clock.advance_hours(12.0)
    second.set_loot_open(true)
    second.set_loot_open(false)
    clock.advance_hours(12.0)
    assert(second.get_loot_inventory().get_stack_count() == 0)
    clock.advance_hours(12.0)
    assert(second.get_loot_inventory().get_stack_count() > 0)
    # Legacy records preserve player changes for a full new day after adoption.
    var legacy: Dictionary = LootSession.get_record("legacy-container", 500)
    empty(legacy.inventory)
    var old: LootChest = chest(holder, "legacy-container", 500)
    assert(old.get_loot_inventory().get_stack_count() == 0)
    clock.advance_hours(24.0)
    assert(old.get_loot_inventory().get_stack_count() > 0)
    # Cosmetic clock changes must not age containers or rewind elapsed time.
    var elapsed: float = clock.get_elapsed_world_hours()
    clock.set_time_of_day_hours(4.0)
    assert(clock.get_elapsed_world_hours() == elapsed)
    var restored_clock: Clock = Clock.new()
    restored_clock.restore_elapsed_world_hours(elapsed)
    assert(restored_clock.get_elapsed_world_hours() == elapsed)
    restored_clock.free()
    holder.free()
    LootSession.records.clear()
    assert(await check_game_save_and_wait())
    print("PASS container reset: exact 24-hour boundary, midnight, open protection, repeat visits, independent timers, seeded refill, storage identity, streaming, legacy grace, waiting and disk save/load")
    quit()

func check_game_save_and_wait() -> bool:
    var game: Node3D = GAME.instantiate()
    var save: SaveSystem = game.get_node("SaveSystem")
    save.folder = "user://container-reset-test-" + str(Time.get_ticks_usec())
    root.add_child(game)
    while not save.ready_to_save: await physics_frame
    var clock: DayNightCycle = get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle
    clock.set_speed_multiplier(0.0)
    var owner: LootChest = chest(game, "castle:disk-reset", 601)
    var initial: Variant = SaveCodec.encode(owner.get_loot_inventory())
    owner.set_loot_open(true)
    empty(owner.get_loot_inventory())
    owner.set_loot_open(false)
    clock.advance_hours(12.0)
    assert(save.save_slot("quick"))
    var disk: Dictionary = SaveFileJob.read_file(save.folder.path_join("quick.json"))
    assert(not disk.is_empty() and is_equal_approx(float(disk.world_hours), clock.get_elapsed_world_hours()))
    var identity: String = owner.loot_key
    var folder: String = save.folder
    game.free()
    SaveSystem.requested_load = "quick"
    game = GAME.instantiate()
    save = game.get_node("SaveSystem")
    save.folder = folder
    root.add_child(game)
    while not save.ready_to_save: await physics_frame
    clock = get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle
    clock.set_speed_multiplier(0.0)
    assert(is_equal_approx(clock.get_elapsed_world_hours(), float(disk.world_hours)))
    owner = chest(game, identity, 601)
    assert(owner.get_loot_inventory().get_stack_count() == 0)
    var menu: WaitMenu = game.get_node("WaitMenu")
    menu._cycle = clock
    menu._is_open = true
    menu._hours_slider.value = 12
    menu._confirm_wait()
    assert(SaveCodec.encode(owner.get_loot_inventory()) == initial)
    var invalid: Dictionary = disk.duplicate(true)
    invalid.world_hours = -1.0
    assert(not SaveFileJob.valid_state(invalid))
    invalid.world_hours = "broken"
    assert(not SaveFileJob.valid_state(invalid))
    invalid.erase("world_hours")
    assert(SaveFileJob.valid_state(invalid), "Older saves remain compatible")
    game.free()
    return true

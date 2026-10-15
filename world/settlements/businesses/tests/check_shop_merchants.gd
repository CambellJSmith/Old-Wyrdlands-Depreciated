extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")

func _initialize() -> void: run.call_deferred()

func count(storage: Object, id: StringName) -> int:
    var stack: InventoryStack = RadiantOfferService.find_item(storage, id)
    return stack.get_quantity() if stack != null else 0

func run() -> void:
    var game: Node3D = GAME.instantiate()
    var save: SaveSystem = game.get_node("SaveSystem")
    save.folder = "user://shop-test-" + str(Time.get_ticks_usec())
    root.add_child(game)
    while not save.ready_to_save: await physics_frame
    var player: FirstPersonPlayer = game.get_node("DynamicEntities/Player")
    var inventory: PlayerInventory = player.get_node("PlayerInventory")
    var space: Node3D = Node3D.new()
    space.position = Vector3(12000, 100, 0)
    game.add_child(space)
    var interaction: DialogueInteraction = game.get_node("Dialogue Interaction")
    var menu: DialogueMenu = interaction.get_node("Menu")
    for index: int in range(SettlementBusinesses.KINDS.size()):
        var kind: String = SettlementBusinesses.KINDS[index]
        var npc: Villager = Villager.new()
        var route: Array[Vector2] = [Vector2.ZERO, Vector2(0, 3)]
        npc.configure_space(space, {"model":0, "role":"city_peasant", "seed":720000 + index, "route":route})
        space.add_child(npc)
        npc.set_physics_process(false)
        npc.home_definition = {"business":kind}
        assert(ShopService.can_offer(npc))
        assert(not npc.can_adventure_with_player(player))
        ShopService.prepare(npc)
        var record: Dictionary = npc.get_social_record()
        for row: Array in ShopCatalogue.rows(kind):
            var id: StringName = StringName(row[0])
            assert(RadiantItemCatalogue.item(id) != null)
            var quote: Dictionary = ShopService.quote(npc, id)
            assert(not quote.is_empty() and quote.price == int(row[1]))
            var before: int = count(record.inventory, id)
            var poor: PlayerInventory = PlayerInventory.new()
            var vitals: PlayerVitals = PlayerVitals.new()
            poor.initialize(vitals)
            assert(not ShopService.buy(npc, poor, quote).success)
            assert(count(record.inventory, id) == before and poor.get_stack_count() == 0)
            if kind == "blacksmith":
                var price: int = int(row[1])
                assert(poor.try_add_item(&"coins", "Coins", 0.01, price))
                assert(poor.try_add_item(&"test_ballast", "Ballast", 100.0 - price * 0.01, 1))
                var revision: int = poor.get_revision()
                assert(not ShopService.buy(npc, poor, quote).success)
                assert(poor.get_revision() == revision and count(record.inventory, id) == before)
            poor.free()
            vitals.free()
            assert(inventory.try_add_item(&"coins", "Coins", 0.01, 100))
            var coins: int = count(inventory, &"coins")
            var till: int = count(record.inventory, &"coins")
            var owned: int = count(inventory, id)
            assert(ShopService.buy(npc, inventory, quote).success)
            assert(count(inventory, &"coins") == coins - int(row[1]))
            assert(count(record.inventory, &"coins") == till + int(row[1]))
            assert(count(inventory, id) == owned + 1 and count(record.inventory, id) == before - 1)
            var encoded: Variant = SaveCodec.encode(record)
            assert(SaveCodec.valid(encoded))
            var restored: Dictionary = SaveCodec.decode(JSON.parse_string(JSON.stringify(encoded)))
            npc._loot_record = restored
            LootSession.records[String(restored.npc_id)] = restored
            ShopService.prepare(npc)
            assert(count(restored.inventory, id) == before - 1, "Reloading must not restock sold items")
            restored.inventory.remove_item(id, before - 1)
            assert(not ShopService.buy(npc, inventory, quote).success)
            assert(not ShopService.choices(npc).has(ShopService.ITEM_PREFIX + String(id)))
            record = restored
        # Exercise the native browse, confirmation, decline and buy buttons on fresh stock.
        npc._loot_record.erase("shop_stock_initialized")
        ShopService.prepare(npc)
        player.global_position = npc.global_position + Vector3(0.5, 0, 0)
        interaction._speaker = npc
        interaction._context = {"species":"human"}
        assert(interaction._choices_for().has(ShopService.TOPIC))
        interaction._speak(ShopService.TOPIC)
        assert(interaction._shopping and menu._topics.visible)
        var first: String = ShopService.ITEM_PREFIX + String(ShopCatalogue.rows(kind)[0][0])
        interaction._speak(first)
        assert(menu._encounter.visible and menu._accept.text.contains("Coins"))
        menu._decline.pressed.emit()
        assert(interaction._shop_quote.is_empty() and menu._topics.visible)
        interaction._speak(first)
        var coins: int = count(inventory, &"coins")
        menu._accept.pressed.emit()
        assert(interaction._shop_quote.is_empty() and menu._topics.visible)
        assert(count(inventory, &"coins") < coins)
        menu._accept.pressed.emit()
        var after: int = count(inventory, &"coins")
        assert(after == coins - int(ShopCatalogue.rows(kind)[0][1]), "A stale accept must not buy twice")
        interaction._speak(ShopService.BACK)
        assert(not interaction._shopping and menu._choices.has(ShopService.TOPIC))
        interaction.close_dialogue()
        var identity: String = String(npc.get_social_record().npc_id)
        LootSession.records[identity] = npc.get_social_record()
        assert(save.save_slot("quick"))
        var disk: Dictionary = SaveFileJob.read_file(save.folder.path_join("quick.json"))
        assert(not disk.is_empty())
        var saved_record: Dictionary = disk.loot[identity]
        assert(saved_record.shop_stock_initialized)
        var first_id: StringName = StringName(ShopCatalogue.rows(kind)[0][0])
        assert(count(saved_record.inventory, first_id) == count(npc.get_social_record().inventory, first_id))
        assert(count(saved_record.inventory, &"coins") == count(npc.get_social_record().inventory, &"coins"))
        var recipe: HouseRecipe = HouseRecipe.new()
        recipe.business = kind
        recipe.layout = HouseRecipe.Layout.COTTAGE
        recipe.floors = 1
        recipe.width = 7
        recipe.depth = 9
        var exterior: Node3D = HouseGeometry.new().build(recipe)
        exterior.name = "MerchantHome%d" % index
        space.add_child(exterior)
        npc.adventure.configure(npc, npc.get_social_record())
        npc.get_social_record()[NpcAdventureCompanion.RECORD_KEY] = true
        npc.set_household_home(NpcHouseholdIdentity.from_exterior(exterior))
        assert(not npc.is_adventuring_with_player(), "Old recruited shopkeepers must return to their shops")
        assert(npc.home_routine.is_inside())
        var room: Node3D = HouseInteriorBuilder.build(exterior.get_meta("house_parameters"))
        room.position = Vector3(14000, 100, 0)
        game.add_child(room)
        var observer: HouseholdInteriorResidents = HouseholdInteriorResidents.new()
        room.add_child(observer)
        observer.initialize(room, String(npc.home_definition.key))
        assert(npc.home_routine.is_materialized() and ShopService.can_offer(npc))
        var clock: DayNightCycle = get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle
        for hour: float in [0.0, 7.0, 12.0, 18.0, 23.0]:
            clock.set_time_of_day_hours(hour)
            npc.home_routine.tick(0.6, false)
            assert(npc.home_routine.is_inside() and npc.home_routine.is_materialized())
        observer.release_residents()
        assert(npc.home_routine.is_inside())
        room.free()
        exterior.free()
        npc.free()
    game.free()
    print("PASS shop merchants: all ten catalogues, coin/item transfers, insufficient funds/carrying space, sold-out stock, disk save round trip, no restock, indoor presence at all hours, old-party migration, recruitment exclusion and native browse/confirm/decline/repeat purchase flow")
    quit()

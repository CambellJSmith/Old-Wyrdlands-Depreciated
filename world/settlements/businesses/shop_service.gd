extends RefCounted
class_name ShopService

const TOPIC: String = "browse_shop"
const ITEM_PREFIX: String = "shop_item:"
const BACK: String = "shop_back"

static func kind(npc: Villager) -> String:
    return String(npc.home_definition.get("business", "")) if is_instance_valid(npc) else ""

static func can_offer(npc: Villager) -> bool:
    return is_instance_valid(npc) and npc.can_talk() and ShopCatalogue.GOODS.has(kind(npc))

static func prepare(npc: Villager) -> void:
    if not can_offer(npc): return
    var record: Dictionary = npc.get_social_record()
    if record.get("shop_stock_initialized", false): return
    var storage: LootStorage = record.inventory
    for row: Array in ShopCatalogue.rows(kind(npc)):
        var item: InventoryStack = RadiantItemCatalogue.item(StringName(row[0]))
        if item == null: continue
        var held: InventoryStack = RadiantOfferService.find_item(storage, item.get_item_id())
        var needed: int = maxi(0, int(row[2]) - (held.get_quantity() if held != null else 0))
        if needed > 0:
            storage.try_add_item(item.get_item_id(), item.get_display_name(), item.get_unit_weight(), needed, item.get_category())
    record["shop_stock_initialized"] = true

static func choices(npc: Villager) -> Dictionary:
    var result: Dictionary = {}
    if not can_offer(npc): return result
    prepare(npc)
    for row: Array in ShopCatalogue.rows(kind(npc)):
        var id: StringName = StringName(row[0])
        var held: InventoryStack = RadiantOfferService.find_item(npc.get_social_record().inventory, id)
        if held != null and held.get_quantity() > 0:
            result[ITEM_PREFIX + String(id)] = "%s — %d Coins (%d Left)" % [held.get_display_name(), int(row[1]), held.get_quantity()]
    result[BACK] = "Back To Conversation"
    return result

static func quote(npc: Villager, id: StringName) -> Dictionary:
    if not can_offer(npc): return {}
    prepare(npc)
    var price: int = ShopCatalogue.price(kind(npc), id)
    var item: InventoryStack = RadiantOfferService.find_item(npc.get_social_record().inventory, id)
    if price <= 0 or item == null or item.get_quantity() < 1: return {}
    return {"id":String(id), "price":price, "opening":"Buy 1 × %s for %d Coins?" % [item.get_display_name(), price], "accept":"Buy For %d Coins" % price, "decline":"Back To Wares"}

static func buy(npc: Villager, inventory: PlayerInventory, terms: Dictionary) -> Dictionary:
    if not can_offer(npc) or inventory == null: return {"success":false, "message":"This Shop Is Unavailable."}
    var id: StringName = StringName(terms.get("id", ""))
    var price: int = ShopCatalogue.price(kind(npc), id)
    if price <= 0 or price != int(terms.get("price", 0)): return {"success":false, "message":"Please Ask For A Current Price."}
    var storage: LootStorage = npc.get_social_record().inventory
    var item: InventoryStack = RadiantOfferService.find_item(storage, id)
    if item == null or item.get_quantity() < 1: return {"success":false, "message":"That Item Has Sold Out."}
    var coins: InventoryStack = RadiantOfferService.find_item(inventory, &"coins")
    if coins == null or coins.get_quantity() < price: return {"success":false, "message":"You Need %d Coins." % price}
    var till: InventoryStack = RadiantOfferService.find_item(storage, &"coins")
    if till != null and (not is_equal_approx(till.get_unit_weight(), coins.get_unit_weight()) or till.get_category() != coins.get_category()):
        return {"success":false, "message":"I Cannot Accept These Coins."}
    if not inventory.try_exchange_items(&"coins", price, item, 1):
        return {"success":false, "message":"There Is Not Enough Space In Your Inventory."}
    storage.try_add_item(&"coins", coins.get_display_name(), coins.get_unit_weight(), price, coins.get_category())
    storage.remove_item(id, 1)
    return {"success":true, "message":"Thank You. Your Purchase Is In Your Inventory."}

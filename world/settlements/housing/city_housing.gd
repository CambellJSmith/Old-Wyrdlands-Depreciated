extends RefCounted
class_name CityHousing

const TOPIC: String = "buy_city_house"
const PRICE: int = 10000
const AFFECTION: float = 150.0
const HOUSE_NAME: String = "CityHouse_PlayerHome"
const PERMISSION: String = "city_housing_permission"
const OWNED: String = "city_house_owned"

class Permission extends Node:
    var king: Villager
    func _ready() -> void:
        king = get_parent() as Villager
        king.affection.changed.connect(_changed)
        _changed(king.get_affection(), king.get_affection())
    func _changed(_previous: float, current: float) -> void:
        if current >= CityHousing.AFFECTION: king.get_social_record()[CityHousing.PERMISSION] = true

static func king_key(seed_value: int) -> String:
    return "npc:city_king:11:%d" % (seed_value + 900001)

static func record(city: CitySpace) -> Dictionary:
    return LootSession.get_record(king_key(int(city.definition.seed)), int(city.definition.seed) + 900001, true)

static func build(city: CitySpace) -> Node3D:
    var recipe: HouseRecipe = HouseRecipe.new()
    recipe.seed_value = posmod(hash("city-player-home:%d" % int(city.definition.seed)), 2147483647)
    recipe.layout = HouseRecipe.Layout.COTTAGE
    recipe.width = 8.0
    recipe.depth = 10.0
    recipe.floors = 2
    recipe.wall_style = HouseRecipe.WallStyle.TIMBER_FRAME
    recipe.roof_style = HouseRecipe.RoofStyle.SLATE
    var house: Node3D = HouseGeometry.new().build(recipe)
    house.name = HOUSE_NAME
    house.position = Vector3(36, 0, -60)
    house.rotation.y = PI
    house.set_meta("city_property_seed", int(city.definition.seed))
    city.add_child(house)
    city.obstacles.append(Rect2(30, -67, 12, 16))
    CityGeometry.box(city, Vector3(1.4, 0.08, 6), Vector3(36, 0.04, -51), Color("797161"), false)
    var sign: Label3D = Label3D.new()
    sign.name = "Property Sign"
    sign.position = Vector3(0, 2.5, -5.2)
    sign.rotation.y = PI
    sign.font_size = 40
    sign.pixel_size = 0.004
    house.add_child(sign)
    update(city)
    return house

static func update(city: CitySpace) -> void:
    var house: Node3D = city.get_node_or_null(HOUSE_NAME)
    if house == null: return
    var owned: bool = bool(record(city).get(OWNED, false))
    house.set_meta("player_owned", owned)
    house.set_meta("building_title", "Your City Home" if owned else "House For Sale")
    (house.get_node("Property Sign") as Label3D).text = "YOUR HOME" if owned else "FOR SALE — 10,000 COINS"

static func locked(house: Node3D) -> bool:
    return house.has_meta("city_property_seed") and not bool(house.get_meta("player_owned", false))

static func eligible(king: Villager, city: CitySpace) -> bool:
    return is_instance_valid(king) and is_instance_valid(city) and city.has_node(HOUSE_NAME) and king.role == "city_king" and king.model_index == 11 and String(king.get_social_record().get("npc_id", "")) == king_key(int(city.definition.seed))

static func prepare(king: Villager, city: CitySpace) -> Dictionary:
    if not eligible(king, city): return {}
    var state: Dictionary = king.get_social_record()
    if king.get_affection() >= AFFECTION: state[PERMISSION] = true
    if bool(state.get(OWNED, false)): return {"message":"The House Is Already Yours. May It Be A Comfortable Home."}
    if not bool(state.get(PERMISSION, false)): return {"message":"I Must Know You Better Before I Permit You To Buy A Home In My City."}
    return {"price":PRICE, "city":int(city.definition.seed), "opening":"You Have Earned My Trust. You May Buy The Vacant Timber-Framed House Beside The Castle For 10,000 Coins. It Will Be Yours Permanently.", "accept":"Buy House For 10,000 Coins", "decline":"Not Yet"}

static func buy(king: Villager, city: CitySpace, inventory: PlayerInventory, quote: Dictionary) -> Dictionary:
    if inventory == null or not eligible(king, city) or not king.can_talk(): return {"success":false, "message":"The King Is Unavailable."}
    var state: Dictionary = king.get_social_record()
    if not bool(state.get(PERMISSION, false)) or bool(state.get(OWNED, false)): return {"success":false, "message":"This Purchase Is Not Available."}
    if int(quote.get("price", 0)) != PRICE or int(quote.get("city", -1)) != int(city.definition.seed): return {"success":false, "message":"Ask The King For A Current Offer."}
    var coins: InventoryStack = RadiantOfferService.find_item(inventory, &"coins")
    if coins == null or coins.get_quantity() < PRICE: return {"success":false, "message":"You Need 10,000 Coins To Buy This House."}
    var storage: LootStorage = state.inventory
    var held: InventoryStack = RadiantOfferService.find_item(storage, &"coins")
    if held != null and (not is_equal_approx(held.get_unit_weight(), coins.get_unit_weight()) or held.get_category() != coins.get_category()):
        return {"success":false, "message":"These Coins Cannot Be Accepted."}
    if not inventory.try_exchange_items(&"coins", PRICE, null, 0): return {"success":false, "message":"The Payment Could Not Be Completed."}
    storage.try_add_item(&"coins", coins.get_display_name(), coins.get_unit_weight(), PRICE, coins.get_category())
    state[OWNED] = true
    update(city)
    return {"success":true, "message":"The House Is Yours. You Are Welcome To Make Your Home In This City."}

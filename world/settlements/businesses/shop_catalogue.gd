extends RefCounted
class_name ShopCatalogue

# Item ID, coin price per item and initial stock. Reuse canonical inventory goods.
const GOODS: Dictionary = {
    "general_store": [["hemp_rope", 12, 5], ["oil_lantern", 15, 4], ["soap_bar", 3, 8]],
    "bakery": [["bread", 2, 12], ["honey_cake", 4, 8], ["meat_pie", 6, 6]],
    "blacksmith": [["small_hammer", 12, 5], ["iron_chisel", 8, 6], ["whetstone", 5, 8]],
    "clothier": [["linen_shirt", 9, 6], ["felt_hat", 7, 5], ["wool_scarf", 5, 8]],
    "cobbler": [["sewing_awl", 8, 6], ["waxed_thread", 3, 10], ["leather_tool_roll", 9, 5]],
    "apothecary": [["basil_leaves", 3, 8], ["empty_glass_bottle", 4, 8], ["soap_bar", 3, 8]],
    "inn": [["meat_pie", 6, 8], ["goat_cheese", 4, 8], ["mulled_cider", 5, 8]],
    "carpenter": [["wooden_mallet", 10, 5], ["wooden_bowl", 4, 8], ["tent_pegs", 4, 8]],
    "bookseller": [["merchant_account_book", 12, 4], ["farmers_almanac", 10, 4], ["book_of_hearth_tales", 12, 4]],
    "pottery": [["clay_mug", 4, 8], ["clay_flask", 5, 8], ["clay_lump", 2, 10]]
}

static func rows(kind: String) -> Array:
    return GOODS.get(kind, [])

static func price(kind: String, id: StringName) -> int:
    for row: Array in rows(kind):
        if StringName(row[0]) == id: return int(row[1])
    return 0

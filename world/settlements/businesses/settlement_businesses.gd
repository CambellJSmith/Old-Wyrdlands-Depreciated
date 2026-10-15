extends RefCounted
class_name SettlementBusinesses

const KINDS: Array[String] = ["general_store", "bakery", "blacksmith", "clothier", "cobbler", "apothecary", "inn", "carpenter", "bookseller", "pottery"]
const TITLES: Array[String] = ["Lantern General Store", "Hearth & Crust Bakery", "Ironbloom Blacksmith", "Golden Thread Clothier", "Wayfarer's Cobbler", "Greenleaf Apothecary", "Fox & Fir Inn", "Oak & Peg Carpenter", "Ink & Quill Bookseller", "Red Clay Pottery"]
const COLOURS: Array[Color] = [Color("7b8252"), Color("b78b47"), Color("675c55"), Color("85568c"), Color("936748"), Color("59815e"), Color("984c43"), Color("9a7646"), Color("526d8b"), Color("b57554")]

static func title(kind: String) -> String:
    var index: int = KINDS.find(kind)
    return TITLES[index] if index >= 0 else "House"

static func occupation(kind: String) -> String:
    var index: int = KINDS.find(kind)
    var jobs: Array[String] = ["shopkeeper", "baker", "blacksmith", "clothier", "cobbler", "apothecary", "innkeeper", "carpenter", "bookseller", "potter"]
    return jobs[index] if index >= 0 else ""

static func colour(kind: String) -> Color:
    var index: int = KINDS.find(kind)
    return COLOURS[index] if index >= 0 else Color("80745b")

static func eligible(recipe: HouseRecipe) -> bool:
    return recipe.layout not in [HouseRecipe.Layout.CROSS, HouseRecipe.Layout.WIZARD_TOWER]

static func assign_town(houses: Array[Dictionary], seed_value: int) -> void:
    var assigned: int = 0
    var maximum: int = maxi(2, houses.size() / 3)
    var offset: int = posmod(seed_value, KINDS.size())
    for source: Dictionary in houses:
        var recipe: HouseRecipe = source.recipe
        if not eligible(recipe): continue
        recipe.business = KINDS[(offset + assigned) % KINDS.size()]
        assigned += 1
        if assigned >= maximum: break # Keep the majority of each town residential.

static func assign_city(recipe: HouseRecipe, assigned: int) -> bool:
    if assigned >= KINDS.size() or not eligible(recipe): return false
    recipe.business = KINDS[assigned]
    return true

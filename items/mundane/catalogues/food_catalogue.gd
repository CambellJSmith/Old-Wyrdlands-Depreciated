extends RefCounted # Keep authored food metadata separate from runtime loot generation.
class_name FantasyFoodCatalogue # Supply one focused family of fantasy inventory goods.

const CATEGORY: int = InventoryCategory.Type.INGREDIENTS # Reuse the stable inventory tab classification.
const MAXIMUM_QUANTITY: int = 3 # Bound the quantity contributed by one random loot roll.
const ROWS: Array[Array] = [ # Store stable identity, title, weight, description and relative loot frequency.
    ["red_apple", "Red Apple", 0.18, "A crisp orchard apple with a waxy red skin.", 4], # Describe one authored inventory item for this family.
    ["green_pear", "Green Pear", 0.2, "A firm pear picked before the autumn rains.", 4], # Describe one authored inventory item for this family.
    ["wild_plum", "Wild Plum", 0.04, "A tart purple plum gathered from a hedgerow.", 4], # Describe one authored inventory item for this family.
    ["dried_apricots", "Dried Apricots", 0.1, "Sweet apricot halves dried on woven reed trays.", 4], # Describe one authored inventory item for this family.
    ["dried_figs", "Dried Figs", 0.12, "A handful of chewy figs tied in a paper pouch.", 4], # Describe one authored inventory item for this family.
    ["blackberries", "Blackberries", 0.08, "Dark berries that stain fingers and cloth alike.", 4], # Describe one authored inventory item for this family.
    ["roasted_chestnuts", "Roasted Chestnuts", 0.15, "Chestnuts roasted until their shells split open.", 4], # Describe one authored inventory item for this family.
    ["honeycomb", "Honeycomb", 0.16, "Golden honey still sealed inside fragrant beeswax.", 4], # Describe one authored inventory item for this family.
    ["goat_cheese", "Goat Cheese", 0.3, "A crumbly cheese wrapped in a clean vine leaf.", 4], # Describe one authored inventory item for this family.
    ["hard_cheese", "Hard Cheese", 0.4, "A wedge of aged cheese with a tough edible rind.", 4], # Describe one authored inventory item for this family.
    ["salted_butter", "Salted Butter", 0.2, "A small crock of butter preserved with sea salt.", 4], # Describe one authored inventory item for this family.
    ["smoked_sausage", "Smoked Sausage", 0.25, "A peppery sausage cured over a slow wood fire.", 4], # Describe one authored inventory item for this family.
    ["dried_venison", "Dried Venison", 0.18, "Thin strips of salted deer meat for long journeys.", 4], # Describe one authored inventory item for this family.
    ["smoked_trout", "Smoked Trout", 0.35, "A whole river trout smoked over alder wood.", 4], # Describe one authored inventory item for this family.
    ["pickled_herring", "Pickled Herring", 0.3, "Sharp vinegar keeps these fish pieces fit for travel.", 4], # Describe one authored inventory item for this family.
    ["boiled_egg", "Boiled Egg", 0.06, "A hen egg with a cracked but sturdy shell.", 4], # Describe one authored inventory item for this family.
    ["turnip", "Turnip", 0.35, "An earthy root vegetable carried in its own muddy skin.", 4], # Describe one authored inventory item for this family.
    ["carrot", "Carrot", 0.12, "A sweet orange root with a few leaves still attached.", 4], # Describe one authored inventory item for this family.
    ["cabbage", "Cabbage", 0.8, "A compact green cabbage wrapped in its outer leaves.", 4], # Describe one authored inventory item for this family.
    ["onion", "Onion", 0.15, "A pungent onion beneath a brittle copper skin.", 4], # Describe one authored inventory item for this family.
    ["garlic_bulb", "Garlic Bulb", 0.05, "Several sharp cloves bound together beneath papery skin.", 4], # Describe one authored inventory item for this family.
    ["barley_cake", "Barley Cake", 0.15, "A dense flat cake baked from coarse barley meal.", 4], # Describe one authored inventory item for this family.
    ["oat_biscuit", "Oat Biscuit", 0.05, "A dry oat biscuit made to survive a travelling pack.", 4], # Describe one authored inventory item for this family.
    ["honey_cake", "Honey Cake", 0.2, "A sticky little cake brushed with warm wildflower honey.", 4], # Describe one authored inventory item for this family.
    ["meat_pie", "Meat Pie", 0.35, "A thick pastry crust surrounds minced meat and onions.", 4], # Describe one authored inventory item for this family.
    ["mushroom_pie", "Mushroom Pie", 0.3, "Earthy mushrooms fill a folded pocket of browned pastry.", 4], # Describe one authored inventory item for this family.
    ["berry_tart", "Berry Tart", 0.18, "A small pastry filled with dark berries and sweet syrup.", 4], # Describe one authored inventory item for this family.
    ["candied_ginger", "Candied Ginger", 0.08, "Sharp ginger pieces softened with a crust of sugar.", 4], # Describe one authored inventory item for this family.
    ["sea_salt", "Sea Salt", 0.1, "Coarse pale crystals kept in a folded cloth packet.", 4], # Describe one authored inventory item for this family.
    ["peppercorns", "Peppercorns", 0.04, "A tiny pouch of pungent imported black pepper.", 2], # Describe one authored inventory item for this family.
    ["mulled_cider", "Mulled Cider", 0.75, "Spiced apple cider sealed in a stoppered clay bottle.", 4], # Describe one authored inventory item for this family.
    ["heather_mead", "Heather Mead", 0.75, "A honey drink scented with flowers from the upland moors.", 2], # Describe one authored inventory item for this family.
] # Complete the reusable authored family without allocating scene resources.

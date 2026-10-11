extends RefCounted # Keep authored food metadata separate from runtime loot generation.
class_name FantasyFoodCatalogue # Supply one focused family of fantasy inventory goods.

const CATEGORY: int = InventoryCategory.Type.FOOD # Keep actual food in its dedicated inventory tab.
const MAXIMUM_QUANTITY: int = 3 # Bound the quantity contributed by one random loot roll.
const ROWS: Array[Array] = [ # Retain historical source positions for stable loot and boosts; get_rows returns reviewed food.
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
    ["country_bread", "Country Bread", 0.35, "A crusty round loaf baked in a village oven.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["rye_bread", "Rye Bread", 0.32, "A dark dense loaf sliced for long journeys.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["flatbread", "Flatbread", 0.16, "A soft round bread blistered over hot stones.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["pumpkin_soup", "Pumpkin Soup", 0.55, "A sealed crock of thick spiced pumpkin soup.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["lentil_stew", "Lentil Stew", 0.6, "A hearty bowl of lentils and root vegetables.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["roast_potatoes", "Roast Potatoes", 0.28, "Golden potatoes rubbed with herbs and salt.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["fresh_peach", "Fresh Peach", 0.17, "A soft sun warmed peach with fragrant skin.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["blood_orange", "Blood Orange", 0.19, "A deep red citrus fruit from a distant orchard.", 3], # Adds an edible ingredient to the shared inventory catalogue.
    ["almond_brittle", "Almond Brittle", 0.09, "Roasted almonds held together with crisp honey.", 3], # Adds an edible ingredient to the shared inventory catalogue.
    ["spiced_porridge", "Spiced Porridge", 0.4, "Warm oat porridge seasoned with cinnamon.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["herb_omelette", "Herb Omelette", 0.2, "A folded egg omelette speckled with fresh herbs.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["apple_turnover", "Apple Turnover", 0.18, "Flaky pastry wrapped around sweet baked apple.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["pumpkin_seeds", "Pumpkin Seeds", 0.06, "A packet of toasted seeds with a nutty flavour.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["cranberry_jam", "Cranberry Jam", 0.24, "A small jar of tart berry preserve.", 3], # Adds an edible ingredient to the shared inventory catalogue.
    ["honey_glazed_ham", "Honey Glazed Ham", 0.38, "A thick slice of ham glazed with orchard honey.", 3], # Adds an edible ingredient to the shared inventory catalogue.
    ["spring_water", "Spring Water", 0.5, "Clear fresh water sealed in a travel flask.", 4], # Adds an edible ingredient to the shared inventory catalogue.
    ["sourdough_loaf", "Sourdough Loaf", 0.4, "A tangy loaf with a crackling flour dusted crust.", 4], # Adds a distinctive prepared ingredient to ordinary loot.
    ["seeded_roll", "Seeded Roll", 0.12, "A small soft roll topped with toasted seeds.", 4], # Adds a distinctive prepared ingredient to ordinary loot.
    ["cheese_scone", "Cheese Scone", 0.14, "A crumbly baked scone rich with sharp cheese.", 4], # Adds a distinctive prepared ingredient to ordinary loot.
    ["fish_chowder", "Fish Chowder", 0.56, "A sealed bowl of creamy broth with river fish.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["rabbit_stew", "Rabbit Stew", 0.58, "Tender rabbit simmered with carrots and herbs.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["stuffed_peppers", "Stuffed Peppers", 0.29, "Roasted peppers filled with rice and spiced beans.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["berry_pancakes", "Berry Pancakes", 0.24, "A stack of griddle cakes dotted with forest berries.", 4], # Adds a distinctive prepared ingredient to ordinary loot.
    ["roasted_apple", "Roasted Apple", 0.2, "A baked apple softened with honey and spice.", 4], # Adds a distinctive prepared ingredient to ordinary loot.
    ["pear_compote", "Pear Compote", 0.22, "Stewed pears stored in a little earthen jar.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["plum_pudding", "Plum Pudding", 0.3, "A dense sweet pudding packed with dried fruit.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["smoked_mackerel", "Smoked Mackerel", 0.31, "An oily sea fish cured above fragrant wood.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["peppered_beef", "Peppered Beef", 0.27, "Slices of roast beef crusted with cracked pepper.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["herbed_rice", "Herbed Rice", 0.34, "Steamed rice tossed with chopped garden herbs.", 4], # Adds a distinctive prepared ingredient to ordinary loot.
    ["chickpea_patties", "Chickpea Patties", 0.23, "Crisp golden patties made from mashed chickpeas.", 4], # Adds a distinctive prepared ingredient to ordinary loot.
    ["sweet_milk", "Sweet Milk", 0.48, "Fresh milk lightly sweetened in a stoppered bottle.", 4], # Adds a distinctive prepared ingredient to ordinary loot.
    ["rosehip_tea", "Rosehip Tea", 0.42, "A flask of tart red tea steeped from rosehips.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["mooncap_risotto", "Mooncap Risotto", 0.36, "Creamy rice threaded with pale cave mushrooms.", 2], # Adds a distinctive prepared ingredient to ordinary loot.
    ["emberroot_chutney", "Emberroot Chutney", 0.18, "A fiery preserve that warms the tongue.", 2], # Adds a distinctive prepared ingredient to ordinary loot.
    ["stormberry_tart", "Stormberry Tart", 0.2, "Dark berries glisten beneath a sugared pastry lattice.", 2], # Adds a distinctive prepared ingredient to ordinary loot.
    ["sunblossom_honey", "Sunblossom Honey", 0.2, "Amber honey carrying a bright floral scent.", 2], # Adds a distinctive prepared ingredient to ordinary loot.
    ["glimmer_moss_broth", "Glimmer Moss Broth", 0.52, "A clear savoury broth with faintly luminous herbs.", 2], # Adds a distinctive prepared ingredient to ordinary loot.
    ["frost_thistle_sorbet", "Frost Thistle Sorbet", 0.17, "A cold sweet served in a lidded ceramic cup.", 2], # Adds a distinctive prepared ingredient to ordinary loot.
    ["travellers_hotpot", "Traveller's Hotpot", 0.62, "Beans, roots and smoked meat simmered together.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
    ["orchard_cider_bread", "Orchard Cider Bread", 0.3, "A soft loaf with a gentle apple fragrance.", 3], # Adds a distinctive prepared ingredient to ordinary loot.
] # Complete the reusable authored family without allocating scene resources.

static func get_rows() -> Array[Array]: # Expose actual food independently from historical source cohort placement.
    var rows: Array[Array] = ConsumableClassification.rows_in_category(ROWS, CATEGORY, CATEGORY) # Exclude raw cooking components from the historical food cohort.
    for family_index: int in range(IngredientCatalogue.get_family_count()): # Include reviewed ready-to-eat foods stored in historical ingredient cohorts.
        rows.append_array(ConsumableClassification.rows_in_category(IngredientCatalogue.get_family_rows(family_index), IngredientCatalogue.CATEGORY, CATEGORY)) # Keep whole fruits and shelled nuts in the logical food list.
    return rows # Supply the same Food membership used by canonical inventory definitions.

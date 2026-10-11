extends RefCounted # Keep authored ingredients metadata separate from runtime loot generation.
class_name FantasyIngredientCatalogue # Supply one focused family of fantasy inventory goods.

const CATEGORY: int = InventoryCategory.Type.INGREDIENTS # Reuse the stable inventory tab classification.
const MAXIMUM_QUANTITY: int = 4 # Bound the quantity contributed by one random loot roll.
const ROWS: Array[Array] = [ # Store stable identity, title, weight, description and relative loot frequency.
    ["sage_leaves", "Sage Leaves", 0.03, "Grey green leaves with a sharp clean fragrance.", 4], # Describe one authored inventory item for this family.
    ["thyme_sprigs", "Thyme Sprigs", 0.02, "Short woody stems covered in tiny fragrant leaves.", 4], # Describe one authored inventory item for this family.
    ["rosemary_sprigs", "Rosemary Sprigs", 0.03, "Needlelike leaves gathered from a kitchen garden.", 4], # Describe one authored inventory item for this family.
    ["mint_leaves", "Mint Leaves", 0.02, "Cool scented leaves wrapped to keep them fresh.", 4], # Describe one authored inventory item for this family.
    ["lavender_bundle", "Lavender Bundle", 0.05, "Purple flower stems tied together with linen thread.", 4], # Describe one authored inventory item for this family.
    ["chamomile_flowers", "Chamomile Flowers", 0.03, "Dried pale flowers with a gentle applelike scent.", 4], # Describe one authored inventory item for this family.
    ["yarrow_stalks", "Yarrow Stalks", 0.04, "Flat white flower heads gathered from a roadside bank.", 4], # Describe one authored inventory item for this family.
    ["nettle_leaves", "Nettle Leaves", 0.03, "Dried nettles kept carefully away from bare fingers.", 4], # Describe one authored inventory item for this family.
    ["juniper_berries", "Juniper Berries", 0.04, "Dark resinous berries used by cooks and herbalists.", 4], # Describe one authored inventory item for this family.
    ["willow_bark", "Willow Bark", 0.06, "Thin curled strips cut from a riverside willow.", 4], # Describe one authored inventory item for this family.
    ["pine_resin", "Pine Resin", 0.08, "Sticky amber resin hardened into fragrant lumps.", 4], # Describe one authored inventory item for this family.
    ["beeswax", "Beeswax", 0.12, "A pale block of wax bearing a beekeeper stamp.", 4], # Describe one authored inventory item for this family.
    ["charcoal", "Charcoal", 0.2, "Blackened wood that leaves a powdery trail on everything.", 4], # Describe one authored inventory item for this family.
    ["sulphur", "Sulphur", 0.1, "Yellow mineral crumbs with a sharp unpleasant smell.", 4], # Describe one authored inventory item for this family.
    ["iron_ore", "Iron Ore", 0.9, "A heavy reddish stone with dark metallic flecks.", 4], # Describe one authored inventory item for this family.
    ["copper_ore", "Copper Ore", 0.8, "Green stained rock from a shallow mine seam.", 4], # Describe one authored inventory item for this family.
    ["silver_ore", "Silver Ore", 0.7, "A dense stone showing a narrow silver coloured vein.", 2], # Describe one authored inventory item for this family.
    ["quartz_shard", "Quartz Shard", 0.1, "A cloudy crystal shard with naturally pointed edges.", 4], # Describe one authored inventory item for this family.
    ["rock_crystal", "Rock Crystal", 0.12, "A clear crystal piece wrapped to protect its sharp tips.", 2], # Describe one authored inventory item for this family.
    ["clay_lump", "Clay Lump", 0.6, "A damp lump of workable potter clay.", 4], # Describe one authored inventory item for this family.
    ["flax_fibres", "Flax Fibres", 0.08, "Long pale fibres ready to be spun into thread.", 4], # Describe one authored inventory item for this family.
    ["wool_fleece", "Wool Fleece", 0.3, "A soft tuft of washed sheep wool.", 4], # Describe one authored inventory item for this family.
    ["leather_scrap", "Leather Scrap", 0.12, "A useful offcut left over from a cobbler bench.", 4], # Describe one authored inventory item for this family.
    ["bone_fragments", "Bone Fragments", 0.1, "Small clean bones collected for carving and glue.", 4], # Describe one authored inventory item for this family.
    ["antler_piece", "Antler Piece", 0.16, "A sturdy section of shed antler with a smooth sawn end.", 4], # Describe one authored inventory item for this family.
    ["raven_feather", "Raven Feather", 0.01, "A glossy black flight feather with a strong central quill.", 4], # Describe one authored inventory item for this family.
    ["mooncap_mushroom", "Mooncap Mushroom", 0.06, "A pale cave mushroom whose cap resembles a little moon.", 2], # Describe one authored inventory item for this family.
    ["emberroot", "Emberroot", 0.08, "A red knotted root that smells faintly of hot pepper.", 2], # Describe one authored inventory item for this family.
    ["frost_thistle", "Frost Thistle", 0.04, "A silver tipped thistle gathered from cold mountain slopes.", 2], # Describe one authored inventory item for this family.
    ["glimmer_moss", "Glimmer Moss", 0.03, "A silky moss with flecks that catch lantern light.", 2], # Describe one authored inventory item for this family.
    ["witch_hazel_twigs", "Witch Hazel Twigs", 0.05, "Forked branches traded by village herbalists.", 4], # Describe one authored inventory item for this family.
    ["dragon_scale_fragment", "Dragon Scale Fragment", 0.07, "A chipped dark scale with a ridged glassy surface.", 1], # Describe one authored inventory item for this family.
    ["ginger_root", "Ginger Root", 0.08, "A knobbly root with a warming peppery scent.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["wild_garlic", "Wild Garlic", 0.04, "Broad green leaves gathered from shaded woodland.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["basil_leaves", "Basil Leaves", 0.02, "Tender aromatic leaves wrapped in damp cloth.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["fennel_bulb", "Fennel Bulb", 0.22, "A pale crunchy bulb with a sweet anise scent.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["beetroot", "Beetroot", 0.25, "A dark red root still dusted with field soil.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["parsnip", "Parsnip", 0.2, "A pale sweet root harvested after the first frost.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["leek", "Leek", 0.26, "A long white stalk beneath firm green leaves.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["red_chillies", "Red Chillies", 0.05, "A string of small peppers drying in the sun.", 3], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["blueberries", "Blueberries", 0.09, "A handful of blue berries with a soft dusty bloom.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["elderberries", "Elderberries", 0.08, "Clusters of dark berries gathered from hedgerows.", 3], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["sunflower_seeds", "Sunflower Seeds", 0.07, "Nutty seeds shaken from a large flower head.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["hazelnuts", "Hazelnuts", 0.12, "A pouch of shelled nuts from the forest edge.", 4], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["oyster_mushrooms", "Oyster Mushrooms", 0.13, "Fan shaped mushrooms cut from a fallen log.", 3], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["cinnamon_bark", "Cinnamon Bark", 0.05, "Curled fragrant bark traded from warmer lands.", 2], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["starlight_berries", "Starlight Berries", 0.06, "Silver speckled berries that glimmer in twilight.", 2], # Adds a gathered or cultivated ingredient to the shared catalogue.
    ["sunblossom_petals", "Sunblossom Petals", 0.02, "Golden petals with a faint citrus fragrance.", 2], # Adds a gathered or cultivated ingredient to the shared catalogue.
] # Complete the reusable authored family without allocating scene resources.

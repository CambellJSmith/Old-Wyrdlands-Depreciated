extends RefCounted # Keep authored household metadata separate from runtime loot generation.
class_name FantasyHouseholdCatalogue # Supply one focused family of fantasy inventory goods.

const CATEGORY: int = InventoryCategory.Type.MISC # Reuse the stable inventory tab classification.
const MAXIMUM_QUANTITY: int = 1 # Bound the quantity contributed by one random loot roll.
const ROWS: Array[Array] = [ # Store stable identity, title, weight, description and relative loot frequency.
    ["clay_mug", "Clay Mug", 0.35, "A plain drinking mug with an uneven glazed rim.", 4], # Describe one authored inventory item for this family.
    ["wooden_bowl", "Wooden Bowl", 0.25, "A shallow bowl carved from a single piece of ash wood.", 4], # Describe one authored inventory item for this family.
    ["pewter_plate", "Pewter Plate", 0.45, "A dull metal plate dented by years of use.", 4], # Describe one authored inventory item for this family.
    ["horn_cup", "Horn Cup", 0.18, "A polished horn vessel with a carved wooden base.", 4], # Describe one authored inventory item for this family.
    ["wooden_spoon", "Wooden Spoon", 0.04, "A long handled spoon stained by countless stews.", 4], # Describe one authored inventory item for this family.
    ["iron_fork", "Iron Fork", 0.08, "A simple eating fork with worn blunt tines.", 4], # Describe one authored inventory item for this family.
    ["cooking_pot", "Cooking Pot", 1.8, "A soot blackened pot with a sturdy iron handle.", 4], # Describe one authored inventory item for this family.
    ["small_kettle", "Small Kettle", 1.2, "A dented kettle with a narrow pouring spout.", 4], # Describe one authored inventory item for this family.
    ["salt_cellar", "Salt Cellar", 0.2, "A lidded wooden box used to keep salt dry.", 4], # Describe one authored inventory item for this family.
    ["empty_glass_bottle", "Empty Glass Bottle", 0.25, "A clear bottle with a chipped but usable neck.", 4], # Describe one authored inventory item for this family.
    ["clay_flask", "Clay Flask", 0.4, "A stoppered flask shaped to lie flat in a pack.", 4], # Describe one authored inventory item for this family.
    ["cork_stopper", "Cork Stopper", 0.01, "A spare stopper cut to fit a narrow bottle.", 4], # Describe one authored inventory item for this family.
    ["tallow_candle", "Tallow Candle", 0.08, "A soft candle with a slightly crooked linen wick.", 4], # Describe one authored inventory item for this family.
    ["beeswax_candle", "Beeswax Candle", 0.1, "A clean golden candle with a faint honey scent.", 2], # Describe one authored inventory item for this family.
    ["soap_bar", "Soap Bar", 0.12, "A rough block of soap scented with herbs.", 4], # Describe one authored inventory item for this family.
    ["scrubbing_brush", "Scrubbing Brush", 0.16, "Stiff bristles fixed into a worn wooden handle.", 4], # Describe one authored inventory item for this family.
    ["wool_blanket", "Wool Blanket", 1.2, "A thick blanket with patched corners and a faded border.", 4], # Describe one authored inventory item for this family.
    ["linen_towel", "Linen Towel", 0.2, "A neatly folded towel embroidered with a simple stripe.", 4], # Describe one authored inventory item for this family.
    ["cloth_napkin", "Cloth Napkin", 0.04, "A small square of cloth with carefully hemmed edges.", 4], # Describe one authored inventory item for this family.
    ["needle_case", "Needle Case", 0.06, "A narrow wooden tube holding several sewing needles.", 4], # Describe one authored inventory item for this family.
    ["thread_spool", "Thread Spool", 0.05, "Pale thread wound tightly around a carved wooden spool.", 4], # Describe one authored inventory item for this family.
    ["brass_thimble", "Brass Thimble", 0.02, "A small protective cap marked with rows of dimples.", 4], # Describe one authored inventory item for this family.
    ["bone_buttons", "Bone Buttons", 0.03, "A set of round buttons carved from pale bone.", 4], # Describe one authored inventory item for this family.
    ["wool_socks", "Wool Socks", 0.1, "Thick knitted socks with repaired heels.", 4], # Describe one authored inventory item for this family.
    ["leather_gloves", "Leather Gloves", 0.16, "Supple gloves with darkened fingertips.", 4], # Describe one authored inventory item for this family.
    ["felt_hat", "Felt Hat", 0.22, "A broad brimmed hat that has survived several downpours.", 4], # Describe one authored inventory item for this family.
    ["linen_shirt", "Linen Shirt", 0.3, "A plain shirt with a cord tied at the collar.", 4], # Describe one authored inventory item for this family.
    ["wool_scarf", "Wool Scarf", 0.15, "A long woven scarf in faded winter colours.", 4], # Describe one authored inventory item for this family.
    ["small_mirror", "Small Mirror", 0.18, "Polished metal set inside a simple wooden frame.", 2], # Describe one authored inventory item for this family.
    ["hair_comb", "Hair Comb", 0.04, "A carved comb missing one of its narrow teeth.", 4], # Describe one authored inventory item for this family.
    ["door_hinge", "Door Hinge", 0.3, "A heavy iron hinge salvaged from an old door.", 4], # Describe one authored inventory item for this family.
    ["brass_bell", "Brass Bell", 0.12, "A small bell with a bright clear note.", 2], # Describe one authored inventory item for this family.
] # Complete the reusable authored family without allocating scene resources.

extends RefCounted # Keep authored supplies metadata separate from runtime loot generation.
class_name FantasySupplyCatalogue # Supply one focused family of fantasy inventory goods.

const CATEGORY: int = InventoryCategory.Type.WEAPONS_TOOLS # Reuse the stable inventory tab classification.
const MAXIMUM_QUANTITY: int = 1 # Bound the quantity contributed by one random loot roll.
const ROWS: Array[Array] = [ # Store stable identity, title, weight, description and relative loot frequency.
    ["flint_and_steel", "Flint And Steel", 0.12, "A striker and flint wrapped together in an oiled rag.", 4], # Describe one authored inventory item for this family.
    ["whetstone", "Whetstone", 0.35, "A flat sharpening stone worn smooth through its middle.", 4], # Describe one authored inventory item for this family.
    ["hemp_rope", "Hemp Rope", 1.0, "A tightly coiled length of useful but weathered rope.", 4], # Describe one authored inventory item for this family.
    ["fishing_line", "Fishing Line", 0.06, "A spool of tough fine line for stream fishing.", 4], # Describe one authored inventory item for this family.
    ["fish_hooks", "Fish Hooks", 0.02, "Several barbed hooks tucked into a scrap of felt.", 4], # Describe one authored inventory item for this family.
    ["fishing_float", "Fishing Float", 0.03, "A painted cork float threaded with a short loop.", 4], # Describe one authored inventory item for this family.
    ["sewing_awl", "Sewing Awl", 0.1, "A pointed hand tool for piercing thick leather.", 4], # Describe one authored inventory item for this family.
    ["small_hammer", "Small Hammer", 0.7, "A compact hammer with a hickory handle.", 4], # Describe one authored inventory item for this family.
    ["wooden_mallet", "Wooden Mallet", 0.55, "A broad headed mallet used for careful joinery.", 4], # Describe one authored inventory item for this family.
    ["iron_chisel", "Iron Chisel", 0.22, "A narrow chisel with a battered striking end.", 4], # Describe one authored inventory item for this family.
    ["hand_file", "Hand File", 0.18, "A coarse file with teeth clogged by old metal dust.", 4], # Describe one authored inventory item for this family.
    ["measuring_cord", "Measuring Cord", 0.06, "A knotted cord used to measure timber and cloth.", 4], # Describe one authored inventory item for this family.
    ["plumb_bob", "Plumb Bob", 0.15, "A pointed lead weight hanging from strong thread.", 4], # Describe one authored inventory item for this family.
    ["carving_gouge", "Carving Gouge", 0.16, "A curved carving tool with a polished wooden grip.", 4], # Describe one authored inventory item for this family.
    ["spare_axe_handle", "Spare Axe Handle", 0.4, "A shaped wooden handle waiting for an axe head.", 4], # Describe one authored inventory item for this family.
    ["tent_pegs", "Tent Pegs", 0.24, "A bundle of sturdy wooden pegs with notched tops.", 4], # Describe one authored inventory item for this family.
    ["canvas_patch", "Canvas Patch", 0.08, "A square of tough canvas for repairing packs and tents.", 4], # Describe one authored inventory item for this family.
    ["leather_waterskin", "Leather Waterskin", 0.25, "An empty stitched skin with a tied drinking spout.", 4], # Describe one authored inventory item for this family.
    ["oil_lantern", "Oil Lantern", 0.6, "A small lantern with an empty reservoir and soot stained glass.", 4], # Describe one authored inventory item for this family.
    ["lamp_oil", "Lamp Oil", 0.45, "A stoppered flask of clear oil for a wick lamp.", 4], # Describe one authored inventory item for this family.
    ["packing_twine", "Packing Twine", 0.08, "A loose ball of coarse twine for tying bundles.", 4], # Describe one authored inventory item for this family.
    ["waxed_thread", "Waxed Thread", 0.04, "Strong thread rubbed with wax for leather repairs.", 4], # Describe one authored inventory item for this family.
    ["iron_nails", "Iron Nails", 0.15, "A handful of nails with irregular hand forged heads.", 4], # Describe one authored inventory item for this family.
    ["copper_wire", "Copper Wire", 0.12, "A short coil of soft wire for small repairs.", 4], # Describe one authored inventory item for this family.
    ["wooden_wedges", "Wooden Wedges", 0.16, "A matched pair of wedges cut from dry oak.", 4], # Describe one authored inventory item for this family.
    ["leather_tool_roll", "Leather Tool Roll", 0.25, "A worn roll with empty loops for hand tools.", 4], # Describe one authored inventory item for this family.
    ["travel_compass", "Travel Compass", 0.15, "A brass compass with a trembling needle and scratched lid.", 2], # Describe one authored inventory item for this family.
    ["magnifying_lens", "Magnifying Lens", 0.08, "A clear lens held inside a simple folding frame.", 2], # Describe one authored inventory item for this family.
    ["surveyor_chalk", "Surveyor Chalk", 0.04, "A pale chalk stick used to mark stone and timber.", 4], # Describe one authored inventory item for this family.
    ["small_trowel", "Small Trowel", 0.25, "A narrow trowel with soil trapped around its handle.", 4], # Describe one authored inventory item for this family.
    ["bellows_patch", "Bellows Patch", 0.1, "A shaped leather patch prepared for repairing a forge bellows.", 4], # Describe one authored inventory item for this family.
    ["lock_plate", "Lock Plate", 0.28, "An ornate iron plate from a dismantled chest lock.", 2], # Describe one authored inventory item for this family.
] # Complete the reusable authored family without allocating scene resources.

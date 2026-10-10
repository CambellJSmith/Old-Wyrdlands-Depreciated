extends RefCounted # Keep authored curios metadata separate from runtime loot generation.
class_name FantasyCurioCatalogue # Supply one focused family of fantasy inventory goods.

const CATEGORY: int = InventoryCategory.Type.MISC # Reuse the stable inventory tab classification.
const MAXIMUM_QUANTITY: int = 1 # Bound the quantity contributed by one random loot roll.
const ROWS: Array[Array] = [ # Store stable identity, title, weight, description and relative loot frequency.
    ["copper_ring", "Copper Ring", 0.02, "A plain ring polished smooth by its former owner.", 4], # Describe one authored inventory item for this family.
    ["brass_brooch", "Brass Brooch", 0.05, "A leaf shaped brooch with a sturdy bent pin.", 4], # Describe one authored inventory item for this family.
    ["silver_earring", "Silver Earring", 0.01, "A single silver earring with a tiny blue bead.", 2], # Describe one authored inventory item for this family.
    ["glass_beads", "Glass Beads", 0.04, "A string of mismatched coloured beads.", 4], # Describe one authored inventory item for this family.
    ["amber_bead", "Amber Bead", 0.02, "A warm golden bead with a trapped fleck of bark.", 2], # Describe one authored inventory item for this family.
    ["carved_bear", "Carved Bear", 0.08, "A tiny wooden bear standing on its hind legs.", 4], # Describe one authored inventory item for this family.
    ["bone_dice", "Bone Dice", 0.03, "Two dice with dark dots burned into their faces.", 4], # Describe one authored inventory item for this family.
    ["playing_cards", "Playing Cards", 0.06, "A battered deck showing beasts, crowns and seasonal flowers.", 4], # Describe one authored inventory item for this family.
    ["chess_pawn", "Chess Pawn", 0.03, "A lone wooden pawn with a chipped rounded top.", 4], # Describe one authored inventory item for this family.
    ["stone_game_pieces", "Stone Game Pieces", 0.12, "Smooth black and white stones kept in a cloth bag.", 4], # Describe one authored inventory item for this family.
    ["painted_marble", "Painted Marble", 0.01, "A glazed clay marble striped in bright colours.", 4], # Describe one authored inventory item for this family.
    ["tin_whistle", "Tin Whistle", 0.06, "A narrow whistle with a dent near its lowest finger hole.", 4], # Describe one authored inventory item for this family.
    ["reed_flute", "Reed Flute", 0.08, "A simple flute cut from a dry hollow reed.", 4], # Describe one authored inventory item for this family.
    ["cracked_ocarina", "Cracked Ocarina", 0.12, "A little clay instrument with a repaired hairline crack.", 4], # Describe one authored inventory item for this family.
    ["prayer_beads", "Prayer Beads", 0.08, "Dark wooden beads threaded onto a knotted cord.", 4], # Describe one authored inventory item for this family.
    ["pilgrim_token", "Pilgrim Token", 0.03, "A stamped lead badge from a distant shrine.", 4], # Describe one authored inventory item for this family.
    ["shrine_ribbon", "Shrine Ribbon", 0.01, "A faded ribbon printed with a blessing symbol.", 4], # Describe one authored inventory item for this family.
    ["bronze_medallion", "Bronze Medallion", 0.06, "A round medallion bearing the face of a forgotten ruler.", 2], # Describe one authored inventory item for this family.
    ["old_foreign_coin", "Old Foreign Coin", 0.01, "A worn coin whose markings do not match local currency.", 4], # Describe one authored inventory item for this family.
    ["broken_signet", "Broken Signet", 0.04, "Half of a sealing ring with an unreadable heraldic mark.", 2], # Describe one authored inventory item for this family.
    ["sealing_wax", "Sealing Wax", 0.04, "A stick of red wax used to close important letters.", 4], # Describe one authored inventory item for this family.
    ["empty_scroll_tube", "Empty Scroll Tube", 0.2, "A wooden tube with a tight leather cap.", 4], # Describe one authored inventory item for this family.
    ["perfume_vial", "Perfume Vial", 0.08, "A tiny sealed vial carrying a floral scent.", 2], # Describe one authored inventory item for this family.
    ["scented_sachet", "Scented Sachet", 0.03, "A cloth pouch filled with dried lavender and cedar chips.", 4], # Describe one authored inventory item for this family.
    ["polished_shell", "Polished Shell", 0.03, "A sea shell smoothed until its inner surface shines.", 4], # Describe one authored inventory item for this family.
    ["fossil_spiral", "Fossil Spiral", 0.15, "A stone preserving the curled shape of an ancient shell.", 2], # Describe one authored inventory item for this family.
    ["odd_lodestone", "Odd Lodestone", 0.1, "A dark stone that attracts loose iron filings.", 2], # Describe one authored inventory item for this family.
    ["meteorite_chip", "Meteorite Chip", 0.12, "A dense dark fragment with a pitted metallic surface.", 1], # Describe one authored inventory item for this family.
    ["tiny_crystal_skull", "Tiny Crystal Skull", 0.08, "A carefully carved cloudy crystal ornament.", 1], # Describe one authored inventory item for this family.
    ["owl_charm", "Owl Charm", 0.03, "A bronze owl with wide eyes and a loop for a cord.", 4], # Describe one authored inventory item for this family.
    ["orc_clan_token", "Orc Clan Token", 0.06, "A carved bone token bearing a bold angular clan mark.", 2], # Describe one authored inventory item for this family.
    ["elven_glass_shard", "Elven Glass Shard", 0.04, "A green glass fragment with an unusually fine engraved edge.", 1], # Describe one authored inventory item for this family.
] # Complete the reusable authored family without allocating scene resources.

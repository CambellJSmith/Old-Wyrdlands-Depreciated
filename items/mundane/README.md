# Fantasy Goods

The catalogue adds 192 inventory goods, split into six focused families of 32 items:

| Family | Examples | Inventory Tab |
| --- | --- | --- |
| Food And Drink | Smoked Trout, Honey Cake, Goat Cheese, Heather Mead | Ingredients |
| Herbs And Materials | Willow Bark, Copper Ore, Emberroot, Dragon Scale Fragment | Ingredients |
| Household Goods | Cooking Pot, Wool Blanket, Brass Thimble, Felt Hat | Misc |
| Travel And Workshop Supplies | Hemp Rope, Oil Lantern, Measuring Cord, Travel Compass | Weapons/Tools |
| Curios And Keepsakes | Orc Clan Token, Fossil Spiral, Meteorite Chip, Owl Charm | Misc |
| Books And Documents | Farmers Almanac, Dwarven Masonry Manual, An Unfinished Spellbook | Books |

Each item has an explicit stable identifier, readable title, unit weight, description, inventory category and initial loot quantity bound. Inventory and loot tooltips show the descriptions. These are stackable inventory goods: their descriptive names do not add eating, crafting, book reading, spell effects, equippable models or world pickup meshes. Existing weapons remain governed by EquipmentCatalog.

## Finding Items

Fresh chest records add four to seven distinct new goods. Fresh NPC records add two to four. Food, herbs and household clutter appear more often than books and curios; unusual entries have lower relative frequency within their family. Existing coins, bread, linen and equipment rolls retain their previous seeded results because ordinary goods use a separate random stream.

Goods are generated only when a persistent loot record is first created. Existing save records and already looted containers remain unchanged. Finding newly generated containers or NPCs reveals the expanded collection. Normal inventory capacity, transfer, category and save rules apply to every new item.

## Authoring

The family scripts under `catalogues/` store rows as identifier, title, weight, description and relative frequency. Family category and maximum initial quantity are declared once per family. Identifiers must remain stable after release so saves continue to refer to the same goods. Weights and categories must remain consistent across loot and encounters.

FantasyItemCatalogue builds and caches typed read-only definitions and a small weighted identifier pool on first use. Loot picks then use indexed selection and dictionary lookup, with bounded duplicate retries. No catalogue scans, scene generation or metadata rebuilding run each frame. RadiantItemCatalogue also resolves these definitions so future trades can reuse canonical item metadata.

## Validation

```sh
godot --headless --path . --script items/mundane/tests/check_fantasy_items.gd
godot --headless --path . --script actors/npcs/encounters/tests/check_radiant_offers.gd
godot --headless --path . --script world/dungeons/tests/check_cave_loot.gd
godot --headless --path . --script application/save/tests/check_save.gd
```

The content regression covers every definition, identifier collisions, weighted reachability and relative rarity, complete storage serialization, deterministic bounded fresh loot, existing-record retention, actual inventory and loot tooltips, transfers and capacity rejection.

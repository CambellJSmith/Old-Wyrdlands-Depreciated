# Settlement businesses

Cities reserve ten existing plots around their central streets for a general
store, bakery, blacksmith, clothier, cobbler, apothecary, inn, carpenter,
bookseller and pottery workshop. Towns assign a smaller seeded mix while keeping
most plots residential. Wizard towers and cross-shaped circulation halls retain
their existing purpose.

The allocation uses a separate deterministic catalogue and consumes no settlement
random numbers. House names, resident IDs, plot dimensions, paths and interior
save keys stay stable. `HouseRecipe.business` carries purpose through both direct
and scheduled construction. Existing saves regenerate the same business mix from
the world seed without adding save fields.

`BusinessFront` adds named signs, striped awnings and visible wares inside the
existing reserved frontage. `BusinessInterior` replaces the ordinary main ground
floor furniture with a counter and trade workspace; annexes retain kitchens and
upper floors retain bedrooms. Compact single-floor shops keep their owner's bed.
Bread, anvils/tools, folded cloth, boots, remedies, mugs, timber, books and pottery
use native procedural geometry. Opaque props share the existing batched interior
geometry path, and scheduled storefront construction uses the generation budget.

Existing residents own the businesses. Their household metadata carries their
profession into ordinary dialogue. Merchants remain inside their assigned shop
and work at accessible counters throughout the day; recruitment is disabled for
these owners. Town household assignment prioritizes commercial plots so every
business has an owner despite the smaller village population.
The building names appear on shopfront signs and during entry. The native
dialogue menu offers Browse Wares, item prices, remaining quantities
and explicit coin purchase confirmation. `ShopCatalogue` defines three appropriate
canonical goods per trade. `ShopService` stocks the owner's actual inventory once,
checks funds and carrying capacity before atomic player exchange, then transfers
coins to the merchant and removes the sold item. Sold-out items disappear from
the list. Inventory and the initialization marker persist in the existing NPC
save record, so reopening, streaming and loading cannot replenish sold stock.
Merchants do not currently restock automatically.

Run the focused checks after importing with Godot 4.7:

```sh
godot --headless --path . --script world/settlements/businesses/tests/check_businesses.gd
godot --headless --path . --script world/settlements/tests/check_city.gd
godot --headless --path . --script world/settlements/businesses/tests/check_shop_merchants.gd
```

The first covers all ten professions in compact, multi-storey and L-shaped
buildings, reachable counters/beds, ordinary/scheduled parity and deterministic
town planning. The city integration checks all ten businesses, actual bakery
entry and resident occupation, normal interior save ownership and existing city
travel/restoration. The merchant check covers exact payments and goods, failed
funds/carrying-capacity checks, sold-out stock, actual disk persistence, native
menu controls, indoor presence at all hours and older party membership migration.
Visual playtesting remains separate.

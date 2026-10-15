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
profession into ordinary dialogue, and their normal routine works at accessible
shop furniture between 08:00 and 17:00 before resuming evening/night activities.
The building names appear on shopfront signs and during entry. These changes add
buildings, furnishings and professions; they do not introduce a new purchasing
interface or change the economy.

Run the focused checks after importing with Godot 4.7:

```sh
godot --headless --path . --script world/settlements/businesses/tests/check_businesses.gd
godot --headless --path . --script world/settlements/tests/check_city.gd
```

The first covers all ten professions in compact, multi-storey and L-shaped
buildings, reachable counters/beds, ordinary/scheduled parity and deterministic
town planning. The city integration checks all ten businesses, actual bakery
entry and resident occupation, normal interior save ownership and existing city
travel/restoration. Visual playtesting remains separate.

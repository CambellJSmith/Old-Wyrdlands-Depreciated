# City market square

`CityMarket` replaces the former two plain stalls and block fountain with six
inward-facing trade stalls: bakery, produce, cloth, pottery, herbs and woodworking.
Striped canopies, counter trays, named signs, stock crates, lanterns and festival
bunting give each row a recognizable purpose. The southern social area contains
benches, flower planters, a market sign and a tiered fountain with water streams.
Paving borders and stone inlays retain the existing cross streets.

The layout fits the existing 44-metre square. Ground obstacles are registered with
city walking logic and retain native collision. Both central avenues, the square
perimeter, neighbouring shop entrances and the wizard's route stay open. Four
small lantern lights use distance fading and no shadows. Opaque geometry shares
the existing static city batching; that path now preserves source vertex colours
as well as flat material colours.

Market stalls are scenery. Existing shop owners and Browse Wares transactions
remain in their nearby commercial buildings; no duplicate actors or new save
identities are introduced. City names, house recipes, populations and saves are
unchanged. Construction consumes no city random numbers.

Validation:

```sh
godot --headless --path . --script world/settlements/market/tests/check_city_market.gd
godot --headless --path . --script world/settlements/tests/check_city_batch.gd
godot --headless --path . --script world/settlements/tests/check_city.gd
```

The focused test checks stall identity, inward orientation, collision, deterministic
geometry, non-overlapping reservations, streets and perimeter, the wizard's route,
batching draw count and retained colour variety. The existing integration test
covers actual city entry, residents and merchants, interiors, disk saves and return
travel. Visual inspection uses native Godot renders of the square.

# Royal castle interiors

Every city keep is enterable through its existing south-facing wooden door.
Approach the door from the castle courtyard and use Interact, as with a house.
The two-storey interior fits the keep's 24 × 18 metre footprint and contains a
throne hall, guard barracks, armoury, banquet hall, kitchen, royal bedchamber,
solar, council chamber, library and upper gallery.

Stone flagstones and masonry courses, carved arches and piers, crown banners,
stained glass, gilt carpets, candle chandeliers, a canopy bed, books, weapon racks
and set dining tables give the residence its own identity. Open thresholds and
the existing collision-backed switchback staircase connect the rooms. Opaque
architecture and furniture share one static mesh; lights, glazing and persistent
interactive storage remain native components. No imported art is required.

`CastleResidence` matches the existing keep entrance to building travel and gives
the original city king and six knights the same stable castle home. Their seeds,
loot, health and relationships are retained. The king holds court by day, eats in
the banquet hall, studies in the evening and sleeps upstairs. One royal guard
keeps day watch and one keeps night watch. The four city patrol guards retain
daytime street duties and return to the barracks for meals and sleep. The king's
bed and all six guard bunks have private role/slot reservations.

Royal duties are resolved by `RoyalHouseholdSchedule` from the saved world clock.
The existing household observer materializes the same NPCs when the player
visits, restores sleeping poses on revisits and returns actor ownership before
disposing the room. Arrival spacing and bounded replanning around other residents
prevent a larger household from stacking or permanently blocking a passage.
Dialogue, combat and recruitment still interrupt household activity normally.

City saves preserve the `CityCastle` room identity and player position through
the existing nested city/building restoration flow. The loader accepts that exact
name alongside existing `CityHouse_` rooms. NPC routines and castle chest contents
use the existing NPC and loot records; no new global session state or save format
version is introduced.

After importing the project with Godot 4.7, run:

```sh
godot --headless --path . --script world/castles/tests/check_castle_interior.gd
godot --headless --fixed-fps 60 --path . --script world/castles/tests/check_castle_life.gd
godot --headless --fixed-fps 60 --path . --script world/settlements/tests/check_city.gd
godot --headless --path . --script actors/npcs/households/tests/check_household_ownership.gd
```

These cover reachable furnishings, private beds, duty shifts, actual capsule
movement between floors, original actor identity, sleeping revisits, castle door
discovery, nested travel ownership and disk save/load inside the castle. The
movement fixture uses the existing model-free household actor; the city fixture
also exercises imported king animations and real city population composition.

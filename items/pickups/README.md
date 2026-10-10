# Camp Weapon Pickups

Each camp chopping stump now embeds the actual Woodsman Axe model instead of decorative axe meshes. Look at the exposed axe within the existing interaction range and press Interact (E / X) to take it directly. The weapon enters Weapons/Tools with the canonical equipment weight and can be equipped through the normal inventory controls. Collection does not switch the currently held weapon.

The existing loot interaction ray provides the Take prompt, wall occlusion and brief collection feedback. Carry-weight or stack-metadata rejection leaves both the visible axe and source stock unchanged. Successful collection transfers exactly one weapon, hides its model and removes its interaction collision. Other stump axes remain independently available.

WeaponPickup is a passive Area3D with overlap monitoring disabled. Its interaction box is calculated once from the shared model geometry. It has no per-frame update loop and does not block player movement. Already collected pickups skip model and collider allocation when their camp is rebuilt.

Stable camp anchor, generation seed and stump index identify single-weapon source inventories in the existing LootSession save records. Empty stock persists through camp unloading, floating-origin movement and complete save/load. Normal random chest loot is not generated for these pickup records.

## Checks

```sh
godot --headless --path . --script items/pickups/tests/check_camp_axes.gd
godot --headless --path . --script application/save/tests/check_save.gd
godot --headless --path . --script items/mundane/tests/check_fantasy_items.gd
```

The pickup regression checks actual camp composition and model-derived collision, gameplay interaction-ray targeting, solid-wall occlusion, transformed camp roots, origin movement, carry-weight failure, direct collection feedback, duplicate rejection, real equipped melee use and independently restored stump state. Headless execution exercises the same collection handler directly because its display backend cannot capture the pointer; rendered keyboard/controller input and visual appearance still need an in-game check. The full save regression also verifies that a collected axe stays absent while the player retains the equippable weapon after loading.

# Procedural medieval houses

This generator creates low-poly exterior houses entirely from native geometry and solid-colour materials. A seed produces a repeatable house; the same recipe works in the Godot editor and during gameplay.

## Preview in the game

Open the developer console with the grave/tilde key and enter:

- `houses`: build a six-house inspection courtyard using seed 42.
- `houses 123`: build another collection using a different integer seed.
- `houses clear`: remove the courtyard.

The preview enables fly mode and moves the player to the courtyard. It sits above the terrain so the examples can be inspected without terrain or vegetation cutting through them. It follows floating-origin changes and is hidden with the overworld during dungeon visits. Normal world generation does not scatter these preview houses into the landscape.

## Use in a level

Instance `res://world/houses/procedural_house.tscn`. Expand its `recipe` resource in the Inspector and edit the seed or override the settings. Changes rebuild the house automatically. The `regenerate` checkbox also requests a rebuild; `generate_collision` controls physical collision.

A `HouseRecipe` resource can be saved as a `.tres` and shared with settlement or placement systems. Leave width, depth or floors at zero for seeded defaults, or override them. Width/depth overrides are bounded to 4–14 and 4–18 metres; floors are bounded to 1–3. The ground plane is local Y=0 and the main entrance faces local -Z. Position the house on suitable level ground and rotate its parent to change its facing.

```gdscript
var recipe = HouseRecipe.new()
recipe.seed_value = 123
recipe.layout = HouseRecipe.Layout.L_SHAPED
recipe.wall_style = HouseRecipe.WallStyle.BRICK
recipe.roof_style = HouseRecipe.RoofStyle.SLATE

var house = ProceduralHouse.new()
house.recipe = recipe
house.position = Vector3(0, 0, 0)
add_child(house)
```

`HouseGeometry.new().build(recipe, true)` returns a generated `Node3D` directly for systems that do not need editor regeneration. The generated root's `house_parameters` metadata contains the resolved dimensions and style choices; `bounds` and `footprint` metadata include the complete geometry, including annexes, overhangs and porches, for future placement systems.

## Variation

- Layouts: cottage, long hall, L-shaped annex, cross-shaped wings, jettied upper storeys, narrow tower and wizard tower.
- Walls: staggered stone blocks, reddish brick courses, vertical wooden boards, plaster and timber framing. Jettied upper floors switch to timber framing and include support brackets.
- Roofs: blue-grey slate with overlapping tiles, or golden thatch with raised reed bundles, uneven eaves and a rounded ridge. Towers and some cottages use hipped roofs; other houses use gables.
- Details: pitched gable framing, multi-pane windows, shutters, plank doors, iron fittings, stone thresholds, optional supported porches, and optional brick chimneys with caps and dark flue openings.

Masonry blocks, siding planks, slate tiles and thatch bundles use broader spacing for a slightly simpler appearance and less generated geometry. Shared spacing constants keep immediate and incremental generation consistent; the wall relief, overlapping roofs, raised thatch folds and structural framing remain.

The exterior geometry batches detail into one mesh per material rather than one node per brick, board or roof tile. Foundation, floor footprint, roof and chimney collisions are separate shapes under one static body. Exterior doors remain closed geometry: gameplay uses Interact near the entrance to enter a separate furnished interior.

## Furnished Interiors

Settlement and city houses have deterministic interiors based on their exact generated main and annex volumes. Each storey has floors, ceilings and window openings; native stair ramps connect all main floors. Lower domestic floors contain cooking and dining areas, upper floors have sleeping and writing spaces, and side wings become kitchens, sitting rooms or bedrooms. Wizard towers contain an alchemy workshop, library and private study.

Households have seeded Herbalist, Craftsperson, Scholar or Traveller dressing. Pantry shelves and sealed jars, cups and utensils, ink and writing tools, folded linens, woven bedding borders and wall hangings give rooms a consistent identity. Wizard rooms use arcane textiles, reagent vessels, folios and scroll cases. Dressing stays on existing furniture and wall surfaces; it does not add walking obstacles. Opaque architecture, furniture and decorative props share one static mesh surface. Windows and interactive household chests remain separate native components.

Room generation is composed in `interiors/`: the plan resolves actual volumes, the shell builds architecture, stairs connect storeys, furniture owns physical layouts, and details/props dress existing surfaces. `HouseInteriorBuilder.build(parameters, origin)` returns a disposable room with spawn, exit, theme and verification metadata. Direct callers may provide `modules` and a stable `interior_key`; older main-volume-only callers remain supported.

Building travel freezes exterior streaming and actors before moving the player into the detached room. It restores prior processing, visibility and entrance collision before movement resumes. Leaving a city house preserves the city's existing wilderness suspension. The clock, shared environment and player UI remain active. Wilderness saves made indoors use the retained outside entrance and its outward yaw; city saves retain the existing room restoration flow. Household chest contents persist through the existing loot/save records.

Generated children are temporary and not serialized with the house node; the saved recipe is the source of truth. Geometry/materials require no imported art assets.

Resident home ownership and daily furniture routines are documented in [Household Routines](../../actors/npcs/households/README.md).

## Verification

After the usual Godot editor import, run:

```sh
godot --headless --path . --script res://world/houses/tests/check_generation.gd
godot --headless --path . --script res://world/houses/tests/check_build_paths.gd
godot --headless --path . --script res://world/houses/tests/check_showcase.gd
godot --headless --path . --script res://world/houses/tests/check_house_interiors.gd
godot --headless --fixed-fps 60 --path . --script res://world/houses/tests/check_interior_stairs.gd
godot --headless --path . --script res://world/houses/tests/check_interior_details.gd
godot --headless --path . --script res://world/houses/tests/check_interior_travel.gd
```

These cover all 48 explicit layout/wall/roof combinations, seed repeatability, geometry winding and normals, dimension overrides, physical collision, recipe-driven regeneration, and in-game preview lifecycle and origin shifts.

The interior checks cover connected furnished rooms, persistent storage, player-sized stair traversal, every household theme, exact native collision preservation, deterministic batched dressing, contained visible details and nested exterior/city travel ownership. The travel fixture isolates unrelated player movement dependencies; full rendered gameplay remains a separate playtest.

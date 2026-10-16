# Cave appearance

Exterior cliff entrances use seeded irregular rock mouths, with uneven opaque openings and faceted moss-tinted shoulders extending into the validated hillside. They have no masonry courses, jambs, lintels or footing blocks. A close-range interaction hint replaces distant doorway signage. Elliptical interaction volumes, solid rock lobes and a hidden backstop preserve the existing paired A/B travel and safe return clearance. `tests/check_natural_entrances.gd` checks deterministic variation, rotated targeting and return clearance.

The active cave uses the same textureless, flat-shaded approach as outdoor rocks and scenery: earthy floors, muted mineral walls, faint moss at the base and warm lantern pools. Coherent floor colour patches replace random tile-like colours. Shallow recessed wall facets and higher chamber ceilings give the interior layered rock shapes; narrow passages retain their scale.

Seeded ceiling formations are batched into the architecture mesh and share geometry with overhead collision. Formation tips leave at least 2.6 metres above their sampled floor. Primitive wall blockers retain clear walking corridors. Lantern tethers meet the sampled ceiling, emissive flames add no lights, and the existing seven-light budget remains unchanged.

New caves use a 49 by 37 cell maze with winding corridors, forks, dead ends, irregular chambers and connecting loops. Up to three optional flooded chambers have sloped banks and swimmable depth. A protected dry route connects both exits. Water is clipped against the actual floor triangles, and swimming and underwater effects query the same water surfaces in the translated cave pocket. Ceiling and water detail remain batched; NPC patrols and ordinary chests stay on dry shelves.

Cave layout version 2 is saved independently from outdoor generation. A save made inside an older cave restores its original version 1 topology, preserving the saved position. New cave visits use version 2.

`tests/check_cave_loot.gd` covers deterministic meshes, headroom, lantern supports, the light budget, overhead collision, clear corridors, reward placement and persistence. Chamber and entrance views are also checked with the Compatibility renderer.

`tests/check_complex_caves.gd` checks 50 seeds for connected winding layouts, forks, chambers, wet/dry separation, water render/query parity, underwater transitions and buoyancy in a translated cave pocket. The full save regression checks active cave layout identity and position through a real save/reload.

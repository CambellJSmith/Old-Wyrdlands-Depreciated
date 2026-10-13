# Graveyards

Graveyards are deterministic wilderness POIs composed of raised dirt graves and solid, varied stone markers: rounded tombstones, crosses, pointed slabs, stepped slabs, and obelisks. Every cemetery has grounded grey stone perimeter walls with staggered masonry courses and two opposing entrances wide enough for players and NPCs. The walls join the same mesh and scenery collider as the graves.

The existing compass shows nearby undiscovered graveyards; entering a graveyard records its named marker in the persistent exploration map.

A new game begins in **Awakening Graveyard**, beside one empty grave that has burst open. All other graves remain closed. Scattered dirt clumps and larger displaced earth mounds surround the opening, and its headstone is disturbed. The opening is cut into the actual terrain render and collision buffers, with dirt walls and a solid floor. It remains open when terrain regenerates or the player returns.

Saved games retain their existing position. Cemetery positions, headstone shapes, and burst debris regenerate from stable definitions across unloading and floating-origin shifts.

## Composition

- `graveyard_layout.gd`: shared dimensions, grave plots, and the special starting definition.
- `graveyard_sampler.gd`: cached, bounded, deterministic placement and cooperative planning.
- `graveyard_geometry.gd`: one batched low-poly mesh and solid scenery collider per cemetery.
- `graveyard_wall_geometry.gd`: grounded grey masonry appended to the cemetery's existing batch.
- `graveyard_streamer.gd`: bounded near-to-far streaming and floating-origin positioning.
- `starting_grave_terrain.gd`: exact terrain opening, inward dirt walls, and empty pit floor.

Placement rejects water, lava, waterfall gaps, camps, wayshrines, settlements, and unsuitable terrain. Decoration and vegetation sampling share cemetery clearing reservations; generated roads route around those reservations. Background planning uses the existing generation scheduler before scenery sampling.

Terrain clipping preserves the original grid vertices as a prefix for the existing water builder, appends interpolated boundary vertices, and updates triangle indices. The worker and synchronous generation paths use the same final arrays and collision geometry. Only the chunks intersecting the starting opening are clipped.

## Verification

Run from the project root:

```bash
godot --headless --path . --script world/graveyards/tests/check_graveyards.gd
```

The check exercises actual new-game spawning and capsule clearance, one uniquely open grave, pit, headstone, and wall physics, player/NPC capsule passage through both entrances, map and compass POIs, exploration persistence, clearing reservations, deterministic regeneration, cooperative placement parity, worker terrain parity, and floating-origin rebasing.

Existing worker-collision and flat-water regressions also cover the terrain integration.

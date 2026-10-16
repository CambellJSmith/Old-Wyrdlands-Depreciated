# World generation scheduling

The production seamless terrain streamer computes ground and water buffers through two bounded `WorkerThreadPool` slots. Road and ferry searches may occupy at most one slot, reserving capacity for terrain. Jobs own their noise samplers and copied path definitions. They produce plain mesh arrays; mesh uploads, materials, nodes and physics shapes stay on the main thread. Biome cache access is protected by a mutex. The scheduler retains each generator until its task has finished, cancels cancellable samplers before joining them during scene teardown, and then releases the tasks.

Runtime terrain preparation, paths, settlement placement/house geometry, trees/boulders, shrubs, grass maps, NPC route checks, camp placement and shrine placement cooperate through `GenerationScheduler.checkpoint`. The scheduler targets **3 ms of generation work per rendered frame**, including worker result installation. A checkpoint cannot interrupt an individual engine call or candidate check, so this is a soft budget rather than a hard maximum frame time. Nearby terrain preparation starts with highest priority; waiting tickets gain urgency every 120 ms so continually renewed high-priority jobs cannot starve distant terrain or decorations. Disabled world owners wait until resumed.

Terrain, trees, rocks, shrubs and grass never wait for regional road planning. Terrain workers snapshot only completed road masks, and vegetation starts with whatever masks are already available. Finishing a road chunk notifies nearby decoration/flora chunks to regenerate their clear corridors and refreshes the grass map. An update received during placement invalidates that unfinished result and queues a replacement. Thus a cold road cache cannot leave the initial terrain island surrounded by an empty, unchanging world.

Terrain remains queued in rings from the player outward. Initial production spawn collision neighbourhoods use staged workers while movement is held; explicit teleport collision neighbourhoods retain the synchronous safety path. The starting cave and its physical return doors are ready before play begins; later entrance searches are incremental. Finished worker results are discarded when a chunk has left the desired stream set or was already created synchronously. Ordinary base-terrain use without the production seamless worker backend retains the synchronous API and duplicate/stale queue checks.

Paths reject segments outside the chunk before subdivision, cache repeated vertex queries and yield during clipping/assembly. The terrain query service also keeps a bounded 32,768-entry cache of exact height samples shared by placement and ground interpolation. No terrain resolution, road width, density or visual quality was reduced.

Grass builds its next map into a private image. Repeated recenter requests coalesce, and outdated results are discarded. The image, world-space map origin and tile positions update together after the map is complete, keeping the old valid carpet visible while generation runs.

Synchronous generation APIs remain available for editor previews, placement tests and explicit collision-safe setup. Incremental APIs use the same deterministic seeds and geometry rules. Changes to those rules should update both paths; `tests/check_generation.gd` checks equivalent terrain/water arrays, path vertices/colours, town placement/road definitions, decoration transforms and house meshes/collisions. It also checks worker handoff and paused-owner resumption.

Profiler reports now include `generation.main_thread_slices`, `terrain.install_chunk`, active workers, queued slices, completed/stale jobs, budget and largest observed slice, plus worker task elapsed times. Worker times overlap frames and other tasks and must not be summed into main-thread frame timings. These counters reset with the game scene, so compare their changes over a recording.

Checks:

- `godot --headless --path . --script application/streaming/tests/check_generation.gd`
- `godot --headless --path . --script application/streaming/tests/check_scheduler_progress.gd`
- `godot --headless --path . --script application/streaming/tests/check_world_streaming.gd` (use an isolated `XDG_DATA_HOME` for a cold-cache test)
- `godot --headless --path . --script application/save/tests/check_save.gd`

Validation included a 30-second headless full-world capture with no frames above 100 ms, plus a Compatibility renderer smoke test. Headless FPS is not comparable to a rendered gameplay capture. Use `profile start`, follow the same route as the original report, then `profile export` to measure the remaining bottlenecks on the player's graphics hardware.

The continuity regression deliberately blocks the background search slot while checking fresh terrain, actual tree/boulder placements, shrubs/grass, and new chunks after a kilometre of movement. The scheduler regression checks that essential jobs still complete with a blocked search and that low-priority work progresses under a continuously renewed high-priority task.

Static camps, paths and settlement roots update their local positions on `InfiniteTerrain.origin_shifted`, rather than on every rendered frame. The event fires after the dynamic roots, terrain chunks and absolute origin offset have been updated. Suspended NPCs subscribe independently so their local coordinates remain correct when reactivated.

Origin regression: `godot --headless --path . --script application/streaming/tests/run_regression.gd -- application/streaming/tests/check_origin_updates.gd`. The runner loads production scene dependencies first, avoiding the existing equipment preload cycle seen when some standalone test scripts are loaded first. Use an isolated `XDG_DATA_HOME` for integration tests that create saves or road caches.

## Save and collision work

Periodic autosaves and keyboard quick saves capture an encoded point-in-time snapshot on the main thread, then use a separate save worker for JSON serialization, file writes/flushes, parsing and full verification of the temporary and previous saves. No live inventory, health, NPC dictionary or scene node is handed to that worker. Only one transaction may be in flight; periodic requests coalesce and an overlapping keyboard quick-save request reports that it was not accepted. Status changes and notices occur after the task is joined. Explicit `save_slot`, load/reload and shutdown preserve their synchronous completion contracts. Snapshot capture/encoding still costs main-thread time proportional to persisted state; it is not covered by the generation budget.

Inactive terrain bodies detach their physical shape, while retaining the most recently used exact concave shapes. The streamer limits this cache to sixteen inactive chunks in addition to the active physical neighbourhood. Visual chunk unloading releases cache ownership. Returning to a retained chunk reuses the same shape; returning after eviction rebuilds it. Seamless workers additionally expand indexed ground triangles into CPU collision faces, avoiding render-mesh readback at installation and subsequent rebuilds. These face buffers live with the bounded visual chunk set and do not lower collision resolution.

Streamed ground upload, water upload and final node/near-collision installation now pass through shared engine-operation admission. Up to three independent owners may perform an admitted engine operation in one rendered frame when the shared 3 ms budget has enough estimated time remaining. Each owner still performs at most one such operation per frame, preserving staged terrain uploads and physics installation. Recent measured operation costs determine whether another owner can safely use the remaining slice. The in-flight chunk guard remains set until all stages finish. Every resumed terrain stage checks that its coordinate is still desired and was not synchronously replaced. Loading-screen and explicit teleport collision setup retain their immediate safety contract.

Admission prevents several expensive operations from being combined in the same generation frame, but cannot preempt one engine call or guarantee a hard frame maximum. Profiler generation context includes `operation_max_ms` and `operation_overruns` to reveal that remaining limitation. This can increase generation latency while reducing combined per-frame spikes; compare rendered captures on the same route before claiming an FPS improvement.

Additional regressions, invoked through `tests/run_regression.gd -- <script>`:

- `application/save/tests/check_background_save.gd`: detached mutable state, request coalescing, ordering, teardown and failed writes.
- `world/terrain/tests/check_collision_cache.gd`: exact shape identity reuse, inactive physics removal, bounded eviction and actual ground after reactivation.
- `application/streaming/tests/check_staged_install.gd`: multi-frame handoff, collision installation, stale travel cancellation and operation measurements.
- `application/streaming/tests/check_worker_collision.gd`: independently generated ground/water parity with completed road masks, and exact collision output from the original engine mesh path.

CPU collision positions use the same vertex snapping rule as [Godot's TriangleMesh implementation](https://github.com/godotengine/godot/blob/master/core/math/triangle_mesh.cpp), applied once per unique vertex. The parity check detects future engine changes to that rule. This avoids building the mesh-readback TriangleMesh and its separate CPU BVH on the main thread.

## Loading throughput

Seamless height samplers retain the current immutable biome definition privately and reuse it for terrain shaping, mountain uplift, and ground colours. Shared cache locking now occurs at province transitions instead of repeatedly for each vertex. The default stateless biome APIs remain available. A five-chunk CPU benchmark measured median generation at 587 ms versus 678 ms before the change; terrain, water and collision buffers compared byte for byte. This is a local CPU measurement, not an FPS result.

The game also owns a four-model LRU cache for NPC scenes and animation libraries. It warms the common fish-man, pilgrim and weaver resources through ResourceLoader's threaded API during initial world setup. Repeated actors reuse those resources; other models retain synchronous loading on demand. Threaded work is joined on teardown. In a 12-second headless world capture, the worst NPC instantiation fell from approximately 1.50 seconds to 29 ms, and completed terrain chunks increased from 28 to 31. Initial synchronous terrain timing varied and did not show a reliable improvement in that capture. Rendered target-hardware validation is still needed.

Additional checks:

- `application/streaming/tests/check_operation_throughput.gd`: independent operations share available frame budget while preserving per-owner staging, the global operation cap, and exhausted-budget deferral.
- `application/streaming/tests/check_npc_resource_cache.gd`: real threaded model warmup, resource identity reuse, bounded LRU eviction, and teardown.

## Nearby reservations and loading-screen budget

Scenery overlap queries now use bounded candidate-centre filters for camps, wayshrines, graveyards and homesteads. Filters reproduce each sampler's seeded candidate sequence, including the recipe RNG draws that precede homestead positions. They conservatively include late accepted candidates and padded/rotated footprints. Town queries use the candidate-centre envelope plus a conservative exterior radius. Actual POI streaming still evaluates full cells; filtering only avoids plans that cannot affect the requested scenery. The special starting graveyard reservation remains unconditional.

Graveyard and temple foundation checks also avoid preparing upstream camp/shrine/graveyard plans that cannot overlap the individual probe. Decoration preparation skips unrelated wayshrine and cemetery regions. Existing accepted/rejected caches and shared in-flight planning retain their completion semantics.

`LoadingScreen.begin` registers a loading owner with the generation scheduler. While any loading owner exists, the shared CPU slice is 12 ms instead of 3 ms. `finish` and scene teardown remove that owner; multiple owners cannot turn off each other's budget. Expensive operation staging, worker limits and priority aging are unchanged. Profiler reports expose the currently active budget.

New-game startup and exterior save restoration prepare the decoration chunks intersecting a 64 m neighbourhood before releasing the loading screen. The player remains physically held during that preparation, and the scenery wait is capped at three seconds. Interior/dungeon restores skip exterior preparation. Missing coverage after the cap remains concealed by the fog frontier. Pending decoration chunks are ordered by distance from the player's actual position, rather than row order within a ring.

A local 60 FPS headless capture measured the first 85 trees at about 2.1 seconds and four nearby decoration chunks at about 2.75 seconds, versus first trees at about 8.5 seconds before these changes. This is a local CPU/loading measurement, not a rendered FPS claim.

Checks:

- `application/streaming/tests/check_loading_budget.gd`: loading-screen lifecycle, independent owners, idempotence, gameplay restoration and teardown.
- `application/streaming/tests/check_reservation_filters.gd`: late accepted candidates across signed cells, homestead RNG parity, rotated padded footprints and rejection without generating unrelated plans.

## Shared surfaces, worker scenery and persistent chunks

Production seamless terrain now publishes immutable bordered Float64 height grids and exact water-cell levels alongside render and collision buffers. Loaded terrain queries and vegetation workers reuse those samples. Height queries between lattice points retain the original procedural evaluation; grounding still follows the original triangle interpolation. Snapshots are released with unloaded chunks, while submitted workers retain their private references until completion.

`WorldChunkCache` stores plain binary terrain/water/collision buffers, landmark reservation shapes and deterministic tree/rock placements under `user://world_chunks/<fingerprint>/`. Checksums, schema versions, world seed, engine version and dependency-specific generation-source hashes protect reuse. Objects and game saves are never deserialized. Missing, damaged or outdated entries regenerate. Writes use a mutex and atomic replacement; all source-version directories share a limit of 1,024 entries and 256 MiB, with an 8 MiB per-file ceiling. Eviction removes oldest written entries. Export builds without readable generation sources must bump the explicit cache version when generation rules change.

Geography is cached independently of roads. Chunks with no completed road segments reuse their colour buffers directly. Current completed road masks recolour cached ground on load; water and collision geometry remain reusable. The few chunks intersecting the starting grave regenerate the colour channel through the original clipper to preserve interpolated rim colours and dirt pit faces. Decoration and reservation cache keys include completed roads, spawn exclusions and registered landmark providers. Roads completed during worker execution still filter installed scenery through the retained-candidate update path.

Main-thread reservation preparation resolves only candidate regions that can affect the chunk, then exports circles, rotated rectangles and road/access capsules into a 128 m spatial index. The temple provider exposes plain reservation shapes through its existing scene-composed reservation interface. Providers without shape export are sampled at actual scatter candidates before dispatch; their reservation cache is not reused. Workers use only immutable surface and reservation data, private samplers and plain placement rows. Scene nodes, mesh uploads and physics installation remain on the main thread. Custom and legacy terrain backends retain the original cooperative sampler instead of receiving production seamless geography.

Tree and rock visuals install through their own operation admission. Neighbour collision is queued as a separate admitted operation and rechecks current demand after every yield. The player's current rendered chunk activates collision immediately, including when it becomes current during travel. Stale worker results and deleted chunks cannot install scenery or collision after demand changes.

Runtime profiler context includes shared-surface counts, terrain/decoration cache hits, reused height samples, placement worker time, visual/collision installation time and reservation elapsed time. Reservation elapsed time includes cooperative waits; it is not CPU self time. Worker totals overlap frames and must not be added to main-thread frame time.

Checks:

- `application/streaming/tests/check_chunk_pipeline.gd`: exact shared height/water data, signed cells, real worker placement parity, reservation/cache reuse, changed-road overlays including the carved grave, and damaged-cache recovery.
- `application/streaming/tests/check_reservation_index.gd`: rotated homes, town streets, round-ended access paths, city exteriors and padded landmark parity.
- `application/streaming/tests/check_chunk_cache.gd`: concurrent atomic writes, precise binary values, schema rejection and global bounds across source versions.
- `application/streaming/tests/check_decoration_install.gd`: separate visual/collision operations, real tree physics, immediate entry activation and stale worker cancellation.

A final local 60 FPS capped headless capture measured first trees at about 1.8 seconds cold and 0.7 seconds on a repeat load. Eleven decoration chunks reached 680 trees at about 9.7 seconds cold versus 1.9 seconds on repeat load; all eleven repeat placements and reservation indexes came from disk. The cold worker reused 2,357 exact terrain lattice samples. These are local loading measurements, not rendered FPS or target-hardware claims.

## Boulder collision safety

Boulders use solid convex hulls from their near-detail mesh vertices. Each placement's full scale and tilt are baked into those vertices, and the physics shape receives only a translation. This avoids nonuniformly scaled spheres that disagree with the visible silhouette. Hulls are retained per loaded chunk for collision reactivation.

Before a new boulder collider is installed, conservative world-space bounds check the player's capsule. An overlapping collider is deferred until the player walks clear, including on save restoration and road-driven scenery restoration. Only chunks with deferred boulders run the 10 Hz retry check; road removal and collision deactivation cancel pending installation. Bounds follow floating-origin transforms.

`world/decorations/tests/check_boulder_collision.gd` checks all three variants against transformed visual vertices and exercises actual capsule walking/sliding, escape from a newly loaded overlapping rock, subsequent solid collision and road-hidden cleanup.

## Quality-preserving throughput improvements

Rendered-profile follow-up: tree bark and foliage use identical material settings, with their colours carried by vertices. They now share one mesh surface per variant/LOD: 90 surfaces become 48 without changing triangles, normals, colours, density, shadows or LOD distances. All 48 variants/LODs passed exact geometry checks and pixel-identical Compatibility renders. The baked mesh library has been regenerated.

Loading reveals share temporary materials within the same frame and fade phase, and generated reveal shaders are reused by source code rather than Shader resource identity. Different fade start times retain independent state, and authored materials are restored unchanged. Preparation and fade updates now have profiler scopes.

Profiler schema 2 includes previous-frame scopes and render-phase timings alongside slow frames, plus generation counters at recording start. This separates render-submission stalls from gameplay callbacks and prevents lifetime generation counters from being mistaken for capture-local work. Render submission includes engine/driver work; it does not identify shader compilation specifically. Local rendered checks use llvmpipe software rendering and cannot establish Iris Xe FPS improvements.

Camp plans now share one bounded sampler per live terrain on the main thread. Concurrent camp, town and homestead requests await one in-flight result, including rejected plans, using the existing deterministic search and cancellation rules. Worker-owned road/ferry samplers retain private camp caches. All scene consumers use the shared main-thread camp service; independent constructors remain available to reference tests.

Decoration preparation admits at most three in-flight chunks, so one region awaiting a landmark no longer blocks ready neighbouring chunks. Candidate preflight runs the original deterministic density/probability rules before resolving landmark reservations. Accepted placement rules and seeded RNG order are unchanged. Flora uses its own zero-padding shrine reservation profile, immutable exact terrain snapshots and private worker noise samplers. Sparse-flora batches are cached as plain transforms, colours and retained road acceptance values; mesh allocation and road updates remain staged on the main thread. Custom terrain retains the cooperative reference path. Flora preflight itself yields so moving work to workers does not introduce a new main-thread loop spike.

Cemetery construction now checkpoints between plots and wall blocks, then separately admits mesh upload and exact triangle collision creation. It preserves the synchronous mesh arrays, grave counts, stone/dirt colours and snapped collision faces. Only complete valid roots are published. Neighbour decoration collision installs eight placements per admitted operation. Current-chunk collision completes immediately on entry, checked each physics frame, and boulder overlap deferral remains active.

Cache fingerprints are partitioned into terrain, reservation, placement and flora outputs. Terrain does not depend on house or decoration mesh code. Placement identity records tree species/variant definitions and boulder variant count rather than invalidating all terrain for collider implementation changes. Relevant terrain and clearing rules still invalidate every dependent output. All namespaces retain the existing global disk bounds.

New-game and exterior save restoration await the existing terrain worker/installation pipeline for all nine spawn collision chunks, keeping the player held. Ordinary distant terrain admission waits until that neighbourhood is complete. The synchronous API remains available for custom fixtures and teleport safety.

Checks added or extended:

- `check_quality_optimisations.gd`: one search per concurrent landmark cell, rejected-plan reuse, seeded camp parity, exact staged cemetery arrays/faces and dependency-specific cache invalidation.
- `check_flora_worker.gd`: cooperative preflight parity, real worker/cache parity for all sparse species, transforms, colours and road thresholds across signed cells.
- `check_startup_workers.gd`: asynchronous startup, all nine collision chunks installed before return, player held and no synchronous terrain generation.
- `check_decoration_install.gd`: neighbour collision spans multiple admitted frames, with immediate current-chunk activation and stale worker cancellation.

Final sequential 24-second headless captures (fresh cache, then repeat cache; movement by 1 km at 16 seconds) showed 21 decoration chunks and three sparse-flora chunks at 16 seconds on the cold run, versus 11 and zero in the audit baseline. The repeat run had 40 decoration chunks at 16 seconds. The maximum admitted operation was 20.5 ms cold and 22.0 ms repeat, versus 119.3 ms in the original cold audit. Cold first decoration appeared at 2.10 s versus 2.24 s before. Repeat first decoration took 1.35 s versus 1.00 s before: staging startup work improves responsiveness and later throughput, but adds some warm-start latency. Main-thread generation totals complete different amounts of world work and are not direct CPU speedup ratios. These are local CPU/loading measurements, not rendered FPS claims; individual LOD operations can still exceed the 3 ms soft budget.

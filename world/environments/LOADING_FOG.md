# Loading fog frontier

The game composes `LoadingFogFrontier` alongside world streaming. It uses the existing depth fog, without volumetric fog or another rendering pass. DayNightCycle continues to own fog colour and light energy. The world Environment is local to its scene instance, so fog settings do not leak between game sessions.

Fog starts fully opaque by 32 m, beginning around 5 m. Every 0.12 seconds the controller measures the horizontal distance to the closest missing terrain or decoration chunk in all directions. Fully prepared empty decoration chunks count as ready. New decoration chunks get a 0.7-second grace period for their dither reveal to complete. Arrival tracking uses weak references and removes unloaded coordinates.

The frontier aims 32 m inside that coverage boundary. As coverage expands, fog recedes over a 1.8-second exponential response and its depth curve becomes gentler near the player. Retraction responds in 0.18 seconds; a safety clamp immediately conceals gaps after sudden unloading or teleports. Coverage is conservative and circular, so rotating the camera does not make fog pulse in response to a hole behind the player.

Full loading retains a fog frontier at no farther than 640 m or 84 percent of the active camera's far distance, whichever is smaller. Reducing camera range immediately brings that limit inward. Floating-origin shifts preserve absolute coverage calculations. Fog does not lower far-boundary opacity: the distant edge stays hidden while the expanding transition band makes the nearby world clearer.

Building interiors restore the authored world fog while exterior terrain is suspended. Dungeon camera environment overrides are untouched. Returning outside restarts a close frontier and evaluates current coverage. Teardown restores the original fog properties.

Validation:

```sh
godot --headless --path . --script world/environments/tests/check_loading_fog.gd
godot --path . --rendering-method gl_compatibility --script world/environments/tests/check_loading_fog_render.gd
```

The first check exercises loading coverage, terrain without trees, reveal grace, smooth retreat, unloads, travel, camera range changes, rebasing, indoor/dungeon suspension and restoration. The rendered check verifies immediate visibility, concealment of distant scenery, reveal after loading, and renewed concealment after coverage disappears.

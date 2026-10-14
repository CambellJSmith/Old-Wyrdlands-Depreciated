# Main Menu

The project starts at `main_menu.tscn`. The world scene is instantiated only after confirming New or an explicit saved-game choice. The top-level actions are Continue, New, Load, Credits, and Quit. No mod browser, storefront, account login, or network dependency is included.

The dark composition uses an original Wyrdlands emblem, a small animated mist shader, native focus styling, and original synthesized ambience and selection feedback. No Skyrim artwork or soundtrack is included. Ambience is synthesized once into a reusable native audio resource, rather than generated during menu frames.

New creates a named isolated playthrough without overwriting previous progress. After confirmation, fresh playthroughs enter `application/ui/intro/intro_video.tscn`, which plays the native Godot Ogg Theora copy at `media/Wyrd.ogv`, preserves the decoded source aspect ratio, permits deliberate keyboard/controller/mouse skipping after a short confirmation guard, and then continues the staged new-game request into the world. Continue and Load bypass the cinematic and use the same asynchronously validated newest-first catalogue. Damaged saves remain visible for deliberate management; verified recovery copies are identified in the details. Manual saves may carry compact previews. Existing root current/quick saves remain accessible.

`pause_menu.tscn` is composed into the existing game scene. Escape / Button_Start opens it only while ordinary fully loaded gameplay owns input. It pauses simulation, exposes manual saving and the shared browser, and provides persistent supported settings and help. Save-before-title and save-before-desktop failures keep the running world available. Settings apply shared mouse/controller sensitivity, inverted look, periodic save scheduling, and separate audio buses.

Presentation lives in `.tscn` scenes and `menu_theme.tres`; controllers do not build widget trees at runtime. `save_catalogue.gd` owns detached validation and constrained file management. `save_format.gd` and `world_generation_identity.gd` keep validation independent from streamed terrain and actor dependencies. `game_session_request.gd` carries and consumes one explicit title-to-world request without adding an autoload.

Run these checks in a complete checkout:

```bash
godot --headless --path . --script application/ui/main_menu/tests/check_main_menu.gd
godot --headless --path . --script application/ui/main_menu/tests/check_pause_menu.gd
```

The fixtures create and clean unique disposable playthroughs. They cover primary/backup deduplication, recovery, precise newest-save ordering, constrained deletion, empty views, new-game refusal, the authored intro route and native video resource, credits, settings sizing, real pause ownership, manual saves, startup intent consumption, and verified save-before-title transition. A display-backed main-menu check also writes internal review captures under `/tmp`.

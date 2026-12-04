# Oddity Launcher integration (manifest v5)

## Architecture

- `application/ui/main_menu/shared_settings.gd` is the canonical `SharedSettings` class. It keeps unknown keys, including `[launcher] menu_style`.
- The `OddityManifest` autoload (loaded before `Music`) loads and applies settings at startup, saves each change immediately, and owns focus behaviour, brightness, 3D resolution scale, stick deadzone and prompt text.
- `MenuSettings` mirrors shared look settings for gameplay. Only autosave preferences remain in `user://settings.cfg`.
- `default_bus_layout.tres` supplies `Music`, `Effects` and `Speech`.

## What applies

| Setting | Consumer |
| --- | --- |
| Window size, display mode, monitor, VSync, frame limit (hidden while VSync is on) | Shared service |
| 3D resolution scale | Root viewport `scaling_3d_scale` |
| Brightness | Full-screen pass above game UI (native dialog windows are not tinted) |
| Master, Music, Effects volume, mute when unfocused | Buses: score and ambience on Music, menu clicks on Effects |
| Speech volume | Introduction film. Its single mixed soundtrack (narration, effects, score) plays on Speech |
| Mouse and controller look sensitivity, invert Y, controller deadzone | Player look and all stick actions |
| Controller vibration and strength | `OddityHaptics` (see Vibration) |
| Button prompts | Title hints, interaction hints, door labels, menus, help and control guide; refreshed live |
| Subtitles, subtitle size, sound captions | Introduction film (the only voiced dialogue). NPC conversations are text only |
| Reduce motion | Underwater wobble, title mist, credits auto-scroll |
| Flash reduction | Softens highlights in the introduction film |
| Pause when unfocused | Freezes the world or film; focus return resumes only a pause that focus loss caused |

## Not applicable

Screen shake (no camera shake), language (no translations). These have no settings rows and their stored values are preserved. There is no online play.

## Vibration

All rumble goes through `application/ui/main_menu/oddity_haptics.gd` (`OddityHaptics`), which follows Controller Vibration and Vibration Strength (both in Settings, applied and saved at once, with a sample pulse) and falls silent on pause and focus loss. Only the local player's events rumble.

- Movement: jumps, landings scaled by fall speed, footsteps and sprinting, fast-fall wind, splashes, swimming strokes, climbing grips, ferry rides, exhaustion.
- Combat: swings and impacts distinct by weapon family and weight, clinks on scenery or wards, ambush strikes, spell charge, release and fizzle, boulder growth, projectile hits, distance-scaled blasts, damage taken, curses, low-health heartbeat, death, kills and notable kills.
- World: weapon changes, healing, level readiness, level-ups, skills, food, spell learning, chests, loot and pickups, trades and lessons, doors and city gates, wayshrines, temple beacons, resting, quest messages, siege alarm and victory, zombie ambushes.
- Menus: a light tick on controller focus or selection movement and a tap on confirm; mouse and keyboard use is silent.

## Pause menu

Escape / Start opens the themed System menu during gameplay. It keeps Resume, Save, Load, Settings, Help, Main Menu and Quit To Launcher. Quit saves, starts `<installation>/OddityLauncher.exe` (three directories up from `games/<app id>/Game.exe`) and closes only if that succeeds. Inventory, map, spellbook, wait, loot, conversation and shrine screens close with Start; level-up and skill screens must be finished before pausing.

## Control changes

- `I` `J` `K` `L` are now right-stick look.
- Inventory moved from `I` to `F`, spellbook from `K` to `G`, skills / map recentre from `L` to `U`.
- Controller A and B now also confirm and cancel native dialogs, lists and menus.
- Start also closes conversations and the shrine travel list.
- Settings no longer have an Apply button.

## Not verified

The Windows launcher handoff, real focus events, physical controllers and vibration feel and the on-screen appearance of brightness, resolution scale and flash softening need a real Windows or display session. Subtitle and caption timings were measured from the film's audio spectrum and prompt metadata, not checked by ear.

## Testing note

Run tests from a scratch copy with `addons/godotsteam` removed and isolated `XDG_CONFIG_HOME` / `XDG_DATA_HOME`. The `-s` test scripts for the menus and controller do not compile because autoload names are unavailable at that point (already true before this change); they pass when run as scenes.

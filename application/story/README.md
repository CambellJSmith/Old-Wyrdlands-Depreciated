# Mysterious Locket story

Fresh games already receive one Mysterious Locket from `StartingInventory`. The
story does not grant, rename, consume or replace it.

Opening a successful conversation with three distinct ordinary settlement
residents unlocks **Show The Locket: Do You Know This Symbol?** on the third
resident's first topic page. Town residents include the generated human and orc
residents (`resident`, models 0–2); city residents use `city_peasant`. Travellers,
campers, isolated homesteaders, guards, royalty, ghosts and wizards do not count.
The original third resident retains the option if the player walks away, visits
another resident, enters a house, streams the NPC out, or saves and reloads.

Selecting the option directs the player to a wizard in town. A settlement wizard
(`resident` or `city_wizard`, wizard model) then offers the same root action and
recognises the mark as that of **Cambell**, a forgotten god now regarded as an old
myth. The player must still carry the locket to show it. Each answer advances the
story once, removes its consumed option, and leaves normal dialogue, spell
lessons, recruitment and bounties available.

`LocketStory` is a scene-owned service with no processing loop or autoload state.
It owns actor eligibility and authored story replies. `LocketStoryState` owns the
four ordered stages and at most three stable `npc_id` strings; it also validates
plain save data without loading scenes. `DialogueInteraction` only notifies the
service after a conversation opens, composes its root action, and displays its
answer. The shared casual dialogue catalogue and graph remain untouched.

`SaveSystem` captures `locket_story` through the existing codec and restores it
synchronously during startup. `SaveFileJob` rejects invalid stages, duplicate or
oversized identities, and inconsistent stage/count combinations before replacing
runtime state. Missing story data in older saves starts fresh; new playthroughs
also reset progress. No save envelope version change is needed.

Run the regressions with Godot 4.7 after importing the project:

```sh
godot --headless --path . --script application/story/tests/check_locket_story_state.gd
godot --headless --path . --script application/story/tests/check_locket_story.gd
```

The first checks progression and JSON validation. The second uses real actors,
inventory, authored buttons and save files, rebuilding the game between stages.
It follows the existing dialogue tests by overriding only the dummy display's
mouse-capture readiness check. Physical keyboard/controller and visual layout
checks still require an interactive run.

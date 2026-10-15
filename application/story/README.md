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
myth. The wizard explains that Cambell’s temples are royally protected and sends
the player to a city castle to ask its king for permission. The player must still
carry the locket to show it. Each answer advances the
story once, removes its consumed option, and leaves normal dialogue, spell
lessons, recruitment and bounties available.

The king initially refuses. A guard physically runs into the castle and warns
the king and player of zombies attacking the town. The king orders the player
and his guards to defend it. Closing the warning starts the orders just as
selecting **To The Gates!** does. Outside that city's gate, eighteen zombies
fight its six original knights using native combat, health and loot records.
All eighteen must die before a surviving knight approaches the player and asks
them to report the city safe. If no knight survives, a relief knight brings the
report. Returning to the same king grants royal permission and thanks. He also
assigns his living courtyard shadow ninja to accompany the player, setting their
affection to at least 176 (one point above the shared recruitment threshold). If the original shadow has died, a replacement royal
shadow takes the assignment. The player recruits them through the usual party
invitation; assignment does not automatically join the party. Assigned
shadows use the same strict affection-above-175 rule as every other recruit.
Existing saved assignments receive the correction once; later affection losses
are preserved.
The assignment, affection and subsequent party membership use the NPC's existing
save record, and later conversations do not reset affection.

Every Cambell sanctuary has a stone doorway boarded with nailed wooden planks
and crossed braces until royal permission is granted. Its separate solid door
collider prevents entry, while the surrounding roofless sanctuary walls prevent
simply walking around the boards. Granting permission clears both visible boards
and collision on all loaded temples. Newly streamed temples read current quest
permission; restoring an earlier save reinstates the barricades. No per-temple
unlock state is saved. Completed legacy discoveries retain their granted access.

Each temple has a central stone-and-bronze podium with a blue crystal. After
royal permission, looking at it within three metres offers **Awaken Temple
Podium** through the normal Interact control. Activation creates a permanent blue
beam extending into the sky. Repeated interaction cannot duplicate or switch it
off. `TempleBeacons` owns active beams independently of streamed temple roots,
so leaving the area does not remove them. Absolute positions and stable temple
identities save in the optional `temple_beacons` field; loading restores every
beam, floating-origin shifts rebase them, and a new game starts with none.

The first three distinct awakenings now reveal a main-quest chapter. At the
first beam, the locket grows warm and a voice whispers **You remembered**. The
first account depicts Cambell as a healer; the second calls his protection
tyranny; the third depicts a prisoner betrayed by the first king. Repeated
visits do not count, and later beams remain permanent without repeating these
three accounts. A recruited shadow companion notices distant watchers; without
one present the narration describes the figures directly. Two neutral native
shadow actors watch the first temple and retreat if approached.

Town wizards gain a root dialogue action after the first awakening. They reveal
an ancient royal decree erased Cambell's name and sealed his temples, and explain
that three awakened temples let the locket reach him. The original king can then
confirm he inherited the protection order without its explanation. After all
three awakenings and the wizard's counsel, an awakened podium offers **Listen To
Cambell** while the actual locket is carried. Cambell answers once, leaving the
protector-or-prisoner question unresolved. Wizard dialogue remains available to
review the accounts and progress.

`CambellAwakeningState` saves at most three temple identities, counsel, communion,
the first beam position, watcher completion and unrest timing/sequence in the
optional `cambell_awakening` field. Existing activated-beacon saves migrate into
the chapter. `StoryMessage` presents scrollable narration, pauses combat while
it is read, and restores input on dismissal. `CambellUnrest` admits real zombie
ambushes on offscreen, loaded, dry ground during eligible exterior gameplay.
The interval falls from 240 to 150 to 90 seconds across the three awakenings;
unfinished fights and menus postpone further attacks. At most three living
zombies attack per admitted wave, with bounded corpse retention. Native health,
combat and loot persistence remain authoritative. The chapter introduces no
symbols inside zombie armour.

Temple discovery advances the story only after permission. Visiting a temple
early still records it on the exploration map; granting permission reconciles
those existing markers without requiring another discovery event. Legacy saves
already at `TEMPLE_FOUND` keep their discovery and receive grandfathered permission.

`LocketStory` is a scene-owned service with no processing loop or autoload state.
It owns actor eligibility and authored story replies. `LocketStoryState` owns the
locket and temple stages and at most three stable `npc_id` strings; it also validates
plain save data without loading scenes. `DialogueInteraction` only notifies the
service after a conversation opens, composes its root action, and displays its
answer. The shared casual dialogue catalogue and graph remain untouched.

`RoyalPermissionState` owns the bounded royal progression, king/city identity,
gate position, defeated zombie indices and actor positions. `RoyalSiegeDirector`
coordinates court interruption, deployment, markers and reporting.
`RoyalSiegeActor` supplies opposing combat sides without changing generic NPC
combat. `RoyalApproach` moves messengers through native collision;
`RoyalBattlePlacement` checks terrain, water and capsule clearance and uses the
existing bounded household path planner for the reporting knight. Castle guards
retain their original stable identities and resume castle life on return.

`SaveSystem` captures `locket_story` through the existing codec and restores it
synchronously during startup. `SaveFileJob` rejects invalid stages, duplicate or
oversized identities, and inconsistent stage/count combinations before replacing
runtime state. Missing story data in older saves starts fresh; new playthroughs
also reset progress. Royal stages, deaths and positions round-trip through the
same codec, while wounds and loot use the existing NPC session records. Reopening
a partial battle never resurrects killed zombies. No save envelope version change is needed.

Run the regressions with Godot 4.7 after importing the project:

```sh
godot --headless --path . --script application/story/tests/check_locket_story_state.gd
godot --headless --path . --script application/story/tests/check_locket_story.gd
godot --headless --path . --script application/story/tests/check_royal_permission_state.gd
godot --headless --fixed-fps 60 --path . --script application/story/tests/check_royal_battle_placement.gd
godot --headless --fixed-fps 60 --path . --script application/story/tests/check_royal_siege.gd
godot --headless --fixed-fps 60 --path . --script world/cambell_temples/tests/check_temple_beacons.gd
godot --headless --path . --script application/story/tests/check_cambell_awakening_state.gd
godot --headless --fixed-fps 60 --path . --script application/story/tests/check_cambell_awakening.gd
```

The first checks progression and JSON validation. The second uses real actors,
inventory, authored buttons and save files, rebuilding the game between stages.
The royal integration additionally covers the running court guard, all battle actors,
mid-battle game reconstruction, wounds, victory reporting, a replacement relief
knight after every defender dies, and the royal warrant. The placement test checks
real obstacle detours and rejects flooded or blocked spawn points.
It follows the existing dialogue tests by overriding only the dummy display's
mouse-capture readiness check. Physical keyboard/controller and visual layout
checks still require an interactive run.

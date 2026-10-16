# NPC Monster Bounties

Any living NPC who supports conversation can offer a local monster bounty through **Any Local Bounties?**. Accepting adds a hunt marker without revealing unexplored terrain. The first subsequent visit within 35 metres materializes a hostile demon, zombie, werewolf or vampire on loaded, dry, physically clear ground. The player must kill that target, then return to the original issuer for the quoted coin reward.

Werewolf and vampire targets appear only at night (18:00 inclusive to 06:00 exclusive). Daytime visits have a 1-in-10 chance per target per in-game day of meeting the same target as a peaceful human. The deterministic roll survives repeated visits and reloads. The human says the issuer hates him and is falsely accusing him. At dusk, a nearby human transforms in place and becomes the hostile bounty target; any conversation closes and returns player controls. Distant humans retire, and dawn retires monsters. Both forms retain the same wounds and inventory. Killing the human does not complete the monster bounty.

Each NPC has one stable contract. Declining leaves its terms unchanged. Up to eight unfinished hunts or returns can coexist. Sites are sampled 250–600 metres from the issuer’s exterior location; indoor sources use the retained exterior map location. Wounded targets keep their identity, health and inventory across retirement and JSON saves. An unrelated actor or environmental kill earns no reward; leaving and revisiting starts a distinct attempt.

Rewards use the existing atomic inventory exchange: a full inventory leaves the reward pending, and successful payment can never repeat. Original roadside issuers retain their persistent identity and inventory when ordinary encounter streaming retires them. Nearby return recovery respects normal population identity checks and never revives a dead issuer. Indoor populations retain their ordinary pocket-space spawning.

The director checks only unfinished contracts twice per second, suspends during menus and interior travel, and retires distant actors. Placement, journal validation, player-focused combat and runtime ownership are separate components. Older saves without bounty data remain valid.

## Verification

Run with the scene-first regression loader:

```sh
godot --headless --path . --fixed-fps 60 --script res://application/streaming/tests/run_regression.gd -- actors/npcs/bounties/tests/check_bounties.gd
godot --headless --path . --fixed-fps 60 --script res://application/streaming/tests/run_regression.gd -- actors/npcs/bounties/tests/check_bounty_game.gd
```

The native fixture covers conversation families, consent, map hints, physical spawning and hostility, persistent wounds, kill attribution, original-source rewards, roadside recovery and streaming deduplication. The full-game fixture writes and reloads real save files through accepted, earned and paid states, including legacy compatibility.

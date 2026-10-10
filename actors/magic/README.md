# Shared Magic

Players and NPCs use `MagicCaster`, `MagicEffects`, the same immutable spell catalogue, and the same impact rules. Physical weapons remain independently equipped.

## Player Controls

| Action | Keyboard | Controller |
| --- | --- | --- |
| Cast Selected Projectile Spell | Q | R1 |
| Cast Selected Self Spell | R | L1 |
| Open Spellbook | K | D-Pad Up |
| Close Spellbook | Escape | B / Start |

A new player knows Fire Bolt and Mend as abilities. Physical starting inventory still contains only the mysterious locket. The spellbook shows all supported spells, their actual costs and timing, owned tomes, and learned/selected abilities. Learn from an owned tome in the spellbook or activate its Books inventory row. Learning consumes one tome; already known spells never consume duplicate books. New loot records can include one deterministic spell tome; previously saved loot is not rerolled.

## Spells

| Spell | Delivery | Mana | Effect |
| --- | --- | ---: | --- |
| Fire Bolt | Projectile | 12 | 18 Damage; Burning 3/Second For 4 Seconds |
| Frost Shard | Projectile | 14 | 14 Damage; Half Movement Speed For 5 Seconds |
| Arc Spark | Projectile | 18 | 22 Damage; Drain 18 Mana |
| Venom Dart | Projectile | 16 | 4 Damage; Poison 4/Second For 8 Seconds |
| Siphon Orb | Projectile | 22 | 24 Damage; Heal Caster For Half Actual Health Removed |
| Mending Orb | Projectile | 18 | Restore 32 Health To Living Actor Struck |
| Hush Bolt | Projectile | 24 | Interrupt Preparation; Silence For 4 Seconds |
| Sun Lance | Projectile | 28 | 38 Damage |
| Mend | Self | 18 | Restore 35 Health |
| Regrowth | Self | 24 | Restore 6 Health/Second For 8 Seconds |
| Ward | Self | 25 | Absorb 45 Damage; Expires After 12 Seconds |
| Stone Skin | Self | 20 | Reduce Damage By 35% For 15 Seconds |
| Haste | Self | 18 | Multiply Movement Speed By 1.35 For 15 Seconds |
| Purify | Self | 16 | Remove Burning, Poison And Frost |
| Second Wind | Self | 15 | Restore 45 Player Stamina |
| Focus | Self | 20 | Bonus 5 Mana/Second For 10 Seconds |

Costs are charged only when preparation completes and delivery succeeds. One prepared spell and one shared recovery timer belong to each actor. Preparation is interrupted by silence, death, menus, suspension or travel. Silence prevents all casting, including Purify. Mana recovers at 6/second after a 2-second delay following expenditure or hostile resource loss. Focus obeys that delay and its actual remaining duration. Player developer protections remain authoritative.

## NPC Behaviour

Actual NPC fantasy forms determine innate loadouts independently from dialogue's human compatibility classification:

- Wizards: Fire Bolt, Frost Shard, Arc Spark, Mend, Ward, Focus.
- Demons: Fire Bolt, Venom Dart, Ward.
- Ghosts and shadow people: Frost Shard, Hush Bolt, Ward.
- Vampires: Siphon Orb, Mend.
- Ordinary humans and orcs: Mend.

NPCs make spell decisions through existing hostile-target selection and combat cadence. They heal meaningful missing health, apply an absent ward, use Focus when mana is low, and choose an affordable ranged attack. Their mana is finite; exhaustion or silence returns them to physical combat. `learn()` and `request_cast()` support authored NPC abilities, including explicitly targeted friendly Mending Orbs. Second Wind requires the player's existing stamina resource; NPCs have no separate invented stamina pool.

## Effects, Physics And Persistence

Each lasting effect kind has one refreshable instance per actor. Stronger potency wins, refresh extends duration, and the existing periodic tick phase remains intact. Stone Skin reduces damage before Ward absorbs it. Both affect ordinary weapon damage and magical damage through the existing health model. Siphoning heals only from actual removed health. Dead actors cannot be healed or acquire statuses; death clears active effects. Restored damage-over-time retains primitive attacker identity for attribution.

Projectiles sweep a finite-width sphere across their entire physics-frame motion, including launch overlap. The first physical blocker receives the impact; actors can intercept spells, walls stop them, and thin cover is not skipped by fast travel. Projectiles inherit exterior floating-origin rebasing or interior ownership, expire after a short lifetime, and cannot follow a caster into a different coordinate space.

Known spells, selected slots, mana, recovery timing, and active effects persist through saves and NPC streaming. Old saves receive compatible innate defaults. Pending preparation and live projectiles are transient and are not replayed after loading. Suspended/streamed-out NPC magic time is frozen rather than simulated offline.

Idle full-resource casters disable physics processing. NPC decisions reuse existing target indexing, active projectiles have a shared scene cap, and optional emissive feedback uses cached materials and bounded short-lived low-poly meshes without dynamic lights or particle systems.

## Verification

`tests/check_magic.gd` covers cast timing, resources, status rules, real swept interception/cover, protection, life theft and primitive persistence. `tests/check_magic_npc.gd` covers actual NPC combat decisions, resource fallback, pacification, friendly projectile healing, immediate silence interruption, delivery caps and travel isolation. `tests/check_magic_game.gd` covers the actual game, native spellbook and inventory learning, seeded tome reachability, player/NPC effects, save/load, streaming and weapon coexistence.

Headless tests exercise actual native scene layout and handlers. Rendered appearance, gamepad hardware interaction and balance still need playtesting.

# Shared Magic

The catalogue contains thirty learnable spells. Players and NPCs use `MagicCaster`, `MagicEffects`, the same immutable spell catalogue, and the same impact rules. Physical weapons remain independently equipped.

## Player Controls

| Action | Keyboard | Controller |
| --- | --- | --- |
| Cast Selected Projectile Spell | Q | R1 |
| Cast Selected Self Spell | R | L1 |
| Open Spellbook | K | D-Pad Up |
| Close Spellbook | Escape | B / Start |

A new player knows Fire Bolt and Mend as abilities. Physical starting inventory still contains only the mysterious locket. The spellbook shows all supported spells, their actual costs and timing, owned tomes, and learned/selected abilities. Learn from an owned tome in the spellbook or activate its Books inventory row. Learning consumes one tome; already known spells never consume duplicate books. New loot records can include one deterministic spell tome; previously saved loot is not rerolled.

Peaceful wizard conversations provide a second acquisition route without inventing another spell state. An individual wizard can offer one canonical spell the player does not yet know for an explicit coin price. The advertised spell and fee remain stable for that wizard until learned, declined offers can be reconsidered, insufficient funds never remove coins, and acquiring the advertised spell elsewhere refreshes the offer rather than charging for duplicate knowledge. A successful paid lesson calls `MagicCaster.learn()` directly, so learned-state persistence, spellbook visibility and selection behavior are identical to tome learning. Wizard lessons do not create or consume physical tomes.

## Spells

**Raise Boulder** is a learnable held spell. Equip it through the Spellbook and hold the ordinary Primary Attack control. After its preparation, one rounded solid rock forms on the upward-facing surface under the camera aim, within 40 metres. Its base and width stay fixed while it grows at 1.5 metres per second. Creation costs 10 mana; accepted growth costs another 8 mana per second. Releasing the control stops growth, leaving the solid rock for 90 seconds. Growth is capped at 12 metres and stops before the full next hull would overlap an actor, wall or ceiling. Failed placement or denied growth spends no mana. At most 12 summoned boulders exist across the active scene.

Ordinary tome loot and wizard lessons can teach this spell. The Spellbook labels it Channel and displays both initial and sustained costs. Weapon/spell switching, gameplay menus, silence, death, focus loss and travel end held growth. Existing completed stone inherits the actual room lifetime or exterior floating-origin root. Completed constructs are temporary scene objects, like spell projectiles, and are not serialized into world saves; learned and equipped spell ownership uses the existing save format.

The construct scene owns native stone mesh, exact convex hull and one expiry timer. Shared rounded geometry is built once; only each growing stone's private hull changes. Idle completed stones run no physics callback. `boulder_spell_channel.gd` owns aim and channel state; `spell_boulder.gd` owns physical growth and expiry; `boulder_spell_geometry.gd` owns immutable appearance. Run `godot --headless --path . --fixed-fps 60 --script application/streaming/tests/run_regression.gd -- actors/magic/tests/check_boulder_spell.gd` for native targeting, channel, collision, mana, interruption, rebasing, limits and lifetime checks.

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

| Entangling Seed | Projectile | 18 | Root Movement For 3 Seconds; 3 Impact Damage |
| Withering Hex | Projectile | 20 | Reduce Weapon And Spell Damage By 45% For 9 Seconds |
| Brittle Curse | Projectile | 22 | Increase Damage Taken By 40% For 8 Seconds |
| Null Orb | Projectile | 24 | Remove Beneficial Magic; Keep Harmful Curses |
| Mage Leech | Projectile | 20 | 8 Damage; Transfer Up To 25 Actual Target Mana |
| Renewal Orb | Projectile | 22 | Grant Recipient 5 Health/Second For 8 Seconds |
| Aegis Orb | Projectile | 24 | Grant Recipient 40 Absorption For 12 Seconds |
| Cleansing Orb | Projectile | 18 | Remove Harmful Magic From Recipient, Including Silence |
| Chain Lightning | Projectile | 32 | 20 Damage; Up To Two Nearby Jumps With Fading Damage |
| Starburst | Projectile | 30 | 22 Direct Damage; Nearby Explosion With Distance Falloff |
| Thunderclap | Self | 28 | Caster-Safe Nearby Damage With Distance Falloff |
| Battle Trance | Self | 24 | Increase Weapon And Spell Damage By 35% For 12 Seconds |
| Blood Pact | Self | 8 | Pay 20 Health To Restore 35 Mana Before Cast Cost |
| Leeching Mark | Projectile | 26 | Drain 4 Health/Second For 8 Seconds; Heal From Actual Damage |

Costs are charged only when preparation completes and delivery succeeds. One prepared spell and one shared recovery timer belong to each actor. Preparation is interrupted by silence, death, menus, suspension or travel. Silence prevents all casting, including Purify. Mana recovers at 6/second after a 2-second delay following expenditure or hostile resource loss. Focus obeys that delay and its actual remaining duration. Player developer protections remain authoritative.

## NPC Behaviour

Actual NPC fantasy forms determine innate loadouts independently from dialogue's human compatibility classification:

- Wizards: Fire Bolt, Frost Shard, Arc Spark, Mend, Ward, Focus, Null Orb, Entangling Seed, Chain Lightning, Brittle Curse.
- Demons: Fire Bolt, Venom Dart, Ward, Withering Hex, Starburst.
- Ghosts and shadow people: Frost Shard, Hush Bolt, Ward, Entangling Seed, Null Orb.
- Vampires: Siphon Orb, Mend, Leeching Mark, Blood Pact.
- Ordinary humans and orcs: Mend.

NPCs make spell decisions through existing hostile-target selection and combat cadence. They heal meaningful missing health, apply an absent ward, use Focus when mana is low, and choose an affordable ranged attack. Their mana is finite; exhaustion or silence returns them to physical combat. `learn()` and `request_cast()` support authored NPC abilities, including explicitly targeted friendly Mending Orbs. Second Wind requires the player's existing stamina resource; NPCs have no separate invented stamina pool.

## Effects, Physics And Persistence

Each lasting effect kind has one refreshable instance per actor. Stronger potency wins, refresh extends duration, and the existing periodic tick phase remains intact. Stone Skin reduces damage before Ward absorbs it. Both affect ordinary weapon damage and magical damage through the existing health model. Siphoning heals only from actual removed health. Dead actors cannot be healed or acquire statuses; death clears active effects. Restored damage-over-time retains primitive attacker identity for attribution.

Projectiles sweep a finite-width sphere across their entire physics-frame motion, including launch overlap. The first physical blocker receives the impact; actors can intercept spells, walls stop them, and thin cover is not skipped by fast travel. Projectiles inherit exterior floating-origin rebasing or interior ownership, expire after a short lifetime, and cannot follow a caster into a different coordinate space.

Known spells, selected slots, mana, recovery timing, and active effects persist through saves and NPC streaming. Old saves receive compatible innate defaults. Pending preparation and live projectiles are transient and are not replayed after loading. Suspended/streamed-out NPC magic time is frozen rather than simulated offline.

Idle full-resource casters disable physics processing. NPC decisions reuse existing target indexing, active projectiles have a shared scene cap, and optional emissive feedback uses cached materials and bounded short-lived low-poly meshes without dynamic lights or particle systems.

## Verification

`tests/check_magic.gd` covers cast timing, resources, status rules, real swept interception/cover, protection, life theft and primitive persistence. `tests/check_magic_npc.gd` covers actual NPC combat decisions, resource fallback, pacification, friendly projectile healing, immediate silence interruption, delivery caps and travel isolation. `tests/check_magic_game.gd` covers the actual game, native spellbook and inventory learning, seeded tome reachability, player/NPC effects, save/load, streaming and weapon coexistence. `../npcs/dialogue/tests/check_wizard_lesson.gd` covers paid wizard teaching against the same canonical player caster and physical coin inventory, including exact-price settlement and duplicate-learning protection.

Headless tests exercise actual native scene layout and handlers. Rendered appearance, gamepad hardware interaction and balance still need playtesting.

## Tactical Interactions

Rooting stops voluntary movement without pausing gravity, health effects, attacks or casting. Empowerment and weakness combine multiplicatively and affect actual weapon, spell and periodic damage once. Vulnerability increases incoming damage before Stone Skin and Ward. Personal Purify removes all harmful statuses but cannot be prepared while silenced; another actor can remove silence with Cleansing Orb. Hostile Null Orb strips beneficial effects without curing poison or curses.

Mana theft transfers only resources actually removed from an unprotected target. Life drain heals from actual health loss after shielding. Blood Pact pays health directly so a ward cannot erase its price, refuses lethal sacrifices, and is unavailable with infinite-health protection. Its restored mana is capped before ordinary mana cost is charged.

Chain Lightning starts at the actual struck actor, chooses nearby unobstructed contacts without repeats, fades each jump, and excludes its caster. Starburst also explodes on scenery on the exposed side of the contact surface; area rays respect walls and intervening actors. Thunderclap excludes its caster. These area attacks can hit nearby peaceful actors and provoke them; they do not automatically identify allies. Area impacts and physical cover queries have separate budgets, including crowded fully obstructed scenes.

New NPCs receive their species' expanded innate loadout. Previously saved learned ability sets remain intact; authored ability grants, paid wizard lessons and physical tomes use the same canonical catalogue. Tactical decisions counter wards and empowerment with dispelling, root distant targets, establish absent weakening/draining statuses, and reserve chaining for nearby clusters. Spell learning does not add physical starting items.

`tests/check_magic_variety.gd` exercises the new control, support, curse, resource, periodic drain and real chain/area cover interactions. Existing full-game tests verify every new spell tome can be generated and the expanded catalogue appears in the native spellbook.

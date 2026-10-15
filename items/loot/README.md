# Loot and storage

Look at a chest or dead villager within three metres and press Interact (E / X). The two-column window shows its contents and the player's inventory. Select an item and take/store one or its entire stack; double-click moves one. Escape, Interact or Inventory closes the window. Carrying capacity is enforced for withdrawals. Transfers reject conflicting item definitions and insufficient quantities without changing either inventory.

`LootStorage` is the shared stack model and atomic transfer service. `LootSession` holds seeded initial contents and changed inventories for the current game session. Camps, villages and rare homes have low-poly wooden chests. `LootChest` exposes the inventory and an open-lid visual. The same interface searches corpse belongings.

Villagers now receive the existing `EquipmentHit` melee contract, with 100 health. At zero health they stop walking and animating, lie down and expose their belongings. Their death location, health and inventory survive streaming unload/reload, together with changed chest contents. The save system also retains this state between sessions.

Interaction rays hit walls and terrain first. Opening the interface releases the cursor and suspends player gameplay input; closing restores it. An invalid, hidden or distant target closes the window automatically. Equipment ownership validation automatically unequips the final copy of a stored weapon.

Run `godot --headless --path . --script items/loot/tests/check_loot.gd`. It checks two-way transfers, capacity, quantities, conflicting definitions, UI actions, container reloads, melee death, corpse reloads, interaction rays and wall occlusion. Villager streaming checks cover the composed scene, both NPC models, origin shifts and dungeon suspension.

NPC health uses the same `HealthState` as `PlayerVitals`, exposed through a `DamageableHealth` child named Health. Damage, healing, maximum changes, invulnerability, health ratios and death transitions follow shared rules. Wounds survive streaming. Healing a corpse above zero restores its standing pose and movement and closes corpse-loot access.

Caves contain seeded groups of one to four chests, placed in connected chambers away from both entrances and initial NPC patrol cells. Rewards use the existing coins, bread and equipment pool. Chest footprints remain inside their floor cells and are grounded above the authoritative cave floor. Region, cave pair and dungeon seed identify persistent contents, so returning or saving/loading preserves withdrawals until the unopened-container timer expires. Placement is generated only when the cave is built, with no per-frame scanning.

Run `godot --headless --path . --script world/dungeons/tests/check_cave_loot.gd` for varied layout safety, grounding, stable revisits and reward identity checks. `application/save/tests/check_save.gd` also checks cave reward withdrawals across a complete save/load.

New chest and NPC loot records also draw from the [192-item fantasy goods catalogue](../mundane/README.md). Existing records retain their saved contents; new goods include food, herbs, materials, household clutter, travel supplies, curios and books. The inventory and loot lists share descriptive item tooltips.

Camp chopping-stump axes are now [persistent weapon pickups](../pickups/README.md). Their Take action directly transfers the real Woodsman Axe into inventory; taken axes disappear and remain absent across camp reloads and saves. Chest and corpse interactions continue to use the search menu.

## Unopened container reset

All `LootChest` containers (including camp, house, castle and cave chests) restore
original seeded contents after 24 in-game hours without being opened. Opening even
an empty chest restarts its individual timer. Contents never change while the loot
menu is open, and closing starts a fresh uninterrupted day. Reset replaces the
contents, including any deposited items, rather than adding another loot roll.

`ContainerReset` settles expired contents when inventory is queried, so unloaded
containers need no timers or world-wide scans. Construction registers new timers
without refilling saved contents before startup has fully restored the clock.
The shared `LootStorage` object is retained and its revision changes after refill.
The reset seed uses the same canonical generation as a fresh chest.

`DayNightCycle` tracks monotonic elapsed world hours alongside the visible clock.
Natural time, accelerated time, waiting and bedroll rest all advance it. Cosmetic
console time-of-day changes do not age containers. SaveSystem stores world hours
and per-container visit times; offline real time does not count. Older saves are
compatible and existing containers get a full-day grace period when first adopted.
NPC inventories/corpses, merchant stock and loose weapon pickups are not storage
containers and retain their existing ownership rules.

Run `godot --headless --path . --script items/loot/tests/check_container_reset.gd`
for exact-boundary and midnight checks, open-menu protection, repeat visits,
independent timers, streamed/save-restored stock, real waiting, actual disk
persistence and legacy compatibility.

# Household Routines

Existing town residents, homesteaders and city peasants own deterministic homes. The town and city wizards live in their generated towers; isolated tower occupants use the wizard model. The city king and his six guards share the [royal castle residence](../../../world/castles/README.md), with private beds, throne audiences and day/night watches. City patrol guards retain daytime street routes; town guards and travellers retain their existing routines. Household assignment preserves resident seeds, inventory, health and relationships.

The saved world clock selects sleep, breakfast, outdoor daytime activity, lunch, supper preparation, dinner and varied evening tasks. Wizards also study at home during the day. Residents follow checked exterior paths to their own entrance. In a visited home, the same resident instance walks on actual floor and stair collision to accessible beds, seats, kitchen cabinets, desks and storage. Furniture reservations prevent two inhabitants from using the same bed or seat. Narrow stair traffic has one owner at a time.

Sleeping and seated poses preserve model proportions and adapt interaction collision to the posture. Dialogue, combat and adventuring interrupt domestic behavior and restore standing movement. Room disposal restores original population ownership; recruited companions retain party ownership. Household occupancy, room position, exterior position and activity are stored in the existing NPC record and save codec. Saved sleepers reclaim their mattress on a visit, while the current clock decides the appropriate activity. Deaths inside a home retain room-local corpse coordinates and a safe exterior streaming anchor.

Off-screen homes are not generated to simulate routines. Their existing actors retain logical occupancy and bounded exterior travel; only a visited inhabited room builds a shared floor-and-stair graph. Exterior searches use a bounded heap, cache walkability for the current search and retry blocked entrances at a limited cadence. Existing population limits and distant update cadence remain in place.

Special authored furnishings can provide checked `household_activities` with role,
slot and posture metadata. Reservations keep royal beds and guard bunks assigned
to their owners. Co-residents receive clear arrival positions and can replan a
blocked walk around nearby residents without changing the shared floor graph.

## Components

| Component | Ownership |
| --- | --- |
| `npc_household_identity.gd` | Household assignment and stable entrance identity |
| `npc_household_schedule.gd` | Clock-driven activity selection |
| `npc_household_path.gd` | Bounded exterior path searches |
| `household_interior_navigation.gd` | Shared room floor and stair graph |
| `household_furniture_activities.gd` | Accessible real furniture anchors |
| `household_interior_residents.gd` | Same-instance observation and reservations |
| `npc_household_routine.gd` | Movement, activity and persistent occupancy |
| `npc_household_pose.gd` | Reversible model and interaction poses |

## Verification

Run after project assets have been imported:

```sh
godot --headless --path . --fixed-fps 60 --script res://actors/npcs/households/tests/check_household_navigation.gd
godot --headless --path . --fixed-fps 60 --script res://actors/npcs/households/tests/check_household_ownership.gd
godot --headless --path . --fixed-fps 60 --script res://actors/npcs/households/tests/check_household_life.gd
godot --headless --path . --fixed-fps 60 --script res://actors/npcs/households/tests/check_household_movement.gd
godot --headless --path . --fixed-fps 60 --script res://actors/npcs/households/tests/check_household_lifecycle.gd
```

These run production household components with native geometry and model-free actor fixtures. They cover ownership, connected furniture approaches, actual capsule stair traversal, cooking and meals, sleeping posture, same-instance revisits, exterior departure and return, saved activity, activation, party ownership, death records and expired exterior lifetime. They do not replace a rendered gameplay check of imported model poses.

# Skill constellations

Each completed level grants one skill point after the ordinary Health, Stamina or
Mana choice. The Inner Sky then opens automatically. Continue (or Escape/B) banks
unspent points and advances to the next stat choice if rollover XP can pay another
level. Once no level is ready, the existing L/level-up binding reopens the skill
screen directly.

The map starts with only Awakening, costing one point. Learning it reveals three
constellation heads: Vitality, Endurance and Arcana. Each head forks into resource
capacity and recovery paths, ending in stronger three-point stars. Sixteen authored
stars cost 34 points in total. Head stars cost one point, forks two, and capstones
three. Stars appear only when their parent is learned; prerequisites, points and
one-time purchase checks live in SkillProgression rather than presentation code.

Drag empty sky to pan, use the mouse wheel to zoom, or choose Recenter. Native star
buttons support keyboard/controller focus; offscreen focused stars move into view.
The side panel displays the selected star's actual effect and cost before purchase.
The initial and expanded layouts are built with native 2D drawing and controls.

Maximum-resource bonuses stay separate from base level growth and temporary food
bonuses. Health regeneration, stamina recovery and base mana regeneration use their
corresponding recovery passives. Recovery bonuses add within a family. Stat levels
and skill purchases retain effective resource percentages. Level-up previews include
permanent skill bonuses while excluding temporary food bonuses. NPC magic does not
receive player skills.

Save snapshots retain earned/spendable points and learned IDs. Validation rejects
unknown or duplicate stars, missing prerequisites, fractional/negative points and
inconsistent spending. Loading rebuilds bonuses once rather than replaying purchases.
Existing saves receive banked points for completed levels inferred from the saved
compounded XP requirement; profiles without a historical level cost start at zero.

Checks:

```sh
godot --headless --path . --script actors/player/skills/tests/check_skills.gd
godot --headless --path . --script actors/player/tests/check_leveling.gd
godot --headless --path . --script actors/player/tests/check_ingredient_boosts.gd
godot --headless --path . --script application/save/tests/check_save.gd
godot --headless --path . --script actors/magic/tests/check_magic_game.gd
godot --headless --path . --script actors/magic/tests/check_magic_npc.gd
```

The skill integration covers root/branch growth, prerequisites and spending,
passive maxima/recovery, level percentages/previews, actual stat→star controls,
rollover levels, reopening, pan/zoom/focus, disk restoration without stacking and
legacy/malformed data. Native first-star, expanded and compact renders are also
inspected for readable framing.

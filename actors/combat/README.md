# Shared actor health

`HealthState` is the authoritative health model used by both `PlayerVitals` and NPC `DamageableHealth` components. The default is 100/100, with a positive configurable maximum. Damage and healing clamp to the valid range and return the actual amount changed. Invalid or non-finite amounts are ignored. Increasing the maximum does not automatically heal; lowering it clamps current health. Invulnerability restores full health and prevents damage.

The model exposes health, maximum, ratio, revision, `changed` and `died`. Death fires once per transition from positive health to zero. Healing or setting positive health revives the model. Player vitals delegates all health operations to this model while retaining separate stamina and mana and preserving the existing HUD and developer APIs.

All active villager types have a `Health` child and `get_health_component()`. Melee equipment hits route through this component. The legacy billboard NPC base also attaches the generic component. Villager death and revival handle the visual pose and corpse-loot availability; the health model itself has no rendering or inventory dependency.

Villager health states live in `LootSession` alongside inventory state, preserving wounds and deaths through streaming. The save system serializes these records for persistence between sessions.

Checks: `godot --headless --path . --script actors/combat/tests/check_health.gd`, followed by the loot and villager population checks.

## NPC combat

Every active NPC uses NpcCombat. Affection at or below 10 enables hostility toward players or NPCs. Damage subtracts the actual health lost from the victim's directed affection toward the attacker; environmental damage without an attacker changes no relationship. An NPC that has hurt the actor also becomes a retaliation target when its affection is below the actor's affection toward the player, even above 10. Among eligible living targets, the lowest affection wins; ties retain the current target. Targets are selected every quarter second within 24 metres with line of sight in the same world space; pursuit ends beyond 36 metres. Switching targets cancels pending strikes. Death and inactive streaming also cancel combat. Patrols resume after disengagement.

Armed NPCs select an inventory weapon and use its existing damage, reach and cooldown with dedicated slash, chop or stab motions. They cannot punch or kick while armed. See `actors/npcs/villagers/README.md` for weapon selection and grip details.

NPCs run towards their target at 3 metres/second on safe ground. Cave pursuit follows connected floor cells using bounded breadth-first routes, refreshed twice per second; overworld pursuit uses short dry-ground detours and physics collisions. NPCs avoid water, lava and unsafe slopes.

Only NPCs without a weapon use unarmed combat. Unarmed melee attacks alternate two punches and a kick, using the existing quaternion animations. Punches deal 8 damage after a 0.30-second windup; kicks deal 12 after 0.45 seconds. Attacks have at least 1.4 seconds between starts and wait for the animation to finish. Hits recheck the living target, 1.8-metre reach and unobstructed line of sight at impact. Both players and NPCs use the shared HealthState, so invulnerability prevents damage and affection loss.

Unarmed wizards cast visible low-poly fireballs with an 18-metre attack range, half-second windup and two-second cooldown. Each deals 20 damage and travels at 16 metres/second along its original aim. Swept collision rays stop it at the first wall or character, including friendly NPCs, and retain the caster as the damage source. Armed wizards use their weapon instead.

Checks: `godot --headless --path . --script actors/combat/tests/check_npc_combat.gd` and `actors/combat/tests/check_npc_grudges.gd`.

## Perception Work

Target searches respect their quarter-second interval even when no target exists. Initial search phases are spread across actors. Player-affection changes and direct NPC provocation request an immediate search; dead actors skip perception. A shared spatial index collects actor groups at most once per physics frame and filters by notice distance before social eligibility checks. Spawn, removal and floating-origin shifts invalidate the snapshot.

Regression: `godot --headless --path . --script application/streaming/tests/run_regression.gd -- actors/combat/tests/check_perception_budget.gd`.

## NPC Ragdolls

Death pauses the current animation and preserves the imported visual's world transform, grounding offset and movement. `RagdollCorpse` builds a `PhysicalBoneSimulator3D` with eighteen substantial body parts through `humanoid_ragdoll.gd` and the existing shared anatomy map. Fingers, shoulders and other unsimulated helpers inherit their parent motion without extra physics bodies.

The physical bones are children of their simulator. Translation-locked 6DOF joints connect anatomical pivots after the simulator captures the death pose. Body frames follow the visible limb and character facing; elbows and knees have narrow sideways/twist travel and directional flexion limits measured relative to their bend at death. Spines, necks and wrists have smaller angular ranges than shoulders and hips. The pelvis remains free, with moderate damping and no motors, so gravity still collapses the body naturally. Capsule dimensions use measured world-space bone lengths and shoulder-width torso volumes rather than imported rig units. This preserves the articulated silhouette without claiming soft-body mesh volume preservation. Self-collision exceptions prevent overlapping parts from fighting their joints; terrain and other actors still provide contacts. The old standing capsule and enclosing corpse body cannot hold the skeleton upright.

Each limb keeps the original loot owner. Equipped weapons follow the final modified hand pose, corpse position follows the pelvis for loot reach and persistence, and visibility bounds follow displaced limbs. Grabbing pulls the aimed body part with a bounded spring while the other limbs dangle. Water forces act on immersed limbs. Origin shifts translate the physical bones, revival returns the visual to animation, and streaming removal releases the sibling corpse.

Regression: `godot --headless --path . --fixed-fps 60 --script application/streaming/tests/run_regression.gd -- actors/combat/tests/check_ragdolls.gd`. This loads all thirteen shipped models and checks real multi-frame collapse, independent limb rotation, bounded joint angles after a hand impact, retained torso span, joint attachment, floor contacts, visible skinning, loot ownership, origin translation, revival, repeated death and cleanup. Existing equipment and water gameplay checks cover corpse inventory and water compatibility.

Players toggle crouch with C or controller B during ordinary movement. Crouching lowers the capsule to 1.1 metres, lowers the view, limits movement to 3 m/s, and prevents sprinting/jumping. Standing checks overhead clearance and waits until there is room. Sneaking reduces new enemy acquisition range from 24 metres to 10.8 metres; line of sight and close-range discovery still apply. Acquired enemies retain the ordinary 36-metre pursuit limit. Primary attacks/spell preparation interrupt concealment for three seconds. Swimming, climbing, flight and ferry travel do not grant sneaking concealment. Crouched posture persists through save/load; older saves default to standing.


Stealth awareness belongs to `NpcAwareness`; player noise and concealment belong to `PlayerStealth`. Hostile NPCs build suspicion from visible players in their forward view, with immediate close-range discovery. Quiet sneaking approaches from behind remain possible outside contact range. New sound pulses cause a seven-second investigation of the recorded position, including muffled hearing through cover. Losing sight during pursuit for three seconds leaves a last-seen investigation; failed searches expire and ordinary patrol resumes. Pacification, death and unavailable actors clear awareness. NPC-on-NPC targeting retains its existing rules.

The HUD eye fills with the highest nearby hostile suspicion and turns red on discovery. Outdoor night reduces sneaking visibility to 65%; crouching in dense visible tall-grass patches multiplies it by another 60%. Grass height and concealment share the same absolute-world meadow pattern; the committed coverage map prevents cover on cleared roads or bare terrain. Neither outdoor modifier applies inside rooms. Noise uses actual movement: crouched footsteps 2 m, walking 7 m, sprinting 16 m, jumping 10 m, hard landings 12 m, attacks 18 m. Noise and last-known positions survive terrain origin shifts. A successful melee attack from behind an unaware victim deals double damage once per swing; the accepted swing captures awareness before its own noise alerts the victim. The HUD briefly confirms the bonus.

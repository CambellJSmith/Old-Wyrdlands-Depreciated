extends RefCounted # Choose NPC spells using existing hostility and combat cadence.
class_name NpcMagicStrategy # Keep spell decisions separate from shared casting validation.

static func default_spells(actor: Node3D) -> Array[StringName]: # Assign coherent innate abilities to existing fantasy actor species.
    var result: Array[StringName] = [] # Retain a caller-owned learned ability collection.
    var species: String = str(actor.get_relationship_species()) if actor.has_method("get_relationship_species") else "" # Read actual actor identity rather than model scene names.
    if actor is Villager: species = Villager.SPECIES[(actor as Villager).model_index] # Read the actual fantasy form independently from dialogue compatibility.
    match species: # Give existing magic-capable populations coherent shared spell access.
        "wizard": result.assign([&"fire_bolt", &"frost_shard", &"arc_spark", &"mend", &"ward", &"focus", &"null_orb", &"entangling_seed", &"chain_lightning", &"brittle_curse"]) # Replace unlimited bespoke wizard fireballs with finite shared magic.
        "demon": result.assign([&"fire_bolt", &"venom_dart", &"ward", &"withering_hex", &"starburst"]) # Give demons hostile elemental and poison magic.
        "ghost", "shadow_person": result.assign([&"frost_shard", &"hush_bolt", &"ward", &"entangling_seed", &"null_orb"]) # Give spectral actors slowing and interrupting abilities.
        "vampire": result.assign([&"siphon_orb", &"mend", &"leeching_mark", &"blood_pact"]) # Give vampires actual health-aware life theft and personal recovery.
        "human", "orc": result.assign([&"mend"]) # Allow ordinary living NPCs to use limited personal healing in dangerous fights.
    return result # Leave unsupported species available for authored ability grants through learn.

static func ranged_spell(caster: MagicCaster, target: Node3D) -> StringName: # Select an affordable known offensive spell without a population scan.
    var target_magic: MagicCaster = target.get_node_or_null("MagicCaster") as MagicCaster if is_instance_valid(target) else null # Read actual target resources and statuses only when targeting one actor.
    if target_magic != null: # Select tactical counters using only the current actor's actual statuses.
        var effects: MagicEffects = target_magic.get_effects() # Read target-local protection and control state.
        if caster.can_afford(&"null_orb") and (effects.has_effect(&"ward") or effects.has_effect(&"stone_skin") or effects.has_effect(&"empower")): return &"null_orb" # Strip meaningful protection before attacking through it.
        if caster.can_afford(&"entangling_seed") and not effects.has_effect(&"root") and caster.get_actor().global_position.distance_to(target.global_position) > 10.0: return &"entangling_seed" # Stop a distant target without repeatedly refreshing an existing root.
        if caster.can_afford(&"withering_hex") and not effects.has_effect(&"weakness"): return &"withering_hex" # Weaken a dangerous target before repeated direct strikes.
        if caster.can_afford(&"leeching_mark") and not effects.has_effect(&"leech"): return &"leeching_mark" # Establish attributed sustained draining without duplicate status spam.
    if caster.knows(&"arc_spark") and target_magic != null and target_magic.get_mana() > 25.0 and caster.can_afford(&"arc_spark"): return &"arc_spark" # Prefer anti-caster pressure against an actor with available mana.
    if caster.knows(&"hush_bolt") and target_magic != null and target_magic.is_casting() and caster.can_afford(&"hush_bolt"): return &"hush_bolt" # Interrupt actual active preparation rather than spending silence blindly.
    if caster.can_afford(&"chain_lightning") and NearbyActorIndex.nearby(caster.get_tree(), target.global_position, 4.0).size() > 1: return &"chain_lightning" # Reserve expensive chaining for actual nearby clustered actors.
    if target_magic != null and caster.can_afford(&"brittle_curse") and not target_magic.get_effects().has_effect(&"vulnerability"): return &"brittle_curse" # Establish a damage setup curse before fallback direct attacks.
    for id: StringName in [&"starburst", &"mage_leech", &"siphon_orb", &"fire_bolt", &"frost_shard", &"venom_dart", &"sun_lance"]: # Prefer coherent learned offensive abilities.
        if caster.can_afford(id): return id # Require both actual knowledge and finite mana.
    return &"" # Fall back to existing physical combat when no offensive magic can be afforded.

static func try_cast(caster: MagicCaster, target: Node3D) -> bool: # Choose a personal response or travelling attack using the current hostile target.
    if caster.is_casting() or caster.get_cooldown() > 0.0 or caster.get_effects().has_effect(&"silence"): return false # Avoid repeated preparation attempts during recovery or interruption.
    var actor: Node3D = caster.get_actor() # Read the actually composed caster.
    var health: HealthState = MagicImpact.health_of(actor) # Base personal decisions on actual remaining health.
    var id: StringName = &"" # Choose at most one shared ability for this combat decision.
    if health.get_health_ratio() <= 0.65 and caster.can_afford(&"mend"): id = &"mend" # Recover meaningful missing health rather than repeatedly healing a full actor.
    elif health.get_health_ratio() <= 0.8 and not caster.get_effects().has_effect(&"ward") and caster.can_afford(&"ward"): id = &"ward" # Protect a threatened actor without stacking identical barriers.
    elif caster.get_mana() <= 25.0 and not caster.get_effects().has_effect(&"focus") and caster.can_afford(&"focus"): id = &"focus" # Recover resources only when an actor actually needs concentration.
    elif caster.get_mana() <= 25.0 and health.get_health_ratio() > 0.65 and caster.can_afford(&"blood_pact"): id = &"blood_pact" # Let healthy vampires pay a real health sacrifice instead of conjuring free mana.
    elif actor.global_position.distance_to(target.global_position) <= 18.0: id = ranged_spell(caster, target) # Preserve existing bounded NPC ranged engagement distance.
    if id.is_empty(): return false # Leave ordinary melee movement and attacks available without affordable magic.
    if actor.has_method("perform_action") and not actor.perform_action("punch"): return false # Respect existing action ownership before reserving a cast.
    return caster.request_cast(id, target) # Use identical knowledge, mana, preparation and impact rules as the player.

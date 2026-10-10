extends RefCounted # Deliver spell impacts through existing actor health and social combat contracts.
class_name MagicImpact # Share self and travelling spell effects between all casters.

static func health_of(actor: Node3D) -> HealthState: # Resolve the actor's existing authoritative health model.
    if not is_instance_valid(actor): return null # Reject a departed target before accessing its component methods.
    var vitals: PlayerVitals = actor.get_node_or_null("PlayerVitals") as PlayerVitals # Resolve composed player health before its parent ready callback has populated cached references.
    if vitals != null: return vitals.get_health_state() # Bind child components to authoritative health independently from parent initialization order.
    if actor.has_method("get_health_state"): return actor.get_health_state() as HealthState # Reuse player and compatible actor health.
    if actor.has_method("get_health_component"): # Reuse NPC health composition without another vitality pool.
        var component: DamageableHealth = actor.get_health_component() as DamageableHealth # Resolve the typed health facade.
        return component.state if component != null else null # Return the shared persistent health state.
    return null # Leave scenery and unsupported targets unaffected.

static func actor_from(collider: Object) -> Node3D: # Resolve a struck actor through a bounded collision ancestry walk.
    var current: Node = collider as Node # Begin at the physical collision owner.
    for _depth: int in range(5): # Bound lookup work for complex scene geometry.
        if current == null: return null # Stop after leaving the collision's node ancestry.
        if current is Node3D and health_of(current as Node3D) != null: return current as Node3D # Prefer the actual owning actor over its visual or collision child.
        current = current.get_parent() # Continue toward the owning actor.
    return null # Leave nonliving scenery as a blocking surface only.

static func damage(actor: Node3D, source: Node3D, amount: float, position: Vector3) -> float: # Route hostile magic through ordinary damage attribution and protection.
    var health: HealthState = health_of(actor) # Resolve actual health before attempting an impact.
    if health == null or health.is_dead() or not is_finite(amount) or amount <= 0.0: return 0.0 # Reject unsupported, dead and malformed damage targets.
    var previous: float = health.get_health() # Retain actual health to measure ward-aware damage dealt.
    var hit: EquipmentHit = EquipmentHit.new() # Reuse the existing structured attacker attribution contract.
    hit.source = source if is_instance_valid(source) else null # Preserve the actual caster without retaining departed actors.
    hit.damage = outgoing_damage(source, amount) # Supply authored direct or periodic hostile strength.
    hit.position = position # Preserve the actual contact position for damage receivers.
    if actor.has_method("receive_equipment_hit"): actor.receive_equipment_hit(hit) # Preserve NPC retaliation and player health-regeneration delays.
    else: health.apply_damage(amount) # Support compatible health-bearing actors without a hit facade.
    return maxf(previous - health.get_health(), 0.0) # Report actual damage rather than intended damage for life theft.

static func apply(spell: SpellDefinition, actor: Node3D, source: Node3D, position: Vector3) -> bool: # Apply the same authored impact after self delivery or projectile collision.
    var health: HealthState = health_of(actor) # Resolve an actual living target's health.
    if spell == null or health == null or health.is_dead(): return false # Never cast restorative or status magic onto corpses or scenery.
    if spell.get_effect() == &"nova": # Deliver personal area attacks without ever applying their damage to the caster.
        MagicArea.burst(spell, source, position) # Resolve bounded nearby contacts through physical cover.
        return true # Accept the completed personal burst even if no nearby actors were hit.
    if spell.get_effect() == &"blood_mana": return blood_mana(actor, spell) # Resolve health-for-mana utility before ordinary impact mutation.
    var dealt: float = damage(actor, source, spell.get_damage(), position) # Deliver hostile damage through existing protection and relationships.
    if spell.get_effect() == &"chain" and is_instance_valid(source): MagicArea.chain(spell, source, actor) # Propagate from the actual struck actor even when direct damage kills it.
    elif spell.get_effect() == &"blast" and is_instance_valid(source): MagicArea.burst(spell, source, position, actor) # Resolve an area burst without repeating its primary impact.
    if health.is_dead(): return true # Do not attach lasting statuses to a target killed by the direct hit.
    if spell.get_healing() > 0.0: health.heal(spell.get_healing()) # Restore only living capped health.
    var magic: MagicCaster = actor.get_node_or_null("MagicCaster") as MagicCaster # Resolve optional target resources and lasting effects.
    var effect: StringName = spell.get_effect() # Read the authored effect identity.
    if effect == &"siphon" and dealt > 0.0: # Heal the caster only from health actually removed.
        var caster_health: HealthState = health_of(source) # Resolve the original caster's current health.
        if caster_health != null and not caster_health.is_dead(): caster_health.heal(dealt * spell.get_power()) # Avoid shield exploits and post-death revival.
    elif magic != null: # Apply utility and lasting effects only through a compatible actor component.
        if effect == &"dispel" and not health.is_infinite_health_enabled(): # Strip hostile protection without treating removal as health damage.
            magic.get_effects().dispel() # Remove beneficial magic while leaving hostile statuses intact.
            if actor.has_method("get_social_record"): NpcRelationships.damage_received(actor, source, spell.get_cost() * 0.5) # Attribute disabling hostility through existing directed relationships.
        elif effect == &"steal_mana" and not health.is_infinite_health_enabled(): # Transfer only actually available unprotected target resources.
            var stolen: float = magic.drain_mana(spell.get_power()) # Measure real resource depletion rather than inventing transferable mana.
            var source_magic: MagicCaster = source.get_node_or_null("MagicCaster") as MagicCaster if is_instance_valid(source) else null # Resolve the actual receiving resource owner.
            if source_magic != null: source_magic.restore_mana(stolen) # Cap recovery through the caster's existing finite resource pool.
        elif effect == &"cleanse": magic.get_effects().cleanse() # Remove harmful statuses without resetting beneficial effects.
        elif effect == &"stamina": magic.restore_stamina(spell.get_power()) # Restore the target's existing exertion pool when supported.
        elif effect == &"drain_mana" and not health.is_infinite_health_enabled(): magic.drain_mana(spell.get_power()) # Apply anti-caster resource loss while respecting developer protection.
        elif MagicEffectRules.TITLES.has(effect): # Attach an explicitly supported lasting status.
            var applied: bool = magic.get_effects().apply(effect, spell.get_power(), spell.get_duration(), source) # Reuse actor-local timing and nonstacking rules.
            if applied and spell.is_hostile() and dealt <= 0.0 and actor.has_method("get_social_record"): NpcRelationships.damage_received(actor, source, spell.get_cost() * 0.5) # Give disabling magic an actual attacker without inventing health loss.
    return true # Report a valid living actor impact even when healing or protection capped its effect.

static func outgoing_damage(source: Node3D, amount: float) -> float: # Share offensive enhancements between weapon, direct spell and periodic damage.
    var caster: MagicCaster = source.get_node_or_null("MagicCaster") as MagicCaster if is_instance_valid(source) else null # Resolve optional actor-local damage modifiers.
    return amount * caster.get_effects().outgoing_multiplier() if caster != null else amount # Preserve ordinary attacks from actors without composed magic.

static func heal_source(source: Node3D, amount: float) -> void: # Restore a living original caster from actual drained health.
    var health: HealthState = health_of(source) # Resolve current authoritative source life state.
    if health != null and not health.is_dead() and amount > 0.0: health.heal(amount) # Never revive a departed or dead caster through life drain.

static func blood_mana(actor: Node3D, spell: SpellDefinition) -> bool: # Exchange real health for bounded mana without shield or invulnerability exploits.
    var health: HealthState = health_of(actor) # Resolve authoritative health available for sacrifice.
    var caster: MagicCaster = actor.get_node_or_null("MagicCaster") as MagicCaster # Resolve authoritative mana ownership.
    if caster == null or health.is_infinite_health_enabled() or health.get_health() <= spell.get_duration(): return false # Require a real payable nonlethal health sacrifice.
    health.set_health(health.get_health() - spell.get_duration()) # Pay actual health directly instead of allowing wards to erase the price.
    caster.restore_mana(spell.get_power()) # Refill only the actual finite resource pool.
    return true # Permit ordinary completed-cast mana charging after the resource exchange.

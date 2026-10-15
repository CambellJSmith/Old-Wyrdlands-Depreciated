extends Node
class_name NpcCombat
signal combat_started
signal combat_ended
const HOSTILE_THRESHOLD: float = 10.0
const NOTICE_DISTANCE: float = 24.0
const DISENGAGE_DISTANCE: float = 36.0
const REACH: float = 1.8
const PERCEPTION_INTERVAL: float = 0.25 # Bound target searches independently of target availability.
const ATTACK_INTERVAL: float = 1.4
const PROTECTION_PRIORITY_SCORE: float = -1.0 # Rank threats to a protected ally ahead of ordinary relationship hostility.
var awareness: NpcAwareness = NpcAwareness.new()
var actor: CharacterBody3D
var affection: AffectionState
var health: HealthState
var target: Node3D
var _protected_actor: Node3D # Retain an optional ally whose attackers should become combat targets.
var _selection_timer: float = 0.0 # Retain the remaining perception delay.
var active: bool = false
var attacking: bool = false
var _cooldown: float = 0.0
var _windup: float = 0.0
var _damage: float = 0.0
var _attack_count: int = 0
var _pending_weapon: EquipmentDefinition
var _strike_reach: float = REACH

func configure(body: CharacterBody3D, relationship: AffectionState, vitality: HealthState):
    actor = body
    affection = relationship
    health = vitality
    affection.changed.connect(_affection_changed)
    health.died.connect(_on_death)
    _selection_timer = PERCEPTION_INTERVAL * float(body.get_instance_id() % 16) / 16.0 # Distribute ordinary searches across physics frames.

func _affection_changed(_previous: float, current: float):
    _selection_timer = 0.0 # React immediately when player affection changes.
    if current > HOSTILE_THRESHOLD and is_instance_valid(target) and target.is_in_group("player"): cancel()

func provoke(source: Node3D):
    var record: Dictionary = actor.get_social_record()
    if not record.has("npc_aggressors"): record["npc_aggressors"] = {}
    record.npc_aggressors[source.get_social_record().npc_id] = true
    _selection_timer = 0

func set_protected_actor(body: Node3D) -> void: # Defend one allied actor without changing persistent NPC relationships.
    if body == actor: # Prevent self-protection from altering target selection.
        return # Preserve the existing protection contract.
    if _protected_actor == body: # Avoid restarting perception every companion physics frame.
        return # Keep the current target and bounded cadence intact.
    _protected_actor = body # Retain the party leader or other defended ally.
    _selection_timer = 0.0 # Re-evaluate nearby threats immediately after protection changes.
    if is_instance_valid(target) and target == _protected_actor: # Never keep attacking the actor this combatant now protects.
        cancel() # Clear any incompatible pending strike.
        target = null # Release the protected ally as a target.

func clear_protected_actor() -> void: # Return targeting to ordinary relationship rules when party protection ends.
    if not is_instance_valid(_protected_actor): # Treat stale references as already cleared.
        _protected_actor = null # Release any invalid object reference.
        return # Avoid an unnecessary perception reset.
    _protected_actor = null # Remove the ally-protection contract.
    _selection_timer = 0.0 # Re-evaluate the current target under ordinary hostility rules.

func target_health(body: Node3D) -> HealthState:
    if body.has_method("get_health_state"): return body.get_health_state()
    if body.has_method("get_health_component"):
        var component = body.get_health_component()
        if component != null: return component.state
    return null

func score_for(body: Node3D):
    return affection.score if body.is_in_group("player") else NpcRelationships.get_score(actor,body)

func eligible(body: Node3D) -> bool:
    if not is_instance_valid(body) or body == actor or body == _protected_actor or not body.is_inside_tree() or not body.is_visible_in_tree(): return false
    var vitality = target_health(body)
    if vitality == null or vitality.is_dead(): return false
    if not body.is_in_group("player"):
        if not body.can_process(): return false
        if not is_instance_valid(_protected_actor) and actor.get_social_space() != body.get_social_space(): return false # Ordinary NPCs stay space-isolated while active companions rely on real scene proximity across transition pockets.
    if _threatens_protected_actor(body): return true # Treat an NPC targeting the protected ally as an immediate hostile threat.
    var score = score_for(body)
    if score == null: return false
    var provoked := false
    if body.has_method("get_social_record"):
        provoked = actor.get_social_record().get("npc_aggressors",{}).has(body.get_social_record().get("npc_id",""))
    return score <= HOSTILE_THRESHOLD or (provoked and score < affection.score)

func select_target(delta: float = PERCEPTION_INTERVAL):
    var best: Node3D = target if eligible(target) and actor.global_position.distance_to(target.global_position) <= DISENGAGE_DISTANCE else null
    var best_score: float = _target_priority_score(best) if best != null else INF # Rank protected-ally threats ahead of ordinary hostility.
    var candidates: Array[Node3D] = NearbyActorIndex.nearby(get_tree(), actor.global_position, NOTICE_DISTANCE) # Share nearby candidates across this physics frame.
    for body in candidates:
        if body == actor or not eligible(body): continue # Reject self and apply social checks only to nearby candidates.
        var score: float = _target_priority_score(body) # Give direct threats to the protected ally first refusal.
        if body is FirstPersonPlayer and body != target:
            if not awareness.observe(self, body as FirstPersonPlayer, delta): continue
        elif actor.global_position.distance_to(body.global_position) > notice_distance(body): continue
        if score < best_score and line_of_sight_to(body):
            best = body
            best_score = score
    if best != target:
        cancel()
        target = best

func notice_distance(body: Node3D) -> float:
    var multiplier: float = float(body.get_detection_multiplier()) if body.has_method("get_detection_multiplier") else 1.0
    return NOTICE_DISTANCE * clampf(multiplier, 0.1, 1.0)

func _target_priority_score(body: Node3D) -> float: # Convert relationship or protection state into one comparable target priority.
    if _threatens_protected_actor(body): # Prefer enemies actively targeting the protected ally.
        return PROTECTION_PRIORITY_SCORE # Keep protection ahead of the normal affection range.
    var score = score_for(body) # Reuse the existing directed relationship score for ordinary enemies.
    return float(score) if score != null else INF # Leave unknown relationships behind all eligible scored targets.

func _threatens_protected_actor(body: Node3D) -> bool: # Detect NPC combatants currently choosing the protected ally as their target.
    if not is_instance_valid(_protected_actor) or not is_instance_valid(body) or body == _protected_actor or body.is_in_group("player"): # Require a separate live NPC threat.
        return false # Keep player and invalid actors outside protection escalation.
    var other_combat: NpcCombat = body.get_node_or_null("Combat") as NpcCombat # Read the existing composed combat state instead of maintaining a second threat list.
    return other_combat != null and is_instance_valid(other_combat.target) and other_combat.target == _protected_actor # Join the fight as soon as another NPC commits to the protected ally.

func _on_death() -> void:
    cancel()
    awareness.reset()
    target = null

func cancel():
    attacking = false
    _windup = 0
    _pending_weapon = null
    if active:
        active = false
        combat_ended.emit()

func has_line_of_sight() -> bool:
    if not is_instance_valid(target): return false
    return line_of_sight_to(target)

func line_of_sight_to(body: Node3D) -> bool:
    var query = PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP, body.global_position + Vector3.UP * (0.65 if body is FirstPersonPlayer and body.sneaking != null and body.sneaking.crouched else 1.0), 1|4)
    query.exclude = [actor.get_rid()]
    var hit = actor.get_world_3d().direct_space_state.intersect_ray(query)
    return hit.is_empty() or hit.collider == body

func needs_immediate_update() -> bool: # Let actor cadence preserve direct hostility and provocation reactions.
    return active or attacking or _selection_timer <= 0.0 # Bypass distant scheduling when combat or a requested search is pending.

func tick(delta: float) -> bool:
    awareness.tick(delta)
    if health.is_dead() or not actor.is_visible_in_tree():
        awareness.reset() # Skip perception for unavailable combatants.
        cancel() # Clear any pending strike.
        return false # Stop without building spatial candidates.
    if _protected_actor != null and not is_instance_valid(_protected_actor): # Release a party leader that left the scene.
        _protected_actor = null # Return naturally to ordinary relationship targeting.
    _selection_timer -= delta
    if _selection_timer <= 0: # Respect perception cadence even when no hostile target exists.
        if is_instance_valid(target) and target is FirstPersonPlayer and active and not awareness.track(self, target as FirstPersonPlayer, PERCEPTION_INTERVAL):
            cancel()
            target = null
        select_target(PERCEPTION_INTERVAL)
        _selection_timer = PERCEPTION_INTERVAL # Restart the bounded search delay.
    if is_instance_valid(awareness.player) and not eligible(awareness.player): awareness.reset()
    if not eligible(target): # Reuse the availability checks completed before perception.
        cancel()
        var magic: MagicCaster = actor.get_node_or_null("MagicCaster") as MagicCaster # Release a queued spell when its target is no longer hostile or alive.
        if magic != null: magic.cancel_cast() # Prevent a pacified combatant from finishing an old preparation.
        return false
    var distance = actor.global_position.distance_to(target.global_position)
    if distance > (DISENGAGE_DISTANCE if active else NOTICE_DISTANCE):
        cancel()
        return false
    if not active:
        if not has_line_of_sight(): return false
        active = true
        combat_started.emit()
    _cooldown = maxf(0,_cooldown-delta)
    var magic: MagicCaster = actor.get_node_or_null("MagicCaster") as MagicCaster # Resolve the shared actor-local casting component.
    if magic != null and magic.is_casting(): return true # Keep combat engaged while shared preparation owns this action.
    if not attacking and _cooldown <= 0.0 and magic != null and has_line_of_sight() and NpcMagicStrategy.try_cast(magic, target): # Choose affordable personal or travelling magic through the current hostile target.
        _cooldown = 1.0 # Bound spell decisions independently from actor perception and melee preparation.
        return true # Leave impact timing and mana spending to the shared caster.
    var weapon = get_weapon()
    if attacking and weapon != _pending_weapon:
        # Removing or replacing a weapon cancels the already queued armed hit.
        attacking = false
        _windup = 0
    if attacking:
        _windup -= delta
        if _windup <= 0:
            attacking = false
            # Recheck contact at the strike, so dodging and cover prevent damage.
            if distance <= _strike_reach and has_line_of_sight():
                deal_hit(target, _damage) # Deliver only the actual physical strike through its existing hit contract.
    elif _cooldown <= 0 and distance <= get_attack_reach() and has_line_of_sight():
        var kick = _attack_count%3 == 2
        var action: String = actor.get_weapon_attack_action() if weapon != null else ("kick" if kick else "punch") # Use physical fallback attacks when shared magic cannot be afforded.
        if not actor.has_method("perform_action") or actor.perform_action(action):
            _attack_count += 1
            _pending_weapon = weapon
            _strike_reach = get_attack_reach()
            _damage = weapon.damage if weapon != null else (12.0 if kick else 8.0) # Preserve actual weapon and unarmed fallback damage without free bespoke spell attacks.
            if weapon != null: # Preserve weapon-specific physical attack timing.
                _windup = {"weapon_slash":.42,"weapon_chop":.48,"weapon_stab":.38}[action]
                _cooldown = weapon.primary_cooldown
            else:
                _windup = .45 if kick else .30
                _cooldown = ATTACK_INTERVAL
            attacking = true
    return true

func get_weapon() -> EquipmentDefinition:
    return actor.get_equipped_weapon() if actor.has_method("get_equipped_weapon") else null
func get_attack_reach() -> float:
    var magic: MagicCaster = actor.get_node_or_null("MagicCaster") as MagicCaster # Resolve affordable shared ranged abilities for movement decisions.
    if get_weapon() == null and magic != null and is_instance_valid(target) and not NpcMagicStrategy.ranged_spell(magic, target).is_empty() and not magic.get_effects().has_effect(&"silence"): return 18.0 # Approach for physical attacks when mana or silence prevents ranged magic.
    var weapon = get_weapon()
    return weapon.reach if weapon != null else REACH

func is_wizard() -> bool:
    return actor is Villager and actor.model_index == 7 and get_weapon() == null

func deal_hit(body: Node3D, damage: float):
    var hit := EquipmentHit.new()
    hit.source = actor
    hit.damage = MagicImpact.outgoing_damage(actor, damage) # Apply shared empowerment and weakening to actual physical NPC attacks.
    if body.has_method("receive_equipment_hit"): body.receive_equipment_hit(hit)
    else: target_health(body).apply_damage(damage)

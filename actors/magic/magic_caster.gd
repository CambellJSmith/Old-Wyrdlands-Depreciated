extends Node # Own shared mana, preparation, spell knowledge and timed effect composition.
class_name MagicCaster # Give every composed actor access to the same validated magic rules.
const MAXIMUM_NPC_MANA: float = 100.0 # Define an independent finite resource pool for NPC casters.
const MANA_REGEN_RATE: float = 6.0 # Restore spent mana through a shared actor rule.
const MANA_REGEN_DELAY: float = 2.0 # Delay recovery after casting or hostile resource loss.
var _actor: Node3D # Retain the actual owning actor and its physical availability.
var _health: HealthState # Retain authoritative health for casting and death restrictions.
var _vitals: PlayerVitals # Reuse player mana and stamina when the actor has player vitals.
var _effects: MagicEffects # Compose shared lasting effects as an actor-local child.
var _known: Dictionary[StringName, bool] = {} # Store learned canonical abilities without physical starting items.
var _primary: StringName = &"" # Remember travelling spell preferences for compatible saves and NPC selection.
var _self_spell: StringName = &"" # Retain the selected personal spell independently from travelling spells.
var _mana: float = MAXIMUM_NPC_MANA # Store NPC mana when no player vitals are present.
var _cooldown: float = 0.0 # Retain casting recovery independently from weapon attacks.
var _regen_delay: float = 0.0 # Retain resource recovery delay after a completed cast.
var _pending: SpellDefinition # Retain one interruptible prepared spell per actor.
var _channel: BoulderSpellChannel = BoulderSpellChannel.new() # Own held stone growth independently from ordinary one-shot spell preparation.
var _cast_remaining: float = 0.0 # Retain time before prepared magic is delivered.
var _target: WeakRef # Retain NPC aim targets without owning their lifetime.
var _cast_space: Object # Reject preparation spanning travel between independent spaces.
var _game: Node # Cache optional active-game composition for player interior coordinates.
var _record: Dictionary = {} # Retain NPC persistence ownership without a second global registry.
var _revision: int = 0 # Notify spell selection and learning interfaces only when those facts change.
var _persist_elapsed: float = 0.0 # Bound live NPC primitive snapshot refresh while magic is active.
var _message: String = "" # Retain player-facing cast feedback without a global notification service.

func _ready() -> void: # Bind shared casting to already composed health and player resources.
    add_to_group("magic_caster") # Let exact save snapshots refresh actor-local NPC persistence without a separate registry.
    _actor = get_parent() as Node3D # Resolve the actual actor owner.
    _health = MagicImpact.health_of(_actor) # Reuse the existing actor health model.
    _vitals = _actor.get_node_or_null("PlayerVitals") as PlayerVitals # Reuse the player's authoritative blue resource pool.
    var ancestor: Node = _actor # Locate optional active game composition once.
    while ancestor != null: # Support actors nested in exterior, city and cave populations.
        if ancestor.has_node("DungeonSystem") and ancestor.has_node("DynamicEntities"): # Recognize the active game scene without a global singleton.
            _game = ancestor # Cache actual travel composition.
            break # Stop after resolving a unique active game owner.
        ancestor = ancestor.get_parent() # Continue through scene ownership.
    _effects = MagicEffects.new() # Compose timed statuses separately from spell preparation.
    _effects.name = "Effects" # Keep shared actor status ownership discoverable.
    add_child(_effects) # Attach statuses to the caster's actor lifecycle.
    if _health == null: # Reject a caster mounted on an unsupported actor.
        set_physics_process(false) # Avoid repeatedly attempting unsupported health operations.
        return # Leave the unsupported component inert.
    _effects.configure(_actor, _health) # Bind all damage protection and death cleanup to actual health.
    _health.died.connect(_on_death) # Interrupt preparation and retire active casting work on death.
    var defaults: Array[StringName] = [] # Build typed innate ability ownership without adding physical starting items.
    if _vitals != null: defaults.assign([&"fire_bolt", &"mend"]) # Assign typed ordinary player abilities independently from inventory stacks.
    else: defaults = NpcMagicStrategy.default_spells(_actor) # Reuse canonical typed NPC spell loadouts.
    for id: StringName in defaults: learn(id) # Reuse the same learned-ability validation as acquired spells.
    if _actor.has_method("get_social_record"): # Reuse NPC streaming and save ownership.
        _record = _actor.get_social_record() # Retain the actual persistent NPC dictionary by reference.
        if _record.has("magic"): restore(_record.magic) # Restore spent mana, abilities and timed statuses from the actual saved actor.
    _persist() # Install compatible primitive state for newly composed NPCs.
    _update_processing() # Keep full-mana idle casters out of per-frame simulation.

func get_actor() -> Node3D: # Expose the actual caster for delivery attribution.
    return _actor # Keep scene ownership in composition.
func get_effects() -> MagicEffects: # Expose actor-local effect operations without copying health state.
    return _effects # Keep preparation and statuses as separate components.
func get_revision() -> int: # Expose spell selection and learning changes cheaply.
    return _revision # Avoid UI rebuilding for ordinary mana timer updates.
func get_message() -> String: # Expose the most recent cast or learning result.
    return _message # Keep feedback actor-local.
func get_mana() -> float: # Read the actor's actual shared mana resource.
    return _vitals.get_mana() if _vitals != null else _mana # Reuse player vitals rather than storing duplicate player mana.
func get_maximum_mana() -> float: # Read the actor's finite mana range.
    return _vitals.get_maximum_mana() if _vitals != null else MAXIMUM_NPC_MANA # Keep NPC and player resource ownership explicit.
func get_cooldown() -> float: # Expose remaining casting recovery.
    return _cooldown # Preserve cooldown mutation inside the shared caster.
func is_casting() -> bool: # Expose interruptible preparation state.
    return _pending != null or _channel.is_active() # Retain one preparation or active held channel per actor.
func knows(id: StringName) -> bool: # Check actual learned ability ownership.
    return _known.has(id) # Keep learned spells separate from physical book stacks.
func get_primary() -> StringName: # Expose the selected travelling spell.
    return _primary # Keep selection mutation inside the shared caster.
func get_self_spell() -> StringName: # Expose the selected personal spell.
    return _self_spell # Keep selection mutation inside the shared caster.
func get_known() -> Array[StringName]: # Supply a caller-owned learned spell list in canonical order.
    var result: Array[StringName] = [] # Build a detached ordered identity collection.
    for id: StringName in SpellCatalogue.get_ids(): # Retain consistent spellbook ordering.
        if knows(id): result.append(id) # Include only actually learned spells.
    return result # Avoid exposing the mutable learned dictionary.

func learn(id: StringName) -> bool: # Add a supported innate or learned spell without creating inventory items.
    var spell: SpellDefinition = SpellCatalogue.get_spell(id) # Resolve canonical authored rules.
    if spell == null or knows(id): return false # Reject unsupported and already learned abilities.
    _known[id] = true # Grant this actor actual ability ownership.
    if spell.get_delivery() == SpellDefinition.Delivery.PROJECTILE and _primary.is_empty(): _primary = id # Fill an empty travelling slot with the first matching learned spell.
    if spell.get_delivery() == SpellDefinition.Delivery.SELF and _self_spell.is_empty(): _self_spell = id # Fill an empty personal slot with the first matching learned spell.
    _revision += 1 # Refresh spell selection UI after an actual ownership change.
    _message = "Learned %s" % spell.get_title() # Provide concrete player learning feedback.
    _persist() # Preserve acquired abilities through NPC streaming.
    return true # Report an actual newly acquired spell.

func select(id: StringName) -> bool: # Equip a learned player spell or remember the matching NPC delivery preference.
    var spell: SpellDefinition = SpellCatalogue.get_spell(id) # Resolve canonical delivery rules.
    if spell == null or not knows(id): return false # Require actual ability ownership before selection.
    if _vitals != null: # Let player equipment own the mutually exclusive attack choice.
        var equipment: PlayerEquipment = _actor.get_node_or_null("PlayerEquipment") as PlayerEquipment # Resolve existing scene composition.
        if equipment == null or not equipment.equip_spell(id): return false # Require successful replacement before changing remembered selection.
    if spell.get_delivery() == SpellDefinition.Delivery.PROJECTILE: _primary = id # Assign the travelling ability slot.
    else: _self_spell = id # Assign the personal ability slot.
    _revision += 1 # Refresh displayed selected spell labels.
    _persist() # Preserve selected NPC slots when changed by authored gameplay.
    return true # Report a valid selected ability.

func can_afford(id: StringName) -> bool: # Check finite mana availability without spending a partial resource pool.
    var spell: SpellDefinition = SpellCatalogue.get_spell(id) # Resolve the required completed-cast cost.
    return spell != null and knows(id) and (_vitals != null and _vitals.is_infinite_mana_enabled() or get_mana() + 0.000001 >= spell.get_cost()) # Honor developer mana protection while preserving ordinary resource limits.

func request_cast(id: StringName, target: Node3D = null) -> bool: # Begin one shared interruptible preparation without charging an undelivered spell.
    var spell: SpellDefinition = SpellCatalogue.get_spell(id) # Resolve only authored spells.
    if spell == null or not knows(id): return _reject("Spell Not Learned") # Reject unsupported or unowned abilities before any resource mutation.
    if _vitals != null: # Prevent player casts bypassing the active attack slot.
        var equipment: PlayerEquipment = _actor.get_node_or_null("PlayerEquipment") as PlayerEquipment # Resolve the exclusive equipment owner.
        if equipment == null or equipment.get_equipped_spell_id() != id: return _reject("Equip Spell In Spellbook") # Require this spell to replace the held weapon before preparing it.
    if spell.get_effect() == &"stamina" and _vitals == null: return _reject("No Stamina Resource") # Reject resource spells when the actor has no existing matching resource.
    if spell.is_channelled() and _vitals == null: return _reject("Player Spell") # Require actual player aim and held input for construct growth.
    if not _available(): return _reject("Cannot Cast Now") # Reject dead, suspended and menu-owned actors.
    if _effects.has_effect(&"silence"): return _reject("Silenced") # Prevent preparation while hostile silence is active.
    if is_casting() or _cooldown > 0.0: return _reject("Magic Is Recovering") # Prevent duplicate preparations, constructs and casts during recovery.
    if not can_afford(id): return _reject("Not Enough Mana") # Reject the whole cast without spending a partial mana pool.
    if spell.get_delivery() == SpellDefinition.Delivery.PROJECTILE and _vitals == null and not is_instance_valid(target): return _reject("No Spell Target") # Require a real NPC aim target for travelling magic.
    _pending = spell # Reserve the actor's single preparation slot.
    _cast_remaining = spell.get_cast_time() # Retain interruptible preparation time.
    _target = weakref(target) if is_instance_valid(target) else null # Retain actual NPC aim weakly until release.
    _cast_space = get_space() # Remember the original physical coordinate space.
    _message = "Casting %s" % spell.get_title() # Explain the visible preparation state.
    wake() # Enable actor-local simulation only for this active preparation.
    if _vitals != null: OddityHaptics.pulse(0.22, 0.0, 0.045)
    return true # Report accepted preparation rather than pretending impact already occurred.

func cancel_cast() -> void: # Interrupt preparation without spending mana for an undelivered spell.
    if _channel.is_active(): # End held growth without deleting the already accepted physical stone.
        _cooldown = maxf(_cooldown, _channel.get_spell().get_cooldown()) # Begin normal casting recovery only after channel completion.
        _channel.stop() # Retain completed stone while releasing active growth ownership.
        if _vitals != null and _actor.is_inside_tree() and _actor.is_physics_processing(): OddityHaptics.pulse(0.25, 0.6, 0.16) # The raised stone settles.
        wake() # Advance accepted cast recovery after the channel releases.
    _clear_preparation() # Discard any undelivered preparation without spending its mana.

func _clear_preparation() -> void: # Release windup facts independently from an already delivered held channel.
    _pending = null # Release the prepared ability slot.
    _target = null # Release its weak aiming target.
    _cast_remaining = 0.0 # Clear preparation timing.
    _cast_space = null # Release the discarded coordinate-space identity.

func release_cast_input() -> void: # End only the ability that requires held primary attack.
    if _channel.is_active() or (_pending != null and _pending.is_channelled()): cancel_cast() # Leave ordinary single-press windups unchanged while releasing construct growth.

func _notification(what: int) -> void: # Prevent a lost release event from retaining held growth after window focus changes.
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: release_cast_input() # Stop held input ownership when the game loses focus.

func _available() -> bool: # Share physical and interaction eligibility between starting and releasing casts.
    return _health != null and not _health.is_dead() and is_instance_valid(_actor) and _actor.is_inside_tree() and _actor.can_process() and _actor.is_physics_processing() and _actor.is_visible_in_tree() and (_vitals == null or (_actor as FirstPersonPlayer)._gameplay_input_enabled) # Exclude corpse, transition, suspended and player-menu casting.

func _physics_process(delta: float) -> void: # Advance only active casting, resource recovery or timed statuses.
    if _health == null or _health.is_dead(): # Keep dead casters out of active simulation.
        cancel_cast() # Remove any undeliverable preparation.
        set_physics_process(false) # Sleep until an explicit living-actor change wakes the component.
        return # Avoid resource recovery or status ticks on a corpse.
    if not _actor.is_physics_processing() or not _actor.can_process(): # Preserve suspension and travel transition boundaries.
        cancel_cast() # Cancel preparation rather than carrying it into another scene space.
        return # Freeze resources and effect durations during an actual actor suspension.
    _cooldown = maxf(_cooldown - delta, 0.0) # Recover shared casting availability through simulation time.
    var focus_elapsed: float = maxf(minf(delta, _effects.get_remaining(&"focus")) - _regen_delay, 0.0) # Count concentration only during its actual overlap with resource recovery.
    var recovering: float = maxf(delta - _regen_delay, 0.0) # Count only time beyond the existing mana recovery delay.
    _regen_delay = maxf(_regen_delay - delta, 0.0) # Advance the resource recovery delay.
    if recovering > 0.0 and not _channel.is_active() and get_mana() < get_maximum_mana(): _set_mana(get_mana() + recovering * MANA_REGEN_RATE * (1.0 + (_vitals.skill_tree.bonus("mana_recovery") if _vitals != null else 0.0)) + focus_elapsed * _effects.get_power(&"focus")) # Restore mana only outside sustained casting, including long-frame concentration overlap.
    _effects.advance(delta) # Apply active periodic effects independently from NPC animation cadence.
    if _channel.is_active(): _advance_channel(delta) # Spend resources only for accepted growth while the original gameplay space remains available.
    if _pending != null: # Revalidate preparation before delivering its impact.
        if not _available() or _effects.has_effect(&"silence") or get_space() != _cast_space: # Reject death, menus, silence and travel crossing during preparation.
            _message = "Casting Interrupted" # Explain the discarded preparation without claiming mana was spent.
            cancel_cast() # Clear the unfinished shared cast.
        else: # Continue preparation only while its actor and space remain valid.
            _cast_remaining -= delta # Advance the current preparation duration.
            if _vitals != null: # Gathering power rises under the player's hands.
                var charge: float = 1.0 - clampf(_cast_remaining / maxf(_pending.get_cast_time(), 0.01), 0.0, 1.0)
                OddityHaptics.texture(&"cast", 0.1 + 0.45 * charge, 0.03 + 0.22 * charge)
            if _cast_remaining <= 0.0: _release() # Deliver through the shared effect or projectile pipeline.
    _persist_elapsed += delta # Bound refreshed NPC primitive snapshots while active work is occurring.
    if _persist_elapsed >= 0.5: # Refresh persistence without allocating a full snapshot each physics frame.
        _persist_elapsed = 0.0 # Restart the bounded actor snapshot interval.
        _persist() # Preserve current elapsed magic state through streaming ownership.
    _update_processing() # Stop per-frame work as soon as resources and statuses become idle.

func _advance_channel(delta: float) -> void: # Revalidate a held cast and charge only the time that actually expands its stone.
    if not _available() or _effects.has_effect(&"silence"): # Respect gameplay menus, authoritative death and hostile interruption.
        _message = "Casting Interrupted" # Explain completed growth stopping without deleting accepted stone.
        cancel_cast() # Release sustained growth before any additional resource spending.
        return # Prevent growth while gameplay input is unavailable.
    var protected_mana: bool = _vitals.is_infinite_mana_enabled() # Reuse the player's existing developer resource protection.
    var admitted: float = delta if protected_mana else minf(delta, get_mana() / BoulderSpellChannel.MANA_PER_SECOND) # Limit growth to exactly affordable elapsed time.
    var grown: float = _channel.advance(admitted, get_space()) # Recheck the original space and complete proposed hull against actual collision.
    if grown <= 0.0: # Stop safely at exhausted mana, obstructions, travel changes or the height limit.
        _message = "Boulder Growth Finished" # Confirm the completed physical construct remains usable.
        cancel_cast() # Release the channel and begin ordinary recovery.
        return # Spend no mana for denied growth.
    if not protected_mana: _set_mana(get_mana() - grown * BoulderSpellChannel.MANA_PER_SECOND) # Charge only accepted additional height through actual player vitals.
    _regen_delay = MANA_REGEN_DELAY # Prevent ordinary mana recovery from offsetting sustained casting costs.
    OddityHaptics.texture(&"boulder", 0.2, 0.3 + 0.4 * clampf(_channel._boulder.get_height() / SpellBoulder.MAXIMUM_HEIGHT, 0.0, 1.0)) # Grinding stone grows heavier.
    _message = "Raising Boulder" # Keep the player's compact cast feedback accurate during held growth.
    if not protected_mana and get_mana() <= 0.000001: cancel_cast() # End the channel immediately after consuming its final affordable fraction.

func _release() -> void: # Deliver a prepared spell atomically after final availability and mana checks.
    var spell: SpellDefinition = _pending # Retain authored rules before clearing preparation ownership.
    if spell == null or not can_afford(spell.get_id()): # Handle mana drained during an otherwise valid preparation.
        _message = "Not Enough Mana" # Report failure without spending any remaining mana.
        cancel_cast() # Release the unsuccessful preparation.
        return # Stop before creating an uncharged projectile or applying an effect.
    var world: MagicProjectileWorld = MagicProjectileWorld.for_caster(self) # Resolve ownership in the actual current coordinate space.
    var delivered: bool = false # Charge resources only when delivery is accepted.
    if spell.is_channelled(): # Anchor one construct at the actual player aim before spending initial mana.
        delivered = _channel.begin(self, spell) # Admit sustained stone growth only after successful physical surface placement.
    elif spell.get_delivery() == SpellDefinition.Delivery.SELF: # Apply personal spells through the same impact rules used by travelling magic.
        delivered = MagicImpact.apply(spell, _actor, _actor, _actor.global_position + Vector3.UP) # Deliver to the actual living caster.
        if delivered: world.pulse(_actor.global_position + Vector3.UP, spell.get_colour()) # Provide bounded personal cast feedback.
    else: # Deliver travelling magic through finite-width collision rather than direct target damage.
        var target: Node3D = _target.get_ref() as Node3D if _target != null else null # Revalidate the actual NPC aiming target.
        var origin: Vector3 = _actor.global_position + Vector3.UP * 1.2 # Use the actor's physical casting height.
        var direction: Vector3 = Vector3.ZERO # Require a valid release direction before spawning.
        if _vitals != null: # Aim player magic through the active first-person camera.
            var camera: Camera3D = (_actor as FirstPersonPlayer).get_view_camera() # Resolve the actual gameplay view.
            origin = camera.global_position # Prevent a muzzle offset from spawning a spell through nearby cover.
            direction = -camera.global_basis.z # Aim down the actual current view direction at release.
        elif is_instance_valid(target) and MagicImpact.health_of(target) != null and not MagicImpact.health_of(target).is_dead() and (target.get_node_or_null("MagicCaster") == null or (target.get_node("MagicCaster") as MagicCaster).get_space() == get_space()): # Recheck a living NPC aim target at release.
            var combat: NpcCombat = _actor.get_node_or_null("Combat") as NpcCombat # Reuse existing hostility and line-of-sight rules where available.
            if combat == null or ((not spell.is_hostile() or combat.eligible(target)) and combat.line_of_sight_to(target)): direction = (target.global_position + Vector3.UP - origin).normalized() # Cancel pacified, departed and covered targets before launch.
        if not direction.is_zero_approx(): delivered = world.spawn(self, spell, origin, direction) # Accept only a valid bounded travelling delivery.
    if delivered: # Spend resources only after actual delivery succeeds.
        if _vitals == null or not _vitals.is_infinite_mana_enabled(): _set_mana(get_mana() - spell.get_cost()) # Honor player developer protection without granting ordinary free casts.
        _cooldown = 0.0 if spell.is_channelled() else spell.get_cooldown() # Keep the held channel exclusive and start its recovery when growth ends.
        _regen_delay = MANA_REGEN_DELAY # Delay resource recovery after the completed cast.
        _message = spell.get_title() # Confirm the ability that was actually delivered.
        if _vitals != null: _cast_rumble(spell)
    else:
        _message = "Spell Could Not Be Released" # Explain obstruction, changed targets or a full projectile budget.
        if _vitals != null: _fizzle_rumble()
    _clear_preparation() # Release windup references while retaining an accepted held construct channel.
    _persist() # Preserve the completed cast's resources and effects immediately.

func mana_changed(previous: float, current: float) -> void: # React to authoritative player mana changes without polling idle full-resource actors.
    if current < previous: _regen_delay = MANA_REGEN_DELAY # Delay recovery after actual external resource loss as well as casting.
    if current < get_maximum_mana(): wake() # Resume recovery only for a depleted actual resource pool.

func drain_mana(amount: float) -> float: # Apply hostile resource loss without spending protected player mana.
    if not is_finite(amount) or amount <= 0.0 or (_vitals != null and _vitals.is_infinite_mana_enabled()): return 0.0 # Respect malformed requests and developer protection.
    var previous: float = get_mana() # Measure actual resource loss rather than requested strength.
    _set_mana(previous - amount) # Clamp through the actor's authoritative resource owner.
    _regen_delay = MANA_REGEN_DELAY # Delay recovery after hostile mana loss.
    wake() # Enable bounded resource recovery work after depletion.
    _persist() # Preserve actual resource loss across streaming.
    return previous - get_mana() # Report actual depleted mana.

func restore_stamina(amount: float) -> void: # Apply exertion recovery only to actors with an existing stamina model.
    if _vitals != null: _vitals.restore_stamina(amount) # Reuse the player's capped resource rather than inventing unused NPC stamina.

func _set_mana(value: float) -> void: # Normalize resource mutations through the correct actor owner.
    if _vitals != null: _vitals.set_mana(value) # Preserve HUD revisions and developer mana protection.
    else: _mana = clampf(value, 0.0, MAXIMUM_NPC_MANA) # Preserve finite NPC casting resources.

func get_space() -> Object: # Identify the actor's actual physical world for preparation and projectile travel isolation.
    if _vitals == null and _actor.has_method("get_social_space"): return _actor.get_social_space() # Reuse NPC exterior, city and cave ownership.
    if is_instance_valid(_game): # Resolve player travel through the active game composition.
        var room: Node3D = _game.get_node("BuildingInteriors").get("_active_room") as Node3D # Prefer the innermost active room over its city or world.
        if room != null: return room # Keep building-space spell delivery isolated.
        var dungeon: Node3D = _game.get_node("DungeonSystem").get("_active_dungeon") as Node3D # Resolve cave-local casting space.
        if dungeon != null: return dungeon # Keep cave-space spell delivery isolated.
        var cities: CityTravel = _game.get_node_or_null("CityTravel") as CityTravel # Resolve active city-local casting space.
        if cities != null and cities.active != null: return cities.active # Keep city-space spell delivery isolated.
    return _actor.get_world_3d() # Match NPC exterior social space and controlled actor fixtures.

func get_projectile_parent() -> Node3D: # Select actual-space ownership for disposable visuals and collision.
    var space: Object = get_space() # Resolve the actual current space identity.
    if space is Node3D: return space as Node3D # Inherit isolated interior lifecycle and suspension.
    if is_instance_valid(_game): return _game.get_node("DynamicEntities") as Node3D # Inherit the exterior's existing floating-origin rebase root.
    var parent: Node3D = _actor.get_parent() as Node3D # Resolve a controlled actor fixture's world owner.
    return parent if parent != null else _actor # Keep compatible non-game casting rooted in an actual scene space.

func snapshot() -> Dictionary: # Freeze actual magic state into a detached save-compatible actor record.
    var known: Array[String] = [] # Retain only stable primitive learned identities.
    for id: StringName in get_known(): known.append(String(id)) # Detach learned ownership from runtime dictionaries.
    var equipment: PlayerEquipment = _actor.get_node_or_null("PlayerEquipment") as PlayerEquipment if is_instance_valid(_actor) else null # Read player active attack state without duplicating ownership.
    return {"equipped": String(equipment.get_equipped_spell_id()) if equipment != null else "", "known": known, "primary": String(_primary), "self": String(_self_spell), "mana": get_mana(), "cooldown": _cooldown, "regen_delay": _regen_delay, "effects": _effects.snapshot() if _effects != null else {}} # Preserve preparation-independent state without serializing live projectiles or scene references.

func restore(data: Dictionary) -> void: # Restore validated actor magic without replaying casts or initial impacts.
    if data.is_empty() or not MagicSave.valid(data): return # Preserve innate defaults for legacy saves while rejecting malformed state.
    cancel_cast() # Never resume an old preparation against a new scene instance.
    _known.clear() # Replace innate ownership with the actual saved ability collection.
    for id: String in data.known: _known[StringName(id)] = true # Restore only validated canonical learned spells.
    _primary = StringName(data.primary) # Restore the actual selected travelling spell.
    _self_spell = StringName(data.self) # Restore the actual selected personal spell.
    _set_mana(float(data.mana)) # Restore actual finite resources through their authoritative owner.
    _cooldown = float(data.cooldown) # Restore recovery without granting duplicate instant casts.
    _regen_delay = float(data.regen_delay) # Preserve resource recovery timing.
    _effects.restore(data.effects) # Restore only remaining statuses without initial damage or healing replay.
    if _vitals != null: # Restore active player magic only after saved learned ownership is available.
        var equipment: PlayerEquipment = _actor.get_node_or_null("PlayerEquipment") as PlayerEquipment # Reuse the existing exclusive equipment owner.
        var equipped: StringName = StringName(data.get("equipped", "")) # Keep older saves in their physical equipment mode.
        if equipment != null: # Support composed player startup without inventing equipment for NPC actors.
            if not equipment.get_equipped_spell_id().is_empty(): equipment.unequip() # Clear any active spell left over from the previous state.
            if not equipped.is_empty(): equipment.equip_spell(equipped) # Replace any physical model with the validated saved ability.
    _revision += 1 # Refresh selection and learned spell interfaces.
    _update_processing() # Resume only actual pending resource or effect work.

func persist() -> void: # Expose an exact actor snapshot refresh to the save service and streaming owner.
    _persist() # Keep primitive NPC state current before a whole-game snapshot.

func _persist() -> void: # Reuse existing NPC loot-record persistence without a parallel actor registry.
    if not _record.is_empty() and _effects != null: _record["magic"] = snapshot() # Freeze resources and statuses under the actor's existing stable identity.

func wake() -> void: # Enable simulation only when an actor-local change creates actual work.
    set_physics_process(true) # Resume preparation, regeneration or lasting effect work.

func _update_processing() -> void: # Remove idle full-resource actors from per-frame magic simulation.
    if _effects == null: return # Wait for actual effect composition.
    set_physics_process(_health != null and not _health.is_dead() and (is_casting() or _cooldown > 0.0 or _regen_delay > 0.0 or get_mana() < get_maximum_mana() or _effects.is_active())) # Tick only actual resource recovery, preparation, held growth or active statuses.

func _reject(message: String) -> bool: # Provide concrete cast failure feedback without resource mutations.
    _message = message # Retain actor-local failure details for the player's HUD.
    if _vitals != null: _fizzle_rumble()
    return false # Report rejected preparation consistently.

func _cast_rumble(spell: SpellDefinition) -> void: # Release kick scaled by the spell's mana weight.
    var power: float = clampf(spell.get_cost() / 50.0, 0.0, 1.0)
    if spell.is_channelled(): OddityHaptics.pulse(0.4, 0.8, 0.2)
    elif spell.get_effect() == &"nova": OddityHaptics.pattern([[1.0, 0.7, 0.1], [0.7, 1.0, 0.2], [0.35, 0.5, 0.2]])
    elif spell.get_delivery() == SpellDefinition.Delivery.PROJECTILE: OddityHaptics.pulse(0.45 + 0.35 * power, 0.25 + 0.55 * power, 0.09 + 0.13 * power)
    else: OddityHaptics.pattern([[0.2, 0.05, 0.08], [0.4 + 0.2 * power, 0.15, 0.1], [0.6, 0.2 + 0.2 * power, 0.1], [0.2, 0.0, 0.12]])

func _fizzle_rumble() -> void:
    OddityHaptics.pattern([[0.4, 0.0, 0.04], [0.0, 0.0, 0.05], [0.4, 0.0, 0.04]])

func _on_death() -> void: # Interrupt shared casting immediately when authoritative health dies.
    cancel_cast() # Discard an unfinished spell without charging its resource cost.
    _persist() # Preserve the dead actor's actual resource and cleared effect state.
    set_physics_process(false) # Retire all active actor magic work on a corpse.

func _exit_tree() -> void: # Preserve elapsed NPC state before disposable actor components leave the scene.
    cancel_cast() # Release held constructs before their caster's scene ownership disappears.
    _persist() # Keep streamed replacement actors from receiving fresh mana or status durations.

func restore_mana(amount: float) -> void: # Restore an instant resource transfer through authoritative capped mana ownership.
    if not is_finite(amount) or amount <= 0.0: return # Reject malformed resource grants before any mutation.
    _set_mana(get_mana() + amount) # Clamp through the existing player or NPC resource owner.
    _persist() # Preserve actual transferred resources through streaming ownership.

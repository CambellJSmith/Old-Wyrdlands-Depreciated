extends RefCounted # Give one resident a persistent daily routine without creating every off-screen interior.
class_name NpcHouseholdRoutine # Own home travel, furniture use and observed-room coordinate transitions.

var home: Dictionary = {} # Retain detached household ownership facts.
var pose: NpcHouseholdPose = NpcHouseholdPose.new() # Own reversible resting and working presentation.
var _actor: Villager # Retain the existing persistent resident rather than a visual clone.
var _record: Dictionary # Share the NPC's existing loot and save record.
var _original_space: Node3D # Preserve the actor's exterior city frame when entering a detached room.
var _observer: HouseholdInteriorResidents # Resolve the one currently visited home when available.
var _inside: bool = false # Retain logical occupancy independently from whether the room is built.
var _outside_position: Vector3 # Keep an authoritative exterior return location for streaming and saves.
var _room_position: Vector3 # Keep the last observed room-local location.
var _intention: String = "" # Retain the clock-selected activity across bounded planning updates.
var _activity: Dictionary = {} # Retain the reserved actual furniture slot.
var _path: PackedVector3Array = PackedVector3Array() # Retain the current connected interior walk.
var _path_index: int = 0 # Advance through real floor and stair waypoints.
var _exterior_path: Array[Vector2] = [] # Retain a bounded checked walk to or from the entrance.
var _exterior_index: int = 0 # Advance along exterior street waypoints.
var _leaving: bool = false # Distinguish a real doorway departure from ordinary furniture travel.
var _decision_elapsed: float = 1.0 # Bound clock reads and path planning decisions.
var _retry_remaining: float = 0.0 # Avoid replanning inaccessible furniture or entrances every physics frame.
var _blocked_seconds: float = 0.0 # Detect native collision obstruction without teleporting through it.

func configure(actor: Villager, definition: Dictionary, record: Dictionary) -> void: # Bind the existing actor to a deterministic household.
    _actor = actor # Preserve identity, health, inventory and relationship ownership.
    home = definition.duplicate(true) # Keep actor ownership independent from population descriptors.
    _record = record # Retain the same record serialized by SaveSystem.
    _original_space = actor._space # Remember the exterior city frame when present.
    _outside_position = _entrance() # Resolve the physical exterior entrance in the original frame.
    var saved: Dictionary = record.get("household", {}) # Restore optional state without changing older saves.
    if String(saved.get("key", "")) == String(home.key): # Restore only state belonging to this same generated home.
        _inside = bool(saved.get("inside", false)) # Preserve off-screen home occupancy.
        _room_position = saved.get("room_position", Vector3.ZERO) # Retain observed furniture travel for a later visit.
        _intention = String(saved.get("activity", "")) # Preserve the saved activity through reparenting before the observed room reconciles its clock.
        var exterior: Vector3 = saved.get("exterior_position", _outside_position) # Restore ordinary resident patrol position as well as inside occupancy.
        if exterior.is_finite(): actor.world_position = _outside_position if _inside else exterior # Keep detached room coordinates out of outdoor streaming.
    if not String(home.get("business", "")).is_empty():
        _inside = true
        actor.world_position = _outside_position
    actor._synchronize_world_position() # Align restored exterior facts with the current floating origin.
    apply_visibility() # Keep occupants invisible outside their closed exterior house.

func is_inside() -> bool: # Expose logical occupancy to streaming and gameplay fixtures.
    return _inside # Distinguish household occupancy from room materialization.

func is_materialized() -> bool: # Report whether this resident occupies the currently visited room.
    return _inside and is_instance_valid(_observer) and _actor._space == _observer # Require the correct active room coordinate frame.

func attach(observer: HouseholdInteriorResidents) -> void: # Observe this household using its existing actor instance.
    _observer = observer # Bind the actual room's navigation and furniture reservations.
    _actor.set_active(true) # Keep the resident's routine updating while exterior streaming is suspended.
    if _inside: _materialize() # Restore an already-home resident in the visited room.
    apply_visibility() # Hide residents still outdoors from the detached room view.

func detach() -> void: # Release room ownership before disposable geometry is removed.
    if is_materialized(): # Preserve the actual observed activity and room position.
        _room_position = _actor.world_position # Retain the current furniture or stair location.
        persist() # Freeze the actor's indoor state before changing coordinate frames.
        interrupt() # Return model and collider ownership to ordinary actor behavior.
        _actor._space = _original_space if is_instance_valid(_original_space) else null # Avoid restoring a city owner that was removed independently.
        _actor.world_position = _outside_position # Keep indoor occupancy anchored to its retained exterior entrance.
        if _actor._space != null or is_instance_valid(_actor._terrain): _actor._synchronize_world_position() # Restore only coordinate frames whose original owner still exists.
    _observer = null # Release disposable room references.
    _activity.clear() # Release room-local furniture anchors.
    _path.clear() # Release the preceding room's native graph path.
    apply_visibility() # Retain logical indoor occupancy without leaving a visible exterior duplicate.
    persist() # Preserve the same resident's return and occupancy facts.

func tick(delta: float, interrupted: bool) -> bool: # Advance household intentions after combat and companion ownership are resolved.
    if interrupted: # Give fights, dialogue and active party travel priority over domestic routines.
        if _actor.is_adventuring_with_player(): _inside = false # Release ordinary home occupancy while party travel owns the actor's live space.
        interrupt() # Wake or stand before another behavior moves the actor.
        return false # Preserve existing combat and party movement.
    _retry_remaining = maxf(0.0, _retry_remaining - delta) # Bound retries after an inaccessible route.
    _decision_elapsed += delta # Bound scene-clock lookup independently from animation updates.
    if _decision_elapsed >= 0.5: # Reconcile ordinary time, accelerated waiting and explicit time changes.
        _decision_elapsed = 0.0 # Restart the low-frequency decision interval.
        var clock: DayNightCycle = _actor.get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle # Resolve the authoritative saved game clock.
        var desired: String = NpcHouseholdSchedule.activity(clock.get_time_of_day_hours() if clock != null else 8.0, int(_actor.get_meta("spawn_seed", _actor._rng.seed)), bool(home.wizard), String(home.get("duty", "")), int(home.slot), not String(home.get("business", "")).is_empty()) # Resolve a stable personal daily intention.
        if desired != _intention: # Start travel only when the daily intention actually changes.
            _intention = desired # Retain the current schedule choice.
            _retry_remaining = 0.0 # Admit a fresh route for the changed intention.
            _leaving = false # Rebuild doorway travel when an explicit time change interrupts departure.
            _path.clear() # Release a superseded furniture or departure walk.
            _exterior_path.clear() # Release a superseded exterior trip.
            interrupt() # Stand or wake before beginning the new activity.
            if desired == "outside" and not _inside: _return_to_street() # Leave conservative entrance bounds through a checked path before ordinary patrol resumes.
    if _inside: # Advance logical or observed household occupancy.
        if not is_materialized() and is_instance_valid(_observer): _materialize() # Bring logical occupancy into the real visited room.
        if _intention == "outside": # Walk back out through the actual entrance before resuming street life.
            if is_materialized(): # Show the resident leaving through the visible room door.
                if not _leaving: # Claim one connected departure walk.
                    _leaving = true # Distinguish doorway travel from furniture use.
                    _path = _observer.navigation.path(_actor.world_position, _observer.room.get_meta("spawn_position")) # Use actual floor and stair circulation to reach the exit.
                    _path_index = 0 # Begin the native departure route.
                if _walk_inside(delta): _leave_home() # Depart only after reaching the real entrance.
            else: _leave_home() # Resume exterior life when the off-screen household visit ends.
        elif is_materialized(): _use_furniture(delta) # Walk to actual furniture and visibly carry out the scheduled activity.
        else: # Keep off-screen indoor households cheap while their exterior actors remain streamable.
            _actor.velocity = Vector3.ZERO # Keep their authoritative exterior anchor stable.
            _actor._play("idle") # Preserve an ordinary resting animation for later observation.
        apply_visibility() # Preserve the correct visible and physical domain after transitions.
        return true # Keep detached room travel away from ordinary flat exterior grounding.
    if not _exterior_path.is_empty() or _intention != "outside": # Complete either the return-home trip or the departure back to patrol streets.
        if _exterior_path.is_empty() and _retry_remaining <= 0.0: _plan_exterior(_outside_position) # Plan a real checked walk to this owner's doorway.
        if _walk_exterior(delta) and _intention != "outside": # Enter only after actual approach movement reaches the retained entrance.
            _inside = true # Retain occupancy independently from materialization.
            _exterior_path.clear() # Release the completed entrance route.
            _actor.velocity = Vector3.ZERO # Stop exterior travel before changing physical domains.
            if is_instance_valid(_observer): _materialize() # Walk into the same room the player currently occupies.
            apply_visibility() # Hide the exterior body or show the observed interior body.
            persist() # Preserve entry through streaming and saves.
        return true # Own movement until the household trip completes.
    apply_visibility() # Keep an ordinary outside resident under existing patrol ownership.
    return false # Resume the actor's authored street route during outdoor periods.

func _entrance() -> Vector3: # Resolve the safe outside door in the actor's original coordinate frame.
    var point: Vector3 = home.outside # Read the actual generated exterior entrance.
    if _original_space != null: point.y = 0.04 # Keep city movement on its physical exterior floor.
    elif _actor._route_sampler != null: point.y = _actor._route_sampler._paths.walking_height(Vector2(point.x, point.z)) + 0.04 # Match authoritative wilderness path height outside the foundation.
    return point # Retain a safe original-space anchor.

func _plan_exterior(goal: Vector3) -> void: # Plan a bounded entrance or street walk without rewriting the authored patrol route.
    _exterior_path = NpcHouseholdPath.find(Vector2(_actor.world_position.x, _actor.world_position.z), Vector2(goal.x, goal.z), _exterior_allowed) # Reuse checked exterior geometry and a narrow owner-only entrance corridor.
    _exterior_index = 0 # Start the new connected walk.
    _retry_remaining = 5.0 # Bound retries if physical or navigational obstacles prevent this trip.

func _exterior_allowed(point: Vector2) -> bool: # Keep home travel off unrelated buildings and unsafe wilderness ground.
    var relative: Vector2 = SettlementSampler.rotate(point - Vector2(home.point.x, home.point.z), -float(home.yaw)) # Resolve this point relative to the owner's own entrance.
    var entrance: bool = absf(relative.x) < 1.1 and relative.y < -float(home.depth) * 0.5 - 1.25 and relative.y > -float(home.depth) * 0.5 - 13.0 # Admit only a narrow passage outside the owner's physical front wall.
    if _original_space != null: return entrance or bool(_original_space.is_walkable(point)) # Let city residents reach their front path through conservative plot navigation bounds.
    if _actor._terrain.has_water_at(point) or BiomeProfile.is_lava(point): return false # Keep household travel on safe dry ground.
    return entrance or not _actor._route_sampler.is_obstructed(point) # Continue avoiding every unrelated house, city reservation and camp clearing.

func _exterior_passing_allowed(point: Vector2) -> bool:
    return _exterior_allowed(point) and absf(_actor._ground_height(point)-_actor.world_position.y) < 0.55

func _walk_exterior(delta: float) -> bool: # Move through actual exterior waypoints using the existing actor body.
    if _exterior_path.is_empty(): # Hold safely while waiting to retry an inaccessible entrance.
        _actor.velocity = Vector3.ZERO # Avoid pushing through blocked geometry.
        _actor._play("idle") # Make the waiting resident visibly pause.
        return false # Enter no home without a connected walk.
    var point: Vector2 = Vector2(_actor.world_position.x, _actor.world_position.z) # Read authoritative exterior position.
    while _exterior_index < _exterior_path.size() and point.distance_to(_exterior_path[_exterior_index]) < 0.28: _exterior_index += 1 # Consume only physically reached route waypoints.
    if _exterior_index >= _exterior_path.size(): # Finish a real connected exterior trip.
        _exterior_path.clear() # Release completed route ownership.
        return true # Report actual arrival.
    var previous_heading: float = _actor.rotation.y
    var direction: Vector2 = ( _exterior_path[_exterior_index] - point).normalized() # Resolve the next checked walking direction.
    _actor.rotation.y = lerp_angle(_actor.rotation.y, atan2(direction.x, direction.y), minf(1.0, delta * 6.0)) # Face the homeward walk naturally.
    _actor.velocity = Vector3(direction.x * 1.65, 0.0, direction.y * 1.65) # Match ordinary resident walking pace.
    _actor._play("walk") # Reuse the resident's actual locomotion clip.
    var before: Vector3 = _actor.global_position # Retain the physical step origin for obstruction detection.
    if _actor._update_cadence.uses_distant_movement() or is_instance_valid(_observer): # Keep frozen or distant exteriors as lightweight checked travel.
        _actor.world_position += Vector3(direction.x, 0.0, direction.y) * minf(1.65 * delta, point.distance_to(_exterior_path[_exterior_index])) # Preserve checked travel without invoking suspended exterior collision.
    else: # Keep nearby visible home approaches collision-backed.
        var steered := _actor.avoid_nearby_actors(Vector2(_actor.velocity.x,_actor.velocity.z),delta,_exterior_passing_allowed)
        _actor.velocity.x = steered.x
        _actor.velocity.z = steered.y
        if steered.length_squared() > 0.01: _actor.rotation.y = lerp_angle(previous_heading,atan2(steered.x,steered.y),minf(1.0,delta*8.0))
        else: _actor._play("idle")
        _actor.velocity.y = 0.0 if _actor.is_on_floor() else maxf(_actor.velocity.y - 24.0 * delta, -20.0) # Retain ordinary grounded actor motion.
        _actor.move_and_slide() # Let physical foundations and other actors block the approach naturally.
        _actor.world_position = _actor._to_world(_actor.global_position) # Retain the actual completed movement.
    var height: float = 0.0 if _original_space != null else _actor._route_sampler._paths.walking_height(Vector2(_actor.world_position.x, _actor.world_position.z)) # Resolve the original world's authoritative ground.
    _actor.world_position.y = height + 0.04 # Keep streamed exterior walks grounded across active collision limits.
    _actor._synchronize_world_position() # Apply only the actual original-space movement.
    _blocked_seconds = _blocked_seconds + delta if before.distance_to(_actor.global_position) < delta * 0.1 else 0.0 # Detect sustained physical obstruction.
    if _blocked_seconds > 2.0: _exterior_path.clear(); _blocked_seconds = 0.0 # Retry later rather than teleporting through a blocked entrance.
    persist() # Keep resident travel recoverable during streaming or quick saving.
    return false # Continue walking until the physical entrance is reached.

func _materialize() -> void: # Place logical indoor occupancy into its one actual observed room.
    _actor._space = _observer # Give existing combat, dialogue and social checks the correct room frame.
    var saved: Dictionary = _record.get("household", {}) # Restore the same resident's last observed room position.
    var start: Vector3 = saved.get("room_position", _observer.room.get_meta("spawn_position")) # Read optional room-local saved movement.
    var actual: Vector3 = _observer.arrival_position(_actor, start) # Admit reachable saved positions with body-clear space for co-residents.
    _actor.world_position = actual if actual.is_finite() else _observer.navigation.nearest(_observer.room.get_meta("spawn_position")) # Begin from a body-clear entrance when furniture or older saves invalidate a position.
    if _record.health.is_dead() and start.is_finite(): _actor.world_position = start # Retain a dead resident's actual room-local corpse location.
    _actor.velocity = Vector3.ZERO # Clear exterior gravity and movement before indoor collision starts.
    _actor._synchronize_world_position() # Move the existing actor and any corpse into the real room frame.
    _path.clear() # Plan against this room's current actual graph.
    _activity.clear() # Reserve actual furniture in the newly observed room.
    _leaving = false # Begin as an occupant rather than a departing actor.
    _retry_remaining = 0.0 # Plan immediately against the newly observed real room instead of retaining an exterior retry delay.
    apply_visibility() # Show the same resident in its observed household.
    var clock: DayNightCycle = _actor.get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle # Resolve the authoritative clock immediately for sleeping residents.
    _intention = NpcHouseholdSchedule.activity(clock.get_time_of_day_hours() if clock != null else 8.0, int(_actor.get_meta("spawn_seed", _actor._rng.seed)), bool(home.wizard), String(home.get("duty", "")), int(home.slot), not String(home.get("business", "")).is_empty()) # Reconcile saved activity with elapsed world time.
    if _intention == "sleep" and String(saved.get("activity", "")) == "sleep" and not _record.health.is_dead(): # Restore an already-sleeping resident directly to their reserved mattress.
        _activity = _observer.reserve(_actor, "sleep", int(home.slot)) # Reclaim the resident's own stable bed.
        if not _activity.is_empty(): _settle() # Preserve the sleeping pose rather than making the resident re-enter from the door.

func _use_furniture(delta: float) -> void: # Walk to the scheduled actual furnishing and remain visibly occupied there.
    if _record.health.is_dead(): return # Keep corpse presentation outside ordinary household activities.
    if _activity.is_empty() and _retry_remaining <= 0.0: # Claim one usable furnishing for the current intention.
        _activity = _observer.reserve(_actor, _intention, int(home.slot)) # Resolve accessible furniture and exclusive seat or bed ownership.
        if _activity.is_empty(): _retry_remaining = 2.0; _actor._play("idle"); return # Wait when no appropriate free furnishing is reachable.
        _path = _observer.navigation.path(_actor.world_position, _activity.approach) # Follow actual room floors and stairs to the furnishing.
        _path_index = 0 # Begin from the current physical position.
        if _path.is_empty(): _observer.release(_actor); _activity.clear(); _retry_remaining = 2.0; return # Leave unreachable furniture decorative instead of teleporting to it.
    if _activity.is_empty(): return # Wait cheaply until a bounded retry is due.
    if not pose.activity.is_empty(): # Hold the completed activity on its actual furniture.
        _actor.velocity = Vector3.ZERO # Keep bed and seat use stable.
        _actor._play("idle") # Supply the ordinary breathing pose before procedural household gestures.
        return # Wait for clock changes or gameplay interruption.
    if _walk_inside(delta): _settle() # Begin the furniture pose only after a real connected walk arrives.

func _walk_inside(delta: float) -> bool: # Move along actual three-dimensional interior circulation.
    if _path.is_empty(): return false # Reject unconnected destinations explicitly.
    while _path_index < _path.size() and Vector2(_actor.world_position.x - _path[_path_index].x, _actor.world_position.z - _path[_path_index].z).length() < 0.12 and absf(_actor.world_position.y - _path[_path_index].y) < 0.24: _path_index += 1 # Advance only after reaching the correct physical storey and horizontal position.
    if _path_index >= _path.size(): _observer.release_stairs(_actor); return true # Release narrow stair traffic after reaching the actual destination.
    var vertical: bool = false # Detect real floor changes before claiming narrow-flight traffic.
    for point: Vector3 in _path: # Inspect this bounded route for vertical circulation.
        if absf(point.y - _path[0].y) > 0.3: vertical = true; break # Distinguish stair use from same-floor furniture walks.
    if vertical and not _observer.claim_stairs(_actor): _actor.velocity = Vector3.ZERO; _actor._play("idle"); return false # Let the existing stair user finish before entering a narrow opposing flight.
    var target: Vector3 = _path[_path_index] # Resolve the next real floor or stair waypoint.
    var direction: Vector2 = Vector2(target.x - _actor.world_position.x, target.z - _actor.world_position.z).normalized() # Leave vertical climbing to native ramp collision.
    _actor.velocity.x = direction.x * 1.25 # Walk comfortably indoors without sliding at full outdoor speed.
    _actor.velocity.z = direction.y * 1.25 # Preserve the same pace on both horizontal axes.
    _actor.velocity.y = 0.0 if _actor.is_on_floor() else maxf(_actor.velocity.y - 24.0 * delta, -20.0) # Apply ordinary native grounded gravity.
    _actor.rotation.y = lerp_angle(_actor.rotation.y, atan2(direction.x, direction.y), minf(1.0, delta * 6.0)) # Face the actual interior walk.
    _actor._play("walk") # Reuse the actor's real locomotion animation.
    var before: Vector3 = _actor.global_position # Retain actual motion before checking a small native stair-slab lip.
    _actor.move_and_slide() # Let stairs, furniture and other residents participate in real physics.
    var blocked: bool = Vector2(_actor.global_position.x - before.x, _actor.global_position.z - before.z).length() < delta * 0.1
    if blocked: _step_lip(direction) # Permit only a checked small floor seam when ordinary capsule movement is blocked.
    _actor.world_position = _observer.to_local(_actor.global_position) # Retain actual room-local progress without exterior grounding correction.
    _blocked_seconds = _blocked_seconds + delta if blocked else 0.0
    if _blocked_seconds >= 0.9:
        _blocked_seconds = 0.0
        var replacement: PackedVector3Array = _observer.route_around_residents(_actor, _path[_path.size() - 1])
        if not replacement.is_empty(): _path = replacement; _path_index = 0
    persist() # Keep floor and activity travel safe through saves and room disposal.
    return false # Continue until the connected destination is physically reached.

func _settle() -> void: # Use the furnishing only after completing its body-clear approach.
    _actor.world_position = _activity.pose # Settle onto the actual seat or mattress from its reached approach.
    _actor.rotation.y = float(_activity.yaw) # Face the actual work surface or pillow end.
    _actor.velocity = Vector3.ZERO # Release walking motion before resting or working.
    _actor._synchronize_world_position() # Align the actor with its reserved actual furnishing.
    pose.set_activity(_actor, String(_activity.get("posture", _activity.kind))) # Apply a reversible sitting, lying or working pose.
    _actor._play("idle") # Preserve the model's existing idle breathing clip.
    apply_visibility() # Keep posture physics stable inside its furnishing envelope.
    persist() # Preserve the settled household activity.

func _leave_home() -> void: # Return through the same exterior doorway without creating a new NPC.
    interrupt() # Stand or wake before ordinary exterior movement resumes.
    _actor._space = _original_space # Restore the city or wilderness coordinate frame.
    _actor.world_position = _outside_position # Match the actual entered exterior door.
    _actor._synchronize_world_position() # Return the same persistent actor to its house entrance.
    _inside = false # Release logical household occupancy.
    _leaving = false # Release the completed room departure.
    _path.clear() # Release detached room waypoints.
    _return_to_street() # Walk back to the existing patrol circuit before releasing home travel.
    apply_visibility() # Show the resident outside only when the player is outside this home.
    persist() # Retain the completed household departure.

func interrupt() -> void: # Yield domestic behavior cleanly to dialogue, combat or a changed schedule.
    _decision_elapsed = 1.0 # Reconcile explicit time changes before reclaiming a just-interrupted activity.
    var resting: bool = pose.activity in ["sleep", "eat", "sit"] # Remember whether the actor occupies a seat or mattress rather than walking ground.
    if _record.health.is_dead(): pose.activity = "" # Leave the imported visual under physical corpse ownership.
    else: pose.restore(_actor) # Restore ordinary imported visual ownership for living residents.
    if resting and is_materialized() and not _activity.is_empty() and not _record.health.is_dead(): # Stand on the reached body-clear approach before movement resumes.
        _actor.world_position = _activity.approach # Recover the real standing point beside the furnishing.
        _actor._synchronize_world_position() # Align the existing body with the free walking surface.
    if is_instance_valid(_observer): _observer.release(_actor) # Release exclusive furniture ownership when leaving the pose.
    _activity.clear() # Require a fresh reserved activity before another pose starts.
    apply_visibility() # Restore ordinary living collision after waking or standing.

func apply_visibility() -> void: # Keep an actor in exactly one visible household or exterior domain.
    var show: bool = _actor.is_adventuring_with_player() or is_materialized() or (not _inside and not is_instance_valid(_observer)) # Hide outdoor bodies while the player observes their detached home.
    _actor.visible = show # Keep the same imported model without an exterior duplicate.
    var alive: bool = not _record.health.is_dead() and _actor.is_physics_processing() # Preserve dead-body ownership and ordinary streaming deactivation.
    _actor.collision_layer = 4 if show and alive else 0 # Keep visible living residents available to interaction and combat rays.
    _actor.collision_mask = 0 if not show or not alive or pose.activity in ["sleep", "eat", "sit"] else 1 | 4 # Hold resting bodies on furniture without resolving them through its physical shell.
    if is_instance_valid(_actor._ragdoll): # Preserve retained corpse presentation and physics ownership.
        _actor._ragdoll.visible = show # Keep the corpse in the same visible domain as its actor.
        _actor._ragdoll.process_mode = Node.PROCESS_MODE_INHERIT if show else Node.PROCESS_MODE_DISABLED # Freeze off-screen household bones instead of simulating invisible bodies outside their home.
        _actor._ragdoll.set_terrain(null if is_materialized() else _actor._terrain) # Keep detached interior corpses out of outdoor water queries.

func persist() -> void: # Save only existing codec-supported values inside the persistent NPC record.
    if home.is_empty(): return # Leave actors without household ownership unchanged.
    if is_materialized(): _room_position = _actor.world_position # Capture actual observed floor or furniture position.
    _record["household"] = {"key": String(home.key), "inside": _inside, "room_position": _room_position, "exterior_position": _outside_position if _inside or _actor.is_adventuring_with_player() else _actor.world_position, "activity": pose.activity if not pose.activity.is_empty() else _intention} # Preserve occupancy and routine intent through streaming and game saves.
    if _record.health.is_dead() and _inside: _record["position"] = _outside_position # Keep detached corpse coordinates out of exterior spawning.

func room_floor_height(point: Vector2, y: float) -> float: # Expose real household storey support to ordinary combat movement.
    return _observer.navigation.floor_height(point, y) if is_materialized() else y # Keep exterior and detached room grounding separate.

func _step_lip(direction: Vector2) -> void: # Step across a small stair-to-slab seam without jumping or crossing furniture.
    var motion: Vector3 = Vector3(direction.x, 0.0, direction.y) * 0.2 # Inspect the immediate standing step ahead.
    var point: Vector3 = _actor.global_position + motion # Resolve the prospective feet location.
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.2, point - Vector3.UP * 0.05, 1) # Require actual nearby floor support ahead.
    query.exclude = [_actor.get_rid()] # Keep the resident's own body out of floor probing.
    var hit: Dictionary = _actor.get_world_3d().direct_space_state.intersect_ray(query) # Query actual room collision rather than sampled floor metadata.
    if hit.is_empty(): return # Never step across an unsupported gap.
    var rise: float = float(hit.position.y) - _actor.global_position.y # Resolve the actual physical seam height.
    if rise <= 0.005 or rise > 0.16: return # Reject furniture tops and meaningful vertical obstacles.
    var raised: Transform3D = _actor.global_transform # Preserve the current standing body transform.
    raised.origin.y += rise + 0.003 # Inspect a tiny clearance above the supported step.
    if _actor.test_move(_actor.global_transform, Vector3.UP * (rise + 0.003)) or _actor.test_move(raised, motion): return # Require both headroom and a body-clear forward step.
    _actor.global_position.y = raised.origin.y # Complete only the checked supported floor-seam adjustment.

func on_death() -> void: # Keep an observed household death tagged to the room where it actually occurred.
    if is_instance_valid(_observer) and absf(_actor.global_position.y - _observer.global_position.y) < 32.0: # Recognize an actual observed-room occupant, including a newly recruited companion.
        _inside = true # Retain the corpse's logical household ownership.
        _actor._space = _observer # Keep ordinary corpse coordinates in the correct visited room frame.
        _actor.world_position = _observer.to_local(_actor.global_position) # Capture actual room-local death location without moving the visual.
        _observer.release(_actor) # Release furniture and narrow stair claims after death.
    persist() # Preserve safe exterior spawning alongside tagged interior corpse position.

func _return_to_street() -> void: # Rejoin a validated authored route through a checked home-entrance corridor.
    var point: Vector2 = Vector2(_actor.world_position.x, _actor.world_position.z) # Resolve the actor's actual original-space position.
    var nearest: Vector2 = _actor.route[0] # Select a real authored patrol waypoint.
    for candidate: Vector2 in _actor.route: # Find the shortest existing street return.
        if candidate.distance_squared_to(point) < nearest.distance_squared_to(point): nearest = candidate # Keep the return short without inventing unsafe street points.
    _actor._waypoint = _actor.route.find(nearest) # Resume the authored circuit from its actually reached waypoint.
    _actor._advance_after_wait = false # Preserve the selected return until the checked trip completes.
    _plan_exterior(Vector3(nearest.x, _outside_position.y, nearest.y)) # Own movement until the actor is outside conservative house navigation bounds.

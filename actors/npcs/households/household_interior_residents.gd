extends Node3D # Bring a visited household's existing residents into its real disposable interior.
class_name HouseholdInteriorResidents # Own furniture reservations and resident lifetime across one room visit.

var room: Node3D # Retain the current room geometry and activity metadata.
var navigation: HouseholdInteriorNavigation = HouseholdInteriorNavigation.new() # Share one floor-and-stair graph among observed residents.
var _activities: Array[Dictionary] = [] # Retain only accessible actual furnishings.
var _residents: Array[Dictionary] = [] # Remember each actor's original parent without cloning persistent NPCs.
var _claims: Dictionary[String, int] = {} # Reserve individual beds and seats exclusively.
var _stair_owner: int = 0 # Serialize narrow returning-stair traffic without opposing bodies blocking each other.
var _released: bool = false # Release room ownership exactly once before geometry disposal.

func initialize(owner_room: Node3D, key: String) -> void: # Observe only residents assigned to this exact generated household.
    room = owner_room # Bind actual room architecture.
    var actors: Array[Villager] = [] # Retain the existing local residents matching this household.
    for candidate: Node in get_tree().get_nodes_in_group("npc"): # Inspect the bounded live population once per visit.
        if not candidate is Villager: continue # Keep other actor types outside household ownership.
        var npc: Villager = candidate as Villager # Resolve the existing persistent actor.
        if npc.home_routine == null or String(npc.home_routine.home.key) != key or npc.is_adventuring_with_player(): continue # Observe this household's own non-party inhabitants.
        actors.append(npc) # Retain the original NPC instead of spawning an interior duplicate.
    if actors.is_empty(): return # Avoid constructing a navigation graph for an uninhabited visited building.
    navigation.build(room) # Compose one bounded real-room walking graph behind the loading screen.
    _activities = HouseholdFurnitureActivities.create(room, navigation) # Derive actual accessible furniture uses.
    for npc: Villager in actors: # Transfer observation ownership without changing identity or inventory.
        _residents.append({"actor": npc, "parent": weakref(npc.get_parent())}) # Retain original population ownership without pinning a streamed parent.
        if is_instance_valid(npc._ragdoll): npc._ragdoll.reparent(self, true) # Keep a retained corpse's sibling visual under the same observed room lifetime.
        npc.reparent(self, true) # Let household routines run while the exterior subtree is suspended.
        npc.home_routine.attach(self) # Reconcile logical occupancy with the actual observed room.
    NearbyActorIndex.invalidate() # Refresh perception after real actors change physical domains.

func arrival_position(actor: Villager, desired: Vector3) -> Vector3:
    # Several off-screen occupants may have no previous room position. Give each
    # body a nearby clear arrival instead of stacking them at the same entrance.
    var start: Vector3 = navigation.nearest(desired, 0.8)
    if not start.is_finite(): start = navigation.nearest(room.get_meta("spawn_position"))
    for ring: int in range(6):
        for offset: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2.ONE, -Vector2.ONE]:
            var point: Vector3 = navigation.nearest(start + Vector3(offset.x, 0, offset.y) * float(ring) * 0.8, 0.5)
            if not point.is_finite() or absf(point.y - start.y) > 0.12: continue
            var occupied: bool = false
            for saved: Dictionary in _residents:
                var other: Villager = saved.actor as Villager
                if is_instance_valid(other) and other != actor and other.home_routine.is_materialized() and other.world_position.distance_to(point) < 0.75:
                    occupied = true
                    break
            if not occupied and not navigation.path(start, point).is_empty(): return point
    return start

func route_around_residents(actor: Villager, target: Vector3) -> PackedVector3Array:
    var occupants: Array[Vector3] = []
    for saved: Dictionary in _residents:
        var other: Villager = saved.actor as Villager
        if is_instance_valid(other) and other != actor and other.home_routine.is_materialized():
            occupants.append(other.world_position)
    return navigation.path_avoiding(actor.world_position, target, occupants)

func reserve(actor: Villager, requested: String, preferred: int) -> Dictionary: # Reserve actual furniture with bounded sensible fallbacks for small homes.
    var kinds: Array[String] = [requested] # Prefer the scheduled real furnishing.
    if requested != "sleep": # Keep beds reserved for sleeping rather than silently substituting them for another activity.
        for kind: String in ["sit", "work", "cook", "relax"]: # Offer standing household work when a compact house lacks the requested seat.
            if not kinds.has(kind): kinds.append(kind) # Retain each fallback kind once.
    for kind: String in kinds: # Try only accessible actual furnishings.
        var candidates: Array[Dictionary] = [] # Retain slots matching this activity kind.
        for activity: Dictionary in _activities: # Inspect the bounded room furniture inventory.
            if not String(activity.get("role", "")).is_empty() and String(activity.role) != actor.role: continue
            if int(activity.get("slot", -1)) >= 0 and int(activity.slot) != preferred: continue # Keep each guard's assigned bunk private.
            if String(activity.kind) == kind: candidates.append(activity) # Retain appropriate real furniture.
        for offset: int in range(candidates.size()): # Prefer a stable own-bed index while allowing another free same-kind slot.
            var activity: Dictionary = candidates[posmod(preferred + offset, candidates.size())] # Resolve deterministic household allocation.
            var key: String = activity.key # Read this actual furnishing's stable room identity.
            if _claims.has(key) and _claims[key] != actor.get_instance_id(): continue # Keep beds and seats exclusive to their current user.
            _claims[key] = actor.get_instance_id() # Claim the actual usable furniture.
            return activity.duplicate() # Give behavior detached activity facts without exposing reservation records.
    return {} # Wait safely if no appropriate reachable furniture is free.

func claim_stairs(actor: Villager) -> bool: # Admit one resident at a time to the narrow returning flights.
    if _stair_owner != 0 and _stair_owner != actor.get_instance_id(): return false # Keep opposing stair walks from blocking each other head-on.
    _stair_owner = actor.get_instance_id() # Retain the current vertical-circulation owner.
    return true # Permit the connected native stair walk.

func release_stairs(actor: Villager) -> void: # Release a completed or interrupted staircase crossing.
    if _stair_owner == actor.get_instance_id(): _stair_owner = 0 # Preserve another actor's traffic ownership.

func release(actor: Villager) -> void: # Release this actor's furnishings when waking, leaving or yielding to gameplay.
    for key: String in _claims.keys(): # Inspect bounded current furniture reservations.
        if _claims[key] == actor.get_instance_id(): _claims.erase(key) # Release only this resident's actual claimed slots.
    release_stairs(actor) # Yield vertical circulation after interruption or departure.

func release_residents() -> void: # Restore original ownership before the room and its navigation are discarded.
    if _released: return # Keep explicit exits and tree teardown idempotent.
    _released = true # Claim resident disposal ownership once.
    for saved: Dictionary in _residents: # Restore the exact resident instances admitted on entry.
        if not is_instance_valid(saved.actor): continue # Tolerate an actor removed independently during gameplay.
        var actor: Villager = saved.actor # Resolve the surviving persistent household actor.
        actor.home_routine.detach() # Freeze household state and restore its original coordinate domain.
        var parent: Node = saved.parent.get_ref() # Resolve the original streamed population owner when it still exists.
        if actor.is_adventuring_with_player(): # Respect recruitment that transferred ownership during the room visit.
            continue # Leave the active companion under the party component's current scene owner.
        if is_instance_valid(parent) and not parent.is_queued_for_deletion(): # Return the ordinary resident to a retained live exterior.
            if is_instance_valid(actor._ragdoll): actor._ragdoll.reparent(parent, true) # Keep retained corpse visuals outside disposable room ownership.
            actor.reparent(parent, true) # Preserve the same NPC without duplicate spawns on room revisits.
        else: actor.queue_free() # Let later deterministic streaming restore the saved resident when its exterior owner disappeared.
    _residents.clear() # Release room observation references.
    _claims.clear() # Release exclusive room furniture ownership.
    _stair_owner = 0 # Release room-local staircase ownership.
    NearbyActorIndex.invalidate() # Refresh perception after the original actors return outside.

func is_walkable(point: Vector2) -> bool: # Support the existing villager social/combat space contract.
    var actual: Vector3 = navigation.nearest(Vector3(point.x, 0.08, point.y), 1.0) # Resolve an actual body-clear main-floor surface.
    return actual.is_finite() # Keep ordinary room movement off furniture and walls.

func _exit_tree() -> void: # Protect residents if an observed room is removed outside the ordinary exit flow.
    release_residents() # Restore surviving household actors before their disposable room owner disappears.

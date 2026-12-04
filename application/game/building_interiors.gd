extends Node3D
class_name BuildingInteriors

const INTERIOR_ORIGIN := Vector3(0.0, 1000.0, 0.0)
const INTERACTION_DISTANCE := 4.5
var _player: FirstPersonPlayer
var _terrain: InfiniteTerrain
var _active_room: Node3D
var _active_exterior: Node3D
var _active_world_position := Vector3.ZERO
var _busy := false
var _return_yaw: float = 0.0 # Retain the exterior door facing independently from disposable interior look input.
var _household_residents: HouseholdInteriorResidents # Own same-instance resident observation during the current room visit.
var _exterior_state: InteriorExteriorState = InteriorExteriorState.new() # Own exact suspended exterior states for this room visit.

func initialize(player: FirstPersonPlayer, terrain: InfiniteTerrain) -> void:
    _player = player
    _terrain = terrain

func _unhandled_input(event: InputEvent) -> void:
    if _busy or _player == null or not _player._gameplay_input_enabled or not _player.is_physics_processing() or not event.is_action_pressed("Interact") or event.is_echo(): return # Respect modal gameplay ownership and suspended travel before interacting with a building.
    if _active_room != null:
        var exit: Vector3 = _active_room.to_global(_active_room.get_meta("exit_position", Vector3.ZERO)) # Resolve the actual entry door in the generated room.
        var camera: Camera3D = _player.get_view_camera() # Resolve the actual first-person interaction direction.
        var facing_exit: bool = camera != null and (-camera.global_basis.z).dot((exit + Vector3.UP * 0.45 - camera.global_position).normalized()) > 0.6 # Require looking toward the exit instead of intercepting container interactions from the doorway.
        if facing_exit and _active_room.to_local(_player.global_position).y < 0.75 and _player.global_position.distance_to(exit) <= 2.0: # Leave only at the exit so room containers can use the same interaction action.
            _door_rumble()
            _leave_room() # Restore the correct exterior through existing travel ownership.
            get_viewport().set_input_as_handled() # Keep exit activation away from loot and other interactions.
        return # Leave ordinary room interactions available away from the exit.
    var building := _nearest_building()
    if building != null:
        if CityHousing.locked(building): OddityHaptics.pattern([[0.5, 0.2, 0.05], [0.0, 0.0, 0.06], [0.5, 0.2, 0.05]]) # Rattling a locked handle.
        elif not _busy: _door_rumble()
        _enter_room(building)
        get_viewport().set_input_as_handled()

func _door_rumble() -> void:
    OddityHaptics.pattern([[0.45, 0.15, 0.05], [0.08, 0.15, 0.12], [0.2, 0.55, 0.09]]) # Latch, swing and thud.

func _nearest_building() -> Node3D:
    var best: Node3D
    var best_distance := INTERACTION_DISTANCE
    var cities: CityTravel = get_node_or_null("../CityTravel")
    if cities != null and cities.active != null:
        return _nearest_house(cities.active)
    for collection_name in ["_homes", "_towns"]:
        var collection: Dictionary = get_node("../World/Settlements").get(collection_name)
        for root in collection.values():
            if not is_instance_valid(root): continue
            var candidate: Node3D = root if root.has_meta("house_parameters") else _nearest_house(root)
            if candidate == null: continue
            var distance: float = _player.global_position.distance_to(_exterior_door(candidate)) # Compare the entrance rather than the building centre so deep houses remain enterable.
            if distance < best_distance:
                best = candidate
                best_distance = distance
    return best

func _nearest_house(town: Node3D) -> Node3D:
    var best: Node3D
    var distance := INTERACTION_DISTANCE
    for child in town.get_children():
        if child.has_meta("house_parameters"):
            var door: Vector3 = _exterior_door(child) # Share the same real entrance query used by standalone houses.
            var value := _player.global_position.distance_to(door)
            if value < distance: best = child; distance = value
    return best

func _exterior_door(exterior: Node3D) -> Vector3: # Resolve the usable entrance from authored building metadata.
    var parameters: Dictionary = exterior.get_meta("house_parameters") # Read the actual generated building dimensions.
    return exterior.to_global(Vector3(0.0, 1.0, -float(parameters.depth) * 0.5 - 0.8)) # Keep exterior interaction aligned with the front doorway.

func _enter_room(exterior: Node3D) -> void:
    if CityHousing.locked(exterior):
        var save: SaveSystem = get_node_or_null("../SaveSystem") as SaveSystem
        if save != null: save._show_notice("This Home Is For Sale. Speak To The King.")
        return
    if _busy or _active_room != null or not is_instance_valid(exterior): return # Reject overlapping travel and stale streamed entrances.
    _busy = true # Claim building travel before any asynchronous loading.
    _player.set_physics_process(false) # Stop movement before freezing the exterior collision space.
    _player.velocity = Vector3.ZERO # Discard outdoor motion before entering the detached room.
    _active_exterior = exterior # Retain the selected house before loading can yield.
    _return_yaw = exterior.global_rotation.y # Preserve the outward door direction for returning to rotated houses.
    _active_world_position = _terrain.local_to_world_position(exterior.global_position)
    var parameters: Dictionary = exterior.get_meta("house_parameters", {"width": 8.0, "depth": 8.0, "floors": 1})
    _active_world_position = _terrain.local_to_world_position(exterior.to_global(Vector3(0,1,-float(parameters.depth)*.5-2)))
    parameters = parameters.duplicate() # Keep interior context changes separate from retained exterior metadata.
    parameters["modules"] = exterior.get_meta("house_modules", []) # Include every exact generated wing and upper-floor volume.
    parameters["interior_key"] = "house:%d:%s" % [int(parameters.get("seed", 1)), String(exterior.name)] # Preserve household container stock across disposable room visits.
    var population: VillagerPopulationStreamer = get_node_or_null("../World/Villagers") as VillagerPopulationStreamer # Resolve the normal outdoor household population owner.
    if population != null: population.prepare_household(exterior, String(parameters.interior_key)) # Admit appropriate existing residents before suspending their source subtree.
    _exterior_state.suspend(get_parent(), _player) # Keep outdoor streaming and actors at the retained entrance rather than the interior origin.
    var loading: LoadingScreen = get_node_or_null("../LoadingScreen") # Resolve the existing loading overlay independently from exterior suspension.
    if loading != null: await loading.begin("Entering %s…" % String(exterior.get_meta("building_title", "building"))) # Present travel after its exterior state is protected.
    _active_room = _build_room(parameters)
    add_child(_active_room)
    _household_residents = HouseholdInteriorResidents.new() # Observe this home's existing occupants without spawning clones.
    _household_residents.name = "Household Residents" # Identify native household observation ownership.
    _active_room.add_child(_household_residents) # Tie navigation and reservations to the current real room.
    _household_residents.initialize(_active_room, String(parameters.interior_key)) # Restore household occupants and real furniture routines.
    _player.initialize_environment(null)
    _player.global_position = _active_room.to_global(_active_room.get_meta("spawn_position", Vector3(0.0, 0.2, -float(parameters.depth) * 0.5 + 1.1))) # Enter through a clear ground-floor doorway instead of spawning among rear furniture.
    _player.rotation.y = PI
    await get_tree().physics_frame
    await get_tree().physics_frame # Let new static collision register before resuming grounded movement.
    _player.set_physics_process(true)
    if loading != null: loading.finish()
    _busy = false

func _leave_room() -> void:
    if _busy or _active_room == null: return # Keep direct callers from overlapping or leaving a missing room.
    _busy = true # Claim exit travel before loading yields.
    _player.set_physics_process(false) # Guard saving and movement throughout the loading overlay.
    _player.velocity = Vector3.ZERO # Stop room movement before asynchronous exit preparation.
    var loading: LoadingScreen = get_node_or_null("../LoadingScreen")
    if loading != null: await loading.begin("Leaving building…")
    if _household_residents != null: _household_residents.release_residents() # Restore actual resident ownership before deleting their disposable home.
    _household_residents = null # Release the preceding household observation owner.
    _active_room.queue_free()
    _active_room = null
    var cities: CityTravel = get_node_or_null("../CityTravel")
    _player.initialize_environment(null if cities != null and cities.active != null else _terrain)
    _player.global_position = _terrain.world_to_local_position(_active_world_position)
    _player.rotation.y = _return_yaw # Face away from the correct exterior door after leaving the room.
    _exterior_state.restore() # Reactivate the retained doorway collision while preserving city-owned wilderness suspension.
    await get_tree().physics_frame
    await get_tree().physics_frame # Synchronize restored physics objects before moving the player again.
    if loading != null: loading.finish()
    _player.set_physics_process(true) # Resume gameplay only after exterior collision has synchronized.
    _active_exterior = null
    _busy = false

func _build_room(parameters: Dictionary) -> Node3D: # Delegate deterministic connected architecture and furnishing to the interior composition.
    if String(parameters.get("interior_kind", "")) == "castle":
        return CastleInteriorBuilder.build(parameters, INTERIOR_ORIGIN)
    return HouseInteriorBuilder.build(parameters, INTERIOR_ORIGIN) # Keep travel ownership separate from static room construction.

func get_save_position() -> Vector3: # Keep wilderness saves outside disposable building interiors.
    return _active_world_position if _active_room != null else _terrain.local_to_world_position(_player.global_position) # Preserve a safe return doorway while leaving ordinary exterior saves unchanged.

func get_save_yaw() -> float: # Pair exterior save positions with their safe outward doorway facing.
    return _return_yaw if _active_room != null else _player.rotation.y # Preserve ordinary look direction when the player is outside.

func _exit_tree() -> void: # Release suspended roots if this controller is removed independently from the game.
    if is_instance_valid(_household_residents): _household_residents.release_residents() # Retain surviving resident identities through controller teardown.
    _exterior_state.restore() # Avoid leaving surviving exterior systems disabled after controller teardown.

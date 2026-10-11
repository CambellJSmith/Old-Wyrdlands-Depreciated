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
            _leave_room() # Restore the correct exterior through existing travel ownership.
            get_viewport().set_input_as_handled() # Keep exit activation away from loot and other interactions.
        return # Leave ordinary room interactions available away from the exit.
    var building := _nearest_building()
    if building != null:
        _enter_room(building)
        get_viewport().set_input_as_handled()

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
    _busy = true
    var loading: LoadingScreen = get_node_or_null("../LoadingScreen")
    if loading != null: await loading.begin("Entering building…")
    _active_exterior = exterior
    _return_yaw = exterior.global_rotation.y # Preserve the outward door direction for returning to rotated houses.
    _active_world_position = _terrain.local_to_world_position(exterior.global_position)
    var parameters: Dictionary = exterior.get_meta("house_parameters", {"width": 8.0, "depth": 8.0, "floors": 1})
    _active_world_position = _terrain.local_to_world_position(exterior.to_global(Vector3(0,1,-float(parameters.depth)*.5-2)))
    parameters = parameters.duplicate() # Keep interior context changes separate from retained exterior metadata.
    parameters["modules"] = exterior.get_meta("house_modules", []) # Include every exact generated wing and upper-floor volume.
    parameters["interior_key"] = "house:%d:%s" % [int(parameters.get("seed", 1)), String(exterior.name)] # Preserve household container stock across disposable room visits.
    _active_room = _build_room(parameters)
    add_child(_active_room)
    _player.set_physics_process(false)
    _player.velocity = Vector3.ZERO
    _player.initialize_environment(null)
    _player.global_position = _active_room.to_global(_active_room.get_meta("spawn_position", Vector3(0.0, 0.2, -float(parameters.depth) * 0.5 + 1.1))) # Enter through a clear ground-floor doorway instead of spawning among rear furniture.
    _player.rotation.y = PI
    await get_tree().physics_frame
    _player.set_physics_process(true)
    if loading != null: loading.finish()
    _busy = false

func _leave_room() -> void:
    _busy = true
    var loading: LoadingScreen = get_node_or_null("../LoadingScreen")
    if loading != null: await loading.begin("Leaving building…")
    _player.set_physics_process(false) # Suspend movement before removing the room beneath the player.
    _player.velocity = Vector3.ZERO # Clear falling or stair motion before restoring the exterior doorway.
    _active_room.queue_free()
    _active_room = null
    var cities: CityTravel = get_node_or_null("../CityTravel")
    _player.initialize_environment(null if cities != null and cities.active != null else _terrain)
    _player.global_position = _terrain.world_to_local_position(_active_world_position)
    _player.rotation.y = _return_yaw # Face away from the correct exterior door after leaving the room.
    await get_tree().physics_frame
    if loading != null: loading.finish()
    _player.set_physics_process(true) # Resume gameplay only after exterior collision has synchronized.
    _active_exterior = null
    _busy = false

func _build_room(parameters: Dictionary) -> Node3D: # Delegate deterministic connected architecture and furnishing to the interior composition.
    return HouseInteriorBuilder.build(parameters, INTERIOR_ORIGIN) # Keep travel ownership separate from static room construction.

func get_save_position() -> Vector3: # Keep wilderness saves outside disposable building interiors.
    return _active_world_position if _active_room != null else _terrain.local_to_world_position(_player.global_position) # Preserve a safe return doorway while leaving ordinary exterior saves unchanged.

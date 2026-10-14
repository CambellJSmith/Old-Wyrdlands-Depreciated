extends SceneTree

const GAME: PackedScene = preload("res://application/game/game.tscn")

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var city: Node3D = Node3D.new()
    root.add_child(city)
    var exterior: Node3D = CastleResidence.exterior(city, 126)
    var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate()
    parameters["interior_key"] = CastleResidence.home(exterior, "king").key
    var room: Node3D = CastleInteriorBuilder.build(parameters)
    root.add_child(room)
    assert(room.get_meta("castle_rooms").size() == 10)
    assert(room.get_node("Interior Geometry").mesh.get_surface_count() == 1)
    var navigation: HouseholdInteriorNavigation = HouseholdInteriorNavigation.new()
    navigation.build(room)
    var start: Vector3 = room.get_meta("spawn_position")
    var target: Vector3 = navigation.nearest(Vector3(0, 0.08, 6.2))
    var ordinary_path: PackedVector3Array = navigation.path(start, target)
    var occupants: Array[Vector3] = [Vector3(0, 0.08, 0)]
    var detour: PackedVector3Array = navigation.path_avoiding(start, target, occupants)
    assert(not detour.is_empty() and detour[detour.size() - 1].distance_to(target) < 0.15)
    for point: Vector3 in detour: assert(point.distance_to(occupants[0]) > 0.65)
    assert(navigation.path(start, target) == ordinary_path, "Detours must restore the shared graph")
    var activities: Array[Dictionary] = HouseholdFurnitureActivities.create(room, navigation)
    var kinds: Dictionary[String, int] = {}
    var keys: Array[String] = []
    for activity: Dictionary in activities:
        kinds[activity.kind] = kinds.get(activity.kind, 0) + 1
        keys.append(activity.key)
        assert(not navigation.path(room.get_meta("spawn_position"), activity.approach).is_empty())
    print("CASTLE ACTIVITIES ", kinds, " keys ", keys)
    assert(kinds.get("sleep", 0) == 7, "Every guard and the king must have a reachable bed")
    assert(kinds.get("watch", 0) == 2 and kinds.get("audience", 0) == 1)
    assert(kinds.get("eat", 0) >= 7)
    for name_value: String in ["Throne Back", "Canopy Post", "Bound Folio", "Armoury Sword", "Banquet Tabletop", "Kitchen Worktop", "Stained Glass", "Heraldic Banner"]:
        var found: bool = false
        for feature: Dictionary in room.get_meta("interior_features"):
            if feature.name == name_value: found = true
        assert(found, name_value)
    var observer: HouseholdInteriorResidents = HouseholdInteriorResidents.new()
    room.add_child(observer)
    observer.navigation = navigation
    observer._activities = activities
    var king: Villager = Villager.new()
    king.role = "city_king"
    var king_bed: Dictionary = observer.reserve(king, "sleep", 0)
    assert(king_bed.key == "royal_bed")
    observer.release(king)
    for slot: int in range(6):
        var guard: Villager = Villager.new()
        guard.role = "city_knight"
        var bed: Dictionary = observer.reserve(guard, "sleep", slot)
        assert(bed.key == "guard_bed_%d" % slot)
        observer.release(guard)
        guard.free()
    king.free()
    for hour: float in [0, 3, 6, 9, 12, 15, 18, 21]:
        var day: String = RoyalHouseholdSchedule.activity(hour, "royal_guard", 0)
        var night: String = RoyalHouseholdSchedule.activity(hour, "royal_guard", 1)
        assert(day == "watch" or night == "watch", "The throne hall must retain a watch")
    assert(RoyalHouseholdSchedule.activity(10, "king", 0) == "audience")
    assert(RoyalHouseholdSchedule.activity(23, "king", 0) == "sleep")
    assert(RoyalHouseholdSchedule.activity(10, "city_guard", 3) == "outside")
    assert(RoyalHouseholdSchedule.activity(23, "city_guard", 3) == "sleep")
    room.free()
    city.free()
    print("PASS castle: furnished rooms, connected floors, seven private beds, throne, watch posts, shared dining and clock-driven royal duties")
    quit()

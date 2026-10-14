extends SceneTree

const GAME: PackedScene = preload("res://application/game/game.tscn")
const LIFE: GDScript = preload("res://actors/npcs/households/tests/check_household_life.gd")
var _clock: DayNightCycle
var _king: Villager
var _guards: Array[Villager] = []

func _initialize() -> void: run.call_deferred()

func run() -> void:
    _clock = LIFE.Clock.new()
    var environment: WorldEnvironment = WorldEnvironment.new()
    environment.name = "WorldEnvironment"
    _clock.add_child(environment)
    for title: String in ["Sun", "Moon"]:
        var light: DirectionalLight3D = DirectionalLight3D.new()
        light.name = title
        _clock.add_child(light)
    root.add_child(_clock)
    _clock.set_time_of_day_hours(10)
    var city: Node3D = LIFE.Exterior.new()
    root.add_child(city)
    var exterior: Node3D = CastleResidence.exterior(city, 129)
    var home: Dictionary = CastleResidence.home(exterior, "king")
    _king = _resident(city, 11, "city_king", 810001, home)
    for index: int in range(6):
        _guards.append(_resident(city, 9, "city_knight", 810100 + index * 113,
            CastleResidence.home(exterior, "royal_guard" if index < 2 else "city_guard", index)))
    var parameters: Dictionary = exterior.get_meta("house_parameters").duplicate()
    parameters["interior_key"] = home.key
    var room: Node3D = CastleInteriorBuilder.build(parameters, Vector3(0, 1000, 0))
    root.add_child(room)
    var observation: HouseholdInteriorResidents = HouseholdInteriorResidents.new()
    room.add_child(observation)
    observation.initialize(room, home.key)
    assert(observation._residents.size() == 7)
    assert(await _wait(_king, "sit"), "King did not reach his throne")
    assert(_king.home_routine._activity.key == "royal_throne")
    assert(await _wait(_guards[0], "watch"), "Day guard did not reach a watch post")
    assert(await _wait(_guards[1], "sleep"), "Night guard did not reach his bunk")
    _clock.set_time_of_day_hours(23)
    assert(await _wait(_king, "sleep"), "King did not climb to his royal bed")
    assert(_king.home_routine._activity.key == "royal_bed")
    assert(_king.world_position.y > CastleResidence.FLOOR_HEIGHT)
    assert(await _wait(_guards[1], "watch"), "Night guard did not take over watch")
    for index: int in [0, 2, 3, 4, 5]:
        assert(await _wait(_guards[index], "sleep"), "Guard did not return to his own bed")
        assert(_guards[index].home_routine._activity.key == "guard_bed_%d" % index)
    var king_id: int = _king.get_instance_id()
    var stock: LootStorage = _king.get_inventory()
    observation.release_residents()
    room.free()
    assert(_king.get_parent() == city and _king.home_routine.is_inside())
    room = CastleInteriorBuilder.build(parameters, Vector3(0, 1000, 0))
    root.add_child(room)
    observation = HouseholdInteriorResidents.new()
    room.add_child(observation)
    observation.initialize(room, home.key)
    assert(_king.get_instance_id() == king_id and _king.get_inventory() == stock)
    assert(_king.home_routine.pose.activity == "sleep")
    assert(_king.home_routine._activity.key == "royal_bed")
    observation.release_residents()
    room.free()
    city.free()
    _clock.free()
    print("PASS castle life: original king and six guards, throne audiences, day/night watch, collision-backed stair travel, private beds and same-instance sleeping revisits")
    quit()

func _resident(city: Node3D, model: int, role: String, seed_value: int, home: Dictionary) -> Villager:
    var actor: Villager = LIFE.Resident.new()
    var route: Array[Vector2] = [Vector2(-9, -72), Vector2(9, -72), Vector2(9, -67), Vector2(-9, -67)]
    actor.configure_space(city, {"model":model, "role":role, "seed":seed_value, "route":route, "home":home})
    actor.get_social_record()["household"] = {"key":home.key, "inside":true, "room_position":Vector3.ZERO, "activity":""}
    city.add_child(actor)
    actor.set_affection(100)
    return actor

func _wait(actor: Villager, activity: String) -> bool:
    for frame: int in range(6000):
        await physics_frame
        if actor.home_routine.pose.activity == activity: return true
    print("STUCK ", actor.role, " wanted ", activity, " at ", actor.world_position, " current ", actor.home_routine._activity, " path ", actor.home_routine._path_index)
    return false

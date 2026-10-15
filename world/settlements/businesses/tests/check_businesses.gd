extends SceneTree
const GAME: PackedScene = preload("res://application/game/game.tscn")
class ImmediateScheduler extends GenerationScheduler:
    func checkpoint(_owner: Node = null) -> bool: return true
    func operation_checkpoint(_owner: Node = null) -> bool: return true

class FlatTerrain extends InfiniteTerrain:
    func _ready() -> void: pass
    func get_height_at(_point: Vector2) -> float: return 0.0
    func has_water_at(_point: Vector2) -> bool: return false

func _initialize() -> void: run.call_deferred()

func run() -> void:
    var scheduler: ImmediateScheduler = ImmediateScheduler.new()
    for kind: String in SettlementBusinesses.KINDS:
        for layout: int in [HouseRecipe.Layout.COTTAGE, HouseRecipe.Layout.JETTIED, HouseRecipe.Layout.L_SHAPED]:
            var recipe: HouseRecipe = HouseRecipe.new()
            recipe.seed_value = 302
            recipe.layout = layout
            recipe.width = 7
            recipe.depth = 9
            recipe.floors = 1 if layout == HouseRecipe.Layout.COTTAGE else 2
            var ordinary: Dictionary = recipe.resolve()
            recipe.business = kind
            var parameters: Dictionary = recipe.resolve()
            var comparison: Dictionary = parameters.duplicate()
            comparison.erase("business")
            assert(comparison == ordinary, "Commercial purpose cannot change seeded architecture or footprints")
            var exterior: Node3D = HouseGeometry.new().build(recipe)
            assert(exterior.get_meta("building_title") == SettlementBusinesses.title(kind))
            assert((exterior.get_node("Business Shopfront/Business Sign") as Label3D).text == SettlementBusinesses.title(kind))
            if layout == HouseRecipe.Layout.JETTIED:
                var scheduled: Node3D = await HouseGeometry.new().build_incremental(recipe, true, scheduler)
                assert(scheduled.get_meta("house_parameters") == exterior.get_meta("house_parameters"))
                assert(scheduled.get_node("Business Shopfront").get_meta("interior_features") == exterior.get_node("Business Shopfront").get_meta("interior_features"))
                assert(scheduled.get_node("Business Shopfront/Interior Geometry").mesh.get_faces() == exterior.get_node("Business Shopfront/Interior Geometry").mesh.get_faces())
                scheduled.free()
            parameters.modules = exterior.get_meta("house_modules")
            var room: Node3D = HouseInteriorBuilder.build(parameters)
            assert(room.name == SettlementBusinesses.title(kind))
            var features: Array = room.get_meta("interior_features")
            assert(features.any(func(item: Dictionary) -> bool: return item.name == "Shop Counter"))
            assert(features.any(func(item: Dictionary) -> bool: return item.name == "Bed Frame"))
            var navigation: HouseholdInteriorNavigation = HouseholdInteriorNavigation.new()
            navigation.build(room)
            var activities: Array[Dictionary] = HouseholdFurnitureActivities.create(room, navigation)
            assert(activities.any(func(item: Dictionary) -> bool: return item.kind == "work" and item.approach.y < 0.5), "Shopkeepers need an accessible ground-floor work station")
            assert(activities.any(func(item: Dictionary) -> bool: return item.kind == "sleep"), "Living quarters must remain reachable")
            var home: Dictionary = NpcHouseholdIdentity.from_exterior(exterior)
            assert(home.business == kind and home.occupation == SettlementBusinesses.occupation(kind))
            assert(NpcHouseholdSchedule.activity(10, 302, false, "", 0, true) == "work")
            assert(NpcHouseholdSchedule.activity(23, 302, false, "", 0, true) == "work")
            exterior.free()
            room.free()
    var terrain: FlatTerrain = FlatTerrain.new()
    var sampler: SettlementSampler = SettlementSampler.new(terrain)
    var town: Dictionary = sampler.make_town(Vector2(800, 800), 0.0, 300)
    assert(not town.is_empty())
    var commercial: int = 0
    for source: Dictionary in town.houses:
        if not source.recipe.business.is_empty(): commercial += 1
        if source.recipe.layout == HouseRecipe.Layout.WIZARD_TOWER: assert(source.recipe.business.is_empty())
    assert(commercial >= 2 and commercial < town.houses.size())
    var residents: Array[Dictionary] = []
    for index: int in range(6): residents.append({"role":"resident", "model":index % 3})
    NpcHouseholdIdentity.assign_town(residents, town)
    var owners: Dictionary = {}
    for resident: Dictionary in residents:
        if not String(resident.home.business).is_empty(): owners[resident.home.business] = true
    assert(owners.size() == commercial, "Every town business must have a resident merchant")
    var repeated: Dictionary = SettlementSampler.new(terrain).make_town(Vector2(800, 800), 0.0, 300)
    for index: int in range(town.houses.size()): assert(town.houses[index].recipe.resolve() == repeated.houses[index].recipe.resolve())
    var incremental: Dictionary = await SettlementSampler.new(terrain).make_town_incremental(Vector2(800, 800), 0.0, 300, false, scheduler)
    for index: int in range(town.houses.size()): assert(town.houses[index].recipe.resolve() == incremental.houses[index].recipe.resolve())
    scheduler.free()
    terrain.free()
    print("PASS commercial buildings: ten professions, signage, themed workspaces, reachable counters/beds, work schedules, stable recipes and deterministic town allocation")
    quit()

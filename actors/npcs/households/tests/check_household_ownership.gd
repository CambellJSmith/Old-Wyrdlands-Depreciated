extends SceneTree # Verify deterministic ordinary, tower and city household ownership.

const LIFE: GDScript = preload("res://actors/npcs/households/tests/check_household_life.gd") # Reuse the native actor fixture while keeping model art outside identity checks.

class City extends CitySpace: # Exercise production city construction with model-free actual NPC behavior.
    func _npc(model: int, role_value: String, seed_value: int, points: Array[Vector2], start: int) -> Villager: # Preserve the production population builder's exact actor contract.
        var actor: Villager = LIFE.Resident.new() # Keep real health, routines and body movement while isolating imported art.
        actor.name = "%s_%d" % [role_value, seed_value] # Retain exact original persistent city actor names.
        actor.set_meta("spawn_seed", seed_value) # Retain deterministic personal daily timing.
        actor.configure_space(self, {"model": model, "role": role_value, "seed": seed_value, "route": points, "start": start}) # Preserve actual city save and route identities.
        add_child(actor) # Admit the same production-typed resident used by household ownership.
        return actor

func _initialize() -> void: # Begin after production class registration.
    run.call_deferred() # Compose population identity fixtures after initialization.

func run() -> void: # Check actual generated household names and appropriate occupants.
    var town: Dictionary = {"seed": 700013, "position": Vector2.ZERO, "houses": []} # Supply a detached accepted-town identity fixture.
    for index: int in range(8): # Match the smallest accepted ordinary settlement household count.
        var recipe: HouseRecipe = HouseRecipe.new() # Retain real production room dimensions.
        recipe.layout = HouseRecipe.Layout.WIZARD_TOWER if index == 2 else HouseRecipe.Layout.COTTAGE # Reserve one exact magical household.
        recipe.seed_value = 50000 + index # Keep every actual house identity distinct.
        town.houses.append({"recipe": recipe, "position": Vector2(index * 12.0, 0.0), "height": 0.0, "yaw": 0.0}) # Retain accepted detached house placement facts.
    var points: Array[Vector2] = [Vector2.ZERO, Vector2(1.0, 0.0)] # Keep the original resident route facts independent from ownership.
    var residents: Array[Dictionary] = [] # Retain existing deterministic town population descriptors.
    for index: int in range(6): residents.append({"role": "resident", "model": index % 3, "seed": town.seed + index * 113, "route": points, "start": 0}) # Match the original six domestic resident identities.
    residents.append({"role": "knight_patrol", "model": 9, "seed": town.seed + 7919, "route": points, "start": 0}) # Preserve patrol guards without private house reassignment.
    residents.append(SettlementWizardPopulation.town_resident(points, int(town.seed))) # Preserve the existing town wizard identity.
    NpcHouseholdIdentity.assign_town(residents, town) # Add detached homes through production ownership composition.
    var homes: Dictionary = {} # Require distinct domestic beds and wizard ownership.
    for resident: Dictionary in residents: # Verify only appropriate local inhabitants receive houses.
        if String(resident.role) == "knight_patrol": assert(not resident.has("home")); continue # Keep guards on authored patrol duty.
        assert(resident.route == points and resident.home.key.begins_with("house:")) # Preserve authored routes and actual household identity format.
        assert(bool(resident.home.wizard) == (int(resident.model) == 7)) # Give the wizard the tower and ordinary residents domestic houses.
        assert(not homes.has(resident.home.key)) # Give accepted town residents separate own households.
        homes[resident.home.key] = true # Retain verified household ownership.
    var homestead: Dictionary = {"position": Vector2(100.0, 100.0), "height": 0.0, "yaw": 0.0, "recipe": town.houses[2].recipe} # Supply an isolated wizard tower's accepted definition.
    var isolated: Array[Dictionary] = [{"role": "homesteader", "model": 0, "seed": 50002, "route": points, "start": 0}] # Retain the isolated homesteader's deterministic seed.
    NpcHouseholdIdentity.assign_home(isolated, homestead) # Assign appropriate isolated tower ownership.
    assert(int(isolated[0].model) == 7 and bool(isolated[0].home.wizard)) # Make the isolated tower inhabited by an actual wizard.
    var city: City = City.new() # Exercise the complete production city builder.
    root.add_child(city) # Admit scheduled native city construction.
    await city.build({"seed": 700013, "position": Vector2.ZERO, "height": 0.0, "yaw": 0.0}) # Preserve existing generated plot and resident identities.
    var owners: int = 0 # Count residents associated with their generated houses.
    var shared: Dictionary = {} # Count stable shared domestic household ownership.
    for child: Node in city.get_children(): # Inspect the actual retained city population.
        if not child is Villager: continue # Keep architecture outside actor ownership checks.
        var actor: Villager = child as Villager # Resolve the actual production-typed inhabitant.
        if actor.role in ["city_peasant", "city_wizard"]: # Restrict home assignment to appropriate local residents.
            assert(actor.home_routine != null) # Give every domestic city resident a real home.
            assert(bool(actor.home_routine.home.wizard) == (actor.model_index == 7)) # Reserve the city tower for its appropriate wizard.
            shared[actor.home_routine.home.key] = int(shared.get(actor.home_routine.home.key, 0)) + 1 # Retain actual same-house ownership counts.
            owners += 1 # Count verified original city inhabitants.
        elif actor.role in ["city_king", "city_knight"]:
            assert(actor.home_routine != null)
            assert(actor.home_routine.home.key == CastleResidence.home(city.get_node("CityCastle"), "king").key)
        else: assert(actor.home_routine == null) # Shadow courtiers retain their existing route.
    assert(owners == city.resident_count + city.wizard_count and owners == 53) # Preserve all original resident identities while assigning homes.
    assert(city.house_count == 53 and shared.size() == 52) # Preserve occupied plots and the shared household while reserving one vacant player home.
    city.free() # Release production city geometry and actual typed actor fixtures.
    print("PASS town, isolated wizard and full 53-house city ownership: appropriate homes, unique town households, retained population and distinct shared bed preferences") # Report completed ownership checks.
    quit() # Finish the production identity fixture.

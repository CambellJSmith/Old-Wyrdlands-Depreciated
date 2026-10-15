extends RefCounted # Assign stable homes without changing existing resident identities or route randomness.
class_name NpcHouseholdIdentity # Share household ownership between wilderness, town and city populations.

static func house(recipe: HouseRecipe, point: Vector3, yaw: float, name_value: String, slot: int = 0) -> Dictionary: # Describe an exterior home in the actor's original coordinate space.
    var parameters: Dictionary = recipe.resolve() # Read actual seeded dimensions independently from room construction.
    var offset: Vector2 = SettlementSampler.rotate(Vector2(0.0, -float(parameters.depth) * 0.5 - 2.0), yaw) # Match the existing safe exterior doorway return.
    return {"key": "house:%d:%s" % [int(parameters.seed), name_value], "point": point, "outside": point + Vector3(offset.x, 0.04, offset.y), "yaw": yaw, "depth": float(parameters.depth), "wizard": int(parameters.layout) == HouseRecipe.Layout.WIZARD_TOWER, "slot": slot, "business":String(parameters.get("business", "")), "occupation":SettlementBusinesses.occupation(String(parameters.get("business", "")))} # Retain detached identity and entrance facts without keeping streamed nodes alive.

static func assign_town(residents: Array[Dictionary], town: Dictionary) -> Array[Dictionary]: # Give local residents real homes while reserving towers for the town wizard.
    var ordinary: Array[int] = [] # Retain ordinary house indexes for domestic ownership.
    var tower: int = -1 # Retain the wizard's validated tower plot.
    for index: int in range(town.houses.size()): # Inspect the existing generated household list.
        if int(town.houses[index].recipe.resolve().layout) == HouseRecipe.Layout.WIZARD_TOWER: tower = index # Reserve the magical plot for its appropriate inhabitant.
        elif not town.houses[index].recipe.business.is_empty(): ordinary.push_front(index)
        else: ordinary.append(index) # Keep ordinary residents out of the wizard's private bedroom.
    var count: int = 0 # Assign domestic residents deterministically in population order.
    for resident: Dictionary in residents: # Preserve resident seeds, inventory identities and authored routes.
        if String(resident.role) != "resident": continue # Leave patrol guards and other visitors on their existing routes.
        var index: int = tower if int(resident.model) == SettlementWizardPopulation.MODEL_INDEX else ordinary[count % ordinary.size()] if not ordinary.is_empty() else -1 # Match the wizard to its tower and ordinary residents to domestic houses.
        if index < 0: continue # Leave an inhabitant outdoors if no appropriate home exists.
        var source: Dictionary = town.houses[index] # Read the owner's actual house placement.
        var slot: int = 0 if int(resident.model) == SettlementWizardPopulation.MODEL_INDEX else count / maxi(1, ordinary.size()) # Keep shared household bed preferences stable.
        resident["home"] = house(source.recipe, Vector3(source.position.x, source.height, source.position.y), float(source.yaw), "House%02d" % index, slot) # Match SettlementStreamer's exact generated house name.
        if int(resident.model) != SettlementWizardPopulation.MODEL_INDEX: count += 1 # Keep wizard assignment separate from domestic order.
    return residents # Supply the existing population with detached household facts.

static func assign_home(residents: Array[Dictionary], source: Dictionary) -> Array[Dictionary]: # Associate the isolated homesteader with its generated building.
    var cell: Vector2i = Vector2i(floori(source.position.x / SettlementSampler.HOMESTEAD_CELL_SIZE), floori(source.position.y / SettlementSampler.HOMESTEAD_CELL_SIZE)) # Reconstruct the stable streamed homestead name.
    for resident: Dictionary in residents: # Keep the isolated household population bounded.
        resident["home"] = house(source.recipe, Vector3(source.position.x, source.height, source.position.y), float(source.yaw), "Homestead_%d_%d" % [cell.x, cell.y]) # Match the actual exterior household identity.
        if bool(resident.home.wizard): resident["model"] = SettlementWizardPopulation.MODEL_INDEX # Make isolated wizard towers inhabited by a wizard rather than a peasant.
    return residents # Preserve ordinary homesteaders while adding appropriate tower ownership.

static func from_exterior(exterior: Node3D, slot: int = 0) -> Dictionary: # Describe a generated city house in city-local coordinates.
    var parameters: Dictionary = exterior.get_meta("house_parameters") # Resolve actual dimensions retained by the exterior generator.
    var offset: Vector3 = exterior.basis * Vector3(0.0, 0.04, -float(parameters.depth) * 0.5 - 2.0) # Align the entrance with the house's local rotation.
    return {"key": "house:%d:%s" % [int(parameters.seed), String(exterior.name)], "point": exterior.position, "outside": exterior.position + offset, "yaw": exterior.rotation.y, "depth": float(parameters.depth), "wizard": int(parameters.layout) == HouseRecipe.Layout.WIZARD_TOWER, "slot": slot, "business":String(parameters.get("business", "")), "occupation":SettlementBusinesses.occupation(String(parameters.get("business", "")))} # Match the player's interior key without depending on city origin offsets.

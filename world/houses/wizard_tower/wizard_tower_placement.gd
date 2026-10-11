extends RefCounted # Share deterministic tower choices across settlement generation paths.
class_name WizardTowerPlacement # Keep building identity and placement policy separate from mesh generation.

static func is_wilderness_tower(seed_value: int) -> bool: # Select occasional isolated towers without consuming settlement random draws.
    return posmod(hash("wizard-tower:%d" % seed_value), 6) == 0 # Keep tower frequency stable for each generated homestead identity.

static func configure(recipe: HouseRecipe, preserve_footprint: bool = true) -> void: # Convert a validated plot into a tower without expanding its ground reservation.
    recipe.layout = HouseRecipe.Layout.WIZARD_TOWER # Select the explicit authored wizard building variant.
    recipe.wall_style = HouseRecipe.WallStyle.STONE # Give the tower its characteristic masonry shaft.
    recipe.roof_style = HouseRecipe.RoofStyle.SLATE # Keep a durable roof independently from surrounding house materials.
    recipe.floors = 3 # Use the existing supported floor count with the tower's taller storeys.
    recipe.include_chimney = false # Keep the pointed roof silhouette clear of ordinary house chimneys.
    recipe.include_porch = false # Keep the entrance within the validated tower footprint.
    if not preserve_footprint: # Give isolated towers a compact terrain-checked foundation.
        recipe.width = 5.5 # Define the detached tower's horizontal footprint before ground validation.
        recipe.depth = 5.5 # Keep the detached tower base square for a balanced spire.

static func add_to_town(houses: Array[Dictionary], seed_value: int) -> void: # Place one tower on an already validated town plot.
    if houses.is_empty(): return # Avoid creating a building in a rejected settlement plan.
    var index: int = posmod(hash("town-wizard-tower:%d" % seed_value), houses.size()) # Choose a stable existing plot without advancing the town RNG.
    var recipe: HouseRecipe = houses[index]["recipe"] as HouseRecipe # Reuse the plot's exact dimensions, facing, foundation and access path.
    configure(recipe) # Replace its silhouette while retaining a conservative validated ground reservation.

static func is_city_plot(point: Vector2) -> bool: # Reserve a consistent city block away from the keep and central square.
    return point == Vector2(60, 60) # Use an existing residential plot without changing street or population counts.

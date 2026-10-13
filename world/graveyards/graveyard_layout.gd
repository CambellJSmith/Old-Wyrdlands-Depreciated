extends RefCounted # Defines stable grave plots independently of terrain and scene ownership.
class_name GraveyardLayout # Shares cemetery dimensions with generation, scenery, and spawning.

const START_POSITION: Vector2 = Vector2.ZERO # Anchors the unique starting cemetery in the guaranteed dry province.
const START_SPAWN: Vector2 = Vector2(0.0, 2.4) # Places the player in the aisle facing the opened grave.
const CLEARING_RADIUS: float = 16.0 # Reserves enough space for graves, markers, and scattered earth.
const OPEN_BOUNDS: Rect2 = Rect2(Vector2(-0.9, -1.5), Vector2(1.8, 3.0)) # Defines the actual terrain opening independently of coarse terrain spacing.
const OPEN_DEPTH: float = 1.65 # Gives the empty grave a visibly excavated dirt floor.
const COLUMN_SPACING: float = 3.5 # Separates grave plots with traversable side aisles.
const ROW_SPACING: float = 5.0 # Separates rows with traversable front aisles.

static func starting_definition() -> Dictionary: # Recreates the unique starting POI without mutable global state.
    return {"position": START_POSITION, "yaw": 0.0, "seed": 4281680, "columns": 5, "rows": 3, "starting": true, "title": "Awakening Graveyard"} # Keeps the starting layout identical after unloading and saving.

static func plots(definition: Dictionary) -> Array[Dictionary]: # Builds human-sized grave rows from an immutable cemetery definition.
    var result: Array[Dictionary] = [] # Retains stable per-grave layout facts.
    var columns: int = definition["columns"] # Reads the generated cemetery width.
    var rows: int = definition["rows"] # Reads the generated cemetery depth.
    for row: int in range(rows): # Places each orderly grave row.
        for column: int in range(columns): # Places each grave within the current row.
            var offset: Vector2 = Vector2((column - (columns - 1) * 0.5) * COLUMN_SPACING, (row - (rows - 1) * 0.5) * ROW_SPACING) # Centres the complete layout around its POI.
            var opened: bool = bool(definition.get("starting", false)) and row == rows / 2 and column == columns / 2 # Reserves exactly the middle grave for the starting rupture.
            result.append({"offset": offset, "style": (row * columns + column + int(definition["seed"]) % 5) % 5, "open": opened}) # Distributes different headstone silhouettes deterministically.
    return result # Returns complete plot definitions for geometry and checks.

static func is_start_clearing(point: Vector2, padding: float = 0.0) -> bool: # Reserves the starting cemetery without generating any world content.
    return point.distance_squared_to(START_POSITION) < pow(CLEARING_RADIUS + padding, 2.0) # Uses the same reservation for paths, camps, vegetation, and scenery.

const WALL_HEIGHT: float = 1.45 # Gives cemetery boundaries a substantial low stone silhouette.
const WALL_THICKNESS: float = 0.50 # Keeps perimeter masonry solid while leaving room beside grave plots.
const WALL_GAP_WIDTH: float = 3.40 # Leaves generous entrances for players and ordinary NPC capsules.

static func wall_bounds(definition: Dictionary) -> Rect2: # Sizes perimeter walls around the complete grave layout and headstones.
    var half_width: float = float(int(definition["columns"]) - 1) * COLUMN_SPACING * 0.5 # Resolves the outer grave columns.
    var half_depth: float = float(int(definition["rows"]) - 1) * ROW_SPACING * 0.5 # Resolves the outer grave rows.
    return Rect2(Vector2(-half_width - 2.5, -half_depth - 3.25), Vector2(half_width * 2.0 + 5.0, half_depth * 2.0 + 5.75)) # Leaves walking space beyond dirt plots and their headstones.

static func wall_segments(definition: Dictionary) -> Array[Dictionary]: # Leaves two opposing full-width entrances in an otherwise enclosed perimeter.
    var bounds: Rect2 = wall_bounds(definition) # Resolves the cemetery's local perimeter.
    var half_gap: float = WALL_GAP_WIDTH * 0.5 # Resolves each entrance edge.
    return [
        {"start": bounds.position, "end": Vector2(-half_gap, bounds.position.y)},
        {"start": Vector2(half_gap, bounds.position.y), "end": Vector2(bounds.end.x, bounds.position.y)},
        {"start": Vector2(bounds.position.x, bounds.end.y), "end": Vector2(-half_gap, bounds.end.y)},
        {"start": Vector2(half_gap, bounds.end.y), "end": bounds.end},
        {"start": bounds.position, "end": Vector2(bounds.position.x, bounds.end.y)},
        {"start": Vector2(bounds.end.x, bounds.position.y), "end": bounds.end},
    ] # Keeps both entrance openings free of masonry and collision.

static func wall_entrances(definition: Dictionary) -> PackedVector2Array: # Exposes actual perimeter openings for movement checks and future NPC destinations.
    var bounds: Rect2 = wall_bounds(definition) # Resolves the authoritative cemetery perimeter.
    return PackedVector2Array([Vector2(0.0, bounds.position.y), Vector2(0.0, bounds.end.y)]) # Locates the opposing entrance centres in cemetery-local coordinates.

extends RefCounted # Defines stable grave plots independently of terrain and scene ownership.
class_name GraveyardLayout # Shares cemetery dimensions with generation, scenery, and spawning.

const START_POSITION: Vector2 = Vector2.ZERO # Anchors the unique starting cemetery in the guaranteed dry province.
const START_SPAWN: Vector2 = Vector2(0.0, 3.2) # Places the player in the aisle facing the opened grave.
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

extends RefCounted # Plan cave rewards without creating scene or physics resources.
class_name CaveLootPlanner # Keep seeded placement independent of loot storage and cave rendering.

const MINIMUM_CHESTS: int = 1 # Ensure ordinary generated caves contain an exploration reward.
const MAXIMUM_CHESTS: int = 4 # Bound scene, collision and inventory work per cave.
const ENTRANCE_CLEARANCE: float = 5.0 # Keep rewards outside both door arrival areas.
const CHEST_SEPARATION: float = 3.0 # Spread rewards across distinct parts of the cave.
const EDGE_OFFSET: float = 1.15 # Keep the chest beside the walking lane within its own floor cell.
const DIRECTIONS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT] # Match cardinal offsets to reproducible chest orientations.

static func plan(layout: DungeonLayout, seed_value: int, occupied: Dictionary) -> Array[Transform3D]: # Select bounded seeded placements from connected chamber cells.
    var result: Array[Transform3D] = [] # Return cave-local placements without scene ownership.
    var candidates: Array[Vector2i] = [] # Collect safe cells once instead of retrying arbitrary coordinates.
    for index: int in range(layout.get_floor_cell_count()): # Visit each unique connected floor cell once.
        var cell: Vector2i = layout.get_floor_cell_at(index) # Read the existing layout without copying its floor collection.
        if layout.is_flooded_cell(cell): continue # Keep ordinary searchable chests on dry shelves.
        if occupied.has(cell) or Vector2(cell - layout.door_a_cell).length() < ENTRANCE_CLEARANCE or Vector2(cell - layout.door_b_cell).length() < ENTRANCE_CLEARANCE: # Reserve NPC routes and arrival areas.
            continue # Skip unsafe rewards before allocating any scene resources.
        var exits: int = 0 # Count open sides to distinguish chambers from narrow passages.
        for direction: Vector2i in DIRECTIONS: # Inspect the bounded cardinal neighbourhood.
            if layout.is_walkable(cell + direction): # Detect an open side of this connected floor cell.
                exits += 1 # Retain local passage width information.
        if exits >= 3: # Require room for the chest and a clear route around it.
            candidates.append(cell) # Retain a safe candidate in stable layout order.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Isolate rewards from topology and NPC random streams.
    rng.seed = seed_value # Reconstruct the same placements on every visit.
    var desired: int = rng.randi_range(MINIMUM_CHESTS, MAXIMUM_CHESTS) # Vary the reward count per cave.
    var selected: Array[Vector2i] = [] # Track accepted cells for reward spacing.
    while not candidates.is_empty() and result.size() < desired: # Consume candidates without replacement under a bounded floor-count budget.
        var index: int = rng.randi_range(0, candidates.size() - 1) # Select one remaining candidate using the isolated seeded stream.
        var cell: Vector2i = candidates[index] # Retain its logical coordinate before removing it.
        candidates[index] = candidates.back() # Replace the selected entry with the final candidate without shifting the array.
        candidates.pop_back() # Consume the candidate so failed spacing cannot cause repeated attempts.
        var too_close: bool = false # Track overlap with previous accepted rewards.
        for previous: Vector2i in selected: # Examine only the bounded accepted chest set.
            if Vector2(cell - previous).length() < CHEST_SEPARATION: # Reject rewards clustered in the same chamber corner.
                too_close = true # Mark the candidate unsuitable for this cave.
                break # Stop after the first spacing conflict.
        if too_close: # Preserve reward separation before selecting orientation.
            continue # Try another remaining safe candidate.
        var side: Vector2i = DIRECTIONS[rng.randi_range(0, DIRECTIONS.size() - 1)] # Choose a seeded chamber-side placement.
        for direction: Vector2i in DIRECTIONS: # Prefer a wall for a natural backed-up reward placement.
            if not layout.is_walkable(cell + direction): # Detect the chamber's blocked boundary.
                side = direction # Place the chest beside this wall facing the open chamber.
                break # Use the first stable boundary rather than scanning unrelated cells.
        var point: Vector3 = DungeonGeometryBuilder.get_cell_center(layout, cell) # Resolve the safe logical floor cell into cave-local coordinates.
        point += Vector3(float(side.x), 0.0, float(side.y)) * EDGE_OFFSET # Keep the middle of the cell clear for walking and chasing.
        var yaw: float = atan2(float(side.x), float(side.y)) # Face the chest latch away from its backing side.
        result.append(Transform3D(Basis(Vector3.UP, yaw), point)) # Return a ready placement for the existing loot chest implementation.
        selected.append(cell) # Reserve spacing for subsequent rewards.
    return result # Return only valid bounded placements even for unusually small custom layouts.

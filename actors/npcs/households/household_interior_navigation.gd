extends RefCounted # Build one compact three-dimensional walking graph for the currently visited home.
class_name HouseholdInteriorNavigation # Keep household circulation separate from resident behavior and furniture poses.

const STEP: float = 0.4 # Bound graph density while fitting compact household passages.
const CLEARANCE: float = 0.29 # Reserve standing body clearance around furniture and walls.
var graph: AStar3D = AStar3D.new() # Own room-local wayfinding across floors and stairs.
var _cells: Dictionary[Vector3i, int] = {} # Retain ordinary floor-cell graph identities.
var _blocked: Dictionary[Vector3i, bool] = {} # Index physical obstructions once rather than scanning furniture per search.
var _plan: Dictionary # Retain exact room volumes and stair anchors.
var _next_id: int = 0 # Assign compact native graph point identities.

func build(room: Node3D) -> void: # Compose navigable floors and actual returning stair flights.
    _plan = room.get_meta("interior_plan") # Read the production interior's architectural volumes.
    var layout: int = int(_plan.parameters.get("layout", 0)) # Match projecting upper storeys.
    var floors: int = int(_plan.modules[0].floors) # Resolve the main staircase's storey count.
    var features: Array = room.get_meta("interior_features") # Read the existing physical furniture inventory.
    for feature: Dictionary in features: # Index only collision that intersects a standing resident.
        if bool(feature.solid): _block(feature.bounds, floors) # Retain walls and solid furniture while ignoring decorative details.
    var chest: Node3D = room.get_node_or_null("Household Chest") # Account for the separately composed interactive chest.
    if chest != null: _block(AABB(chest.position + Vector3(-0.61, 0.0, -0.38), Vector3(1.22, 0.73, 0.76)), floors) # Keep walking paths clear of the household container.
    for level: int in range(floors): # Build reachable ordinary floor surfaces.
        var rects: Array[Rect2] = [] # Retain room volumes available on this storey.
        var bounds: Rect2 # Retain the bounded storey's grid envelope.
        for module: Dictionary in _plan.modules: # Include actual main and annex rooms.
            if int(module.floors) <= level: continue # Ignore wings absent on this storey.
            var rect: Rect2 = HouseInteriorPlan.floor_rect(module, level, layout) # Read this exact room footprint.
            bounds = rect if rects.is_empty() else bounds.merge(rect) # Bound grid work to the occupied house.
            rects.append(rect) # Retain the union of connected room volumes.
        for x: int in range(ceili(bounds.position.x / STEP), floori(bounds.end.x / STEP) + 1): # Visit only the storey's bounded horizontal span.
            for z: int in range(ceili(bounds.position.y / STEP), floori(bounds.end.y / STEP) + 1): # Visit only the storey's bounded depth span.
                var cell: Vector3i = Vector3i(x, level, z) # Resolve this floor-cell identity.
                var point: Vector2 = Vector2(x, z) * STEP # Resolve its room-local horizontal position.
                if _blocked.has(cell) or not _contained(point, rects): continue # Require both physical clearance and real floor volume.
                if floors > 1 and (_plan.stairs as Rect2).grow(0.02).has_point(point): continue # Leave stair openings to the explicit flight graph.
                _cells[cell] = _add(Vector3(point.x, float(level) * float(_plan.height) + 0.08, point.y)) # Register a real floor-level waypoint.
    for cell: Vector3i in _cells: # Connect adjacent floor cells without cutting furniture corners.
        for offset: Vector3i in [Vector3i.RIGHT, Vector3i.BACK]: # Visit each undirected floor edge once.
            if _cells.has(cell + offset): graph.connect_points(_cells[cell], _cells[cell + offset]) # Preserve ordinary floor circulation.
    if floors > 1: _stairs(floors) # Connect every main floor through the production stair anchors.

func _block(bounds: AABB, floors: int) -> void: # Index an obstacle over only the standing floors it intersects.
    for level: int in range(floors): # Resolve the standing body's vertical occupancy on this storey.
        var y: float = float(level) * float(_plan.height) + 0.08 # Match physical floor height.
        if bounds.end.y <= y + 0.05 or bounds.position.y >= y + 1.65: continue # Ignore floors, distant ceilings and other storeys' furniture.
        for x: int in range(ceili((bounds.position.x - CLEARANCE) / STEP), floori((bounds.end.x + CLEARANCE) / STEP) + 1): # Index the obstacle's horizontal clearance envelope.
            for z: int in range(ceili((bounds.position.z - CLEARANCE) / STEP), floori((bounds.end.z + CLEARANCE) / STEP) + 1): _blocked[Vector3i(x, level, z)] = true # Reserve all touched standing-body grid cells.

func _contained(point: Vector2, rects: Array[Rect2]) -> bool: # Keep the full body inside the union of connected room footprints.
    for offset: Vector2 in [Vector2.ZERO, Vector2(CLEARANCE, 0.0), Vector2(-CLEARANCE, 0.0), Vector2(0.0, CLEARANCE), Vector2(0.0, -CLEARANCE)]: # Check the centre and standing body's cardinal extents.
        var inside: bool = false # Resolve this body sample against the room union.
        for rect: Rect2 in rects: # Permit capsule clearance across overlapping annex connections.
            if rect.has_point(point + offset): inside = true; break # Accept this sample in any connected room.
        if not inside: return false # Reject positions that protrude beyond real floors.
    return true # Admit body-clear room circulation.

func _add(point: Vector3) -> int: # Add a compact native graph waypoint.
    var id: int = _next_id # Retain its native graph identity.
    _next_id += 1 # Advance the bounded identity counter.
    graph.add_point(id, point) # Retain the actual room-local position.
    return id # Expose the graph identity to the current composition pass.

func _stairs(floors: int) -> void: # Build explicit routes up both real returning stair flights.
    var stairs: Rect2 = _plan.stairs # Read the actual shared stair footprint.
    var first_x: float = stairs.position.x + 0.45 # Match the production ascending flight centreline.
    var second_x: float = stairs.end.x - 0.45 # Match the production returning flight centreline.
    for level: int in range(floors - 1): # Connect each successive pair of storeys.
        var y: float = float(level) * float(_plan.height) + 0.08 # Resolve the lower physical floor.
        var middle: float = y + float(_plan.height) * 0.5 # Resolve the physical turning landing.
        var upper: float = y + float(_plan.height) # Resolve the upper physical floor.
        var rear: float = stairs.position.y + float(_plan.run) # Resolve the ends of the real ramp flights.
        var points: Array[Vector3] = [Vector3(_plan.corridor, y, stairs.position.y - 0.5), Vector3(first_x, y, stairs.position.y - 0.5), Vector3(first_x, y, stairs.position.y), Vector3(first_x, middle, rear), Vector3(first_x, middle, rear + 0.425), Vector3(second_x, middle, rear + 0.425), Vector3(second_x, middle, rear), Vector3(second_x, upper, stairs.position.y), Vector3(second_x, upper, stairs.position.y - 0.5), Vector3(_plan.corridor, upper, stairs.position.y - 0.5)] # Preserve the actual tested switchback circulation.
        var previous: int = _add(points[0]) # Start on the real lower front landing.
        _connect_floor(previous, level) # Join the stair entrance to body-clear ordinary floor circulation.
        for index: int in range(1, points.size()): # Trace each real landing or flight segment.
            var count: int = maxi(1, ceili(points[index - 1].distance_to(points[index]) / 0.3)) # Bound movement waypoint spacing along stair slopes.
            for part: int in range(1, count + 1): # Retain smooth connected ramp travel.
                var next: int = _add(points[index - 1].lerp(points[index], float(part) / float(count))) # Sample the exact tested stair centreline.
                graph.connect_points(previous, next) # Connect the next real stair waypoint.
                previous = next # Advance physical stair ownership.
        _connect_floor(previous, level + 1) # Join the upper landing to its ordinary floor circulation.

func _connect_floor(id: int, level: int) -> void: # Connect a stair landing only to nearby cells on the correct floor.
    var point: Vector3 = graph.get_point_position(id) # Resolve the actual landing anchor.
    for cell: Vector3i in _cells: # Inspect bounded ordinary floor cells.
        if cell.y == level and graph.get_point_position(_cells[cell]).distance_to(point) <= 0.65: graph.connect_points(id, _cells[cell]) # Keep landing links local and on the correct storey.

func nearest(point: Vector3, maximum: float = INF) -> Vector3: # Resolve a real body-clear walking point near furniture or a restored actor.
    var id: int = graph.get_closest_point(point) # Query the bounded native graph.
    if id < 0: return Vector3(INF, INF, INF) # Report an inaccessible malformed room explicitly.
    var actual: Vector3 = graph.get_point_position(id) # Resolve the selected real walking surface.
    return actual if actual.distance_to(point) <= maximum else Vector3(INF, INF, INF) # Reject furniture anchors that cannot reach actual circulation.

func path(start: Vector3, target: Vector3) -> PackedVector3Array: # Plan body-clear travel between two real interior locations.
    var first: int = graph.get_closest_point(start) # Resolve the nearest current walking surface.
    var last: int = graph.get_closest_point(target) # Resolve the nearest destination walking surface.
    return graph.get_point_path(first, last) if first >= 0 and last >= 0 else PackedVector3Array() # Return only a connected native route.

func path_avoiding(start: Vector3, target: Vector3, occupants: Array[Vector3]) -> PackedVector3Array:
    var disabled: Array[int] = []
    for point: Vector3 in occupants:
        var level: int = roundi((point.y - 0.08) / float(_plan.height))
        var centre: Vector3i = Vector3i(roundi(point.x / STEP), level, roundi(point.z / STEP))
        for x: int in range(-2, 3):
            for z: int in range(-2, 3):
                var cell: Vector3i = centre + Vector3i(x, 0, z)
                if not _cells.has(cell): continue
                var id: int = _cells[cell]
                var actual: Vector3 = graph.get_point_position(id)
                if actual.distance_to(start) < 0.35 or actual.distance_to(target) < 0.15 or actual.distance_to(point) > 0.7 or graph.is_point_disabled(id): continue
                graph.set_point_disabled(id, true)
                disabled.append(id)
    var result: PackedVector3Array = path(start, target)
    for id: int in disabled: graph.set_point_disabled(id, false)
    return result # Temporary local exclusions never change another resident's shared graph.

func floor_height(point: Vector2, y: float) -> float: # Support existing combat movement in the observed home's coordinate frame.
    var actual: Vector3 = nearest(Vector3(point.x, y, point.y)) # Resolve the nearest real standing surface.
    return actual.y - 0.08 if actual.is_finite() else y # Preserve safe physical height when no graph point is available.

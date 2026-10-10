extends RefCounted # Own only observed terrain and separately supplied destination knowledge.
class_name ExplorationRecord # Provide a scene-independent persistent exploration model.

const CELL_SIZE: float = 4.0 # Quantize the player's footprint without revealing a surrounding radius.
const TILE_CELLS: int = 32 # Group sparse visits into compact texture-sized regions.
var _tiles: Dictionary[Vector2i, Dictionary] = {} # Retain colour samples only for visited cells.
var _tile_revisions: Dictionary[Vector2i, int] = {} # Track changed tiles without comparing or copying their pixels during view navigation.
var _markers: Dictionary[String, Dictionary] = {} # Keep destination knowledge independent from terrain observations.
var _revision: int = 0 # Invalidate views only after recorded knowledge changes.

static func cell_at(point: Vector2) -> Vector2i: # Resolve stable cells including negative world coordinates.
    return Vector2i(floori(point.x / CELL_SIZE), floori(point.y / CELL_SIZE)) # Use floor rather than truncation across the origin.

static func tile_at(cell: Vector2i) -> Vector2i: # Resolve the containing texture tile without signed division ambiguity.
    return Vector2i(floori(float(cell.x) / TILE_CELLS), floori(float(cell.y) / TILE_CELLS)) # Preserve negative boundary ownership.

static func pixel_at(cell: Vector2i) -> int: # Encode a local tile pixel into a compact integer key.
    return posmod(cell.y, TILE_CELLS) * TILE_CELLS + posmod(cell.x, TILE_CELLS) # Keep the local index positive in every quadrant.

func has_visited(point: Vector2) -> bool: # Test observation independently from marker knowledge.
    var cell: Vector2i = cell_at(point) # Resolve only the requested footprint.
    return _tiles.get(tile_at(cell), {}).has(pixel_at(cell)) # Avoid allocating terrain outside existing observations.

func record_visit(point: Vector2, colour: Color) -> bool: # Store an observation supplied by the actual player's position.
    if not point.is_finite() or not is_finite(colour.r) or not is_finite(colour.g) or not is_finite(colour.b) or colour.a != 1.0: return false # Reject observations that cannot be stored as opaque valid terrain.
    var cell: Vector2i = cell_at(point) # Select the occupied cell alone.
    var tile: Vector2i = tile_at(cell) # Locate the sparse owning tile.
    var pixel: int = pixel_at(cell) # Locate the observed pixel within that tile.
    if not _tiles.has(tile): _tiles[tile] = {} # Allocate storage only on the first visit to a region.
    var encoded: int = int(colour.to_rgba32()) # Store primitive colour data compatible with existing save encoding.
    if _tiles[tile].get(pixel, -1) == encoded: return false # Skip unchanged repeat observations.
    _tiles[tile][pixel] = encoded # Update only the footprint actually occupied by the player.
    _revision += 1 # Notify revision-based views of this observation.
    _tile_revisions[tile] = _revision # Invalidate only the texture containing this changed observation.
    return true # Report a changed visible terrain sample.

func add_marker(id: String, title: String, point: Vector2, kind: String = "hint") -> bool: # Record a destination without querying or revealing its geography.
    if id.is_empty() or id.length() > 4096 or title.is_empty() or title.length() > 4096 or kind.length() > 4096 or not point.is_finite(): return false # Reject malformed knowledge before mutation.
    var marker: Dictionary = {"title": title, "position": Vector3(point.x, 0.0, point.y), "kind": kind} # Retain primitive marker facts with codec-compatible coordinates.
    if _markers.get(id, {}) == marker: return false # Avoid invalidating the map for duplicate hints.
    _markers[id] = marker # Replace an existing hint using its stable identity.
    _revision += 1 # Notify views without changing any terrain cells.
    return true # Report newly supplied destination knowledge.

func remove_marker(id: String) -> void: # Allow a quest or other source to retire its own destination.
    if _markers.erase(id): _revision += 1 # Invalidate only when a marker actually existed.

func get_revision() -> int: # Expose inexpensive change detection.
    return _revision # Retain mutation ownership inside the model.

func get_tile_revision(tile: Vector2i) -> int: # Allow render caches to reject unknown or unchanged tiles without allocations.
    return _tile_revisions.get(tile, -1) # Return the observation revision without exposing pixel storage.

func get_tile(tile: Vector2i) -> Dictionary: # Supply one read-only tile snapshot to the renderer.
    return _tiles.get(tile, {}).duplicate() # Prevent view code from changing recorded visits.

func get_markers() -> Dictionary: # Supply marker facts without exposing mutable storage.
    return _markers.duplicate(true) # Preserve destination ownership inside the model.

func snapshot() -> Dictionary: # Freeze primitive exploration data for a save worker.
    return {"tiles": _tiles.duplicate(true), "markers": _markers.duplicate(true)} # Keep observations and hints visibly separate in persistence.

func restore(data: Dictionary) -> void: # Restore verified knowledge without generating any terrain.
    _tile_revisions.clear() # Drop render revision identities from the preceding session.
    _tiles.clear() # Remove knowledge from the preceding session.
    _markers.clear() # Remove hints from the preceding session.
    if valid_snapshot(data): # Require semantic validation before accepting persisted knowledge.
        for tile: Vector2i in data.get("tiles", {}): # Restore exactly the observed sparse tiles.
            _tiles[tile] = {} # Allocate the validated observation region.
            for pixel: Variant in data.tiles[tile]: _tiles[tile][int(pixel)] = int(data.tiles[tile][pixel]) # Normalize JSON numeric keys without changing their observed positions.
        for id: String in data.get("markers", {}): _markers[id] = data.markers[id].duplicate(true) # Restore destinations independently from geography.
    _revision += 1 # Force views to discard their previous session cache.
    for tile: Vector2i in _tiles: _tile_revisions[tile] = _revision # Mark each restored observed tile as newly available.

static func valid_snapshot(data: Variant) -> bool: # Validate optional exploration state for backwards-compatible saves.
    if not data is Dictionary: return false # Reject incompatible exploration containers.
    if data.is_empty(): return true # Accept saves created before exploration existed.
    if not data.get("tiles") is Dictionary or not data.get("markers") is Dictionary: return false # Require both knowledge collections.
    if data.has("last_position") and (not data.last_position is Vector3 or not data.last_position.is_finite()): return false # Require finite persisted exterior arrow coordinates.
    if data.has("heading") and (not (data.heading is float or data.heading is int) or not is_finite(float(data.heading))): return false # Require a usable persisted exterior orientation.
    for tile: Variant in data.tiles: # Validate each sparse observation region.
        if not tile is Vector2i or not data.tiles[tile] is Dictionary: return false # Require codec-supported tile identities.
        for pixel: Variant in data.tiles[tile]: # Validate every recorded colour sample.
            var colour: Variant = data.tiles[tile][pixel] # Read a primitive pixel value.
            if not (pixel is int or pixel is float) or not is_finite(float(pixel)) or pixel != floorf(float(pixel)) or pixel < 0 or pixel >= TILE_CELLS * TILE_CELLS: return false # Reject out-of-tile observation indices.
            if not (colour is int or colour is float) or colour != floorf(float(colour)) or colour < 0 or colour > 4294967295: return false # Require a lossless packed colour value.
            if (int(colour) & 255) != 255: return false # Reject transparency that could disguise invalid observations.
    for id: Variant in data.markers: # Validate all supplied destination knowledge.
        var marker: Variant = data.markers[id] # Read the detached destination facts.
        if not id is String or id.is_empty() or not marker is Dictionary: return false # Require stable source identities.
        if not marker.get("title") is String or marker.title.is_empty() or not marker.get("kind") is String: return false # Require readable marker labels and types.
        if not marker.get("position") is Vector3 or not marker.position.is_finite(): return false # Reject unusable destination coordinates.
    return true # Accept only structurally sound knowledge.

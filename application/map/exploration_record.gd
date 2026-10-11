extends RefCounted # Own observed terrain, broad visibility samples, and separately supplied destination knowledge.
class_name ExplorationRecord # Provide a scene-independent persistent exploration model.

const CELL_SIZE: float = 4.0 # Quantize the player's exact travelled footprint for close map detail.
const TILE_CELLS: int = 32 # Group fine travelled samples into compact texture-sized regions.
const REVEAL_CELL_SIZE: float = 32.0 # Sample broad visible terrain sparsely enough to cover the full render footprint without excessive save growth.
const REVEAL_TILE_CELLS: int = 32 # Group broad visibility samples into kilometre-scale texture tiles.
var _tiles: Dictionary[Vector2i, Dictionary] = {} # Retain fine colour samples only for cells the player actually occupied.
var _tile_revisions: Dictionary[Vector2i, int] = {} # Track changed fine tiles without comparing or copying their pixels during view navigation.
var _revealed_tiles: Dictionary[Vector2i, Dictionary] = {} # Retain coarse terrain colours for geography that entered the visual streaming footprint.
var _revealed_tile_revisions: Dictionary[Vector2i, int] = {} # Track changed broad-visibility tiles independently from fine travelled detail.
var _revealed_chunks: Dictionary[Vector2i, bool] = {} # Remember fully sampled terrain chunks so revisiting an area requires no procedural resampling.
var _markers: Dictionary[String, Dictionary] = {} # Keep destination knowledge independent from terrain observations.
var _revision: int = 0 # Invalidate views only after recorded knowledge changes.

static func cell_at(point: Vector2) -> Vector2i: # Resolve stable fine cells including negative world coordinates.
    return Vector2i(floori(point.x / CELL_SIZE), floori(point.y / CELL_SIZE)) # Use floor rather than truncation across the origin.

static func tile_at(cell: Vector2i) -> Vector2i: # Resolve the containing fine texture tile without signed division ambiguity.
    return Vector2i(floori(float(cell.x) / TILE_CELLS), floori(float(cell.y) / TILE_CELLS)) # Preserve negative boundary ownership.

static func pixel_at(cell: Vector2i) -> int: # Encode a local fine-tile pixel into a compact integer key.
    return posmod(cell.y, TILE_CELLS) * TILE_CELLS + posmod(cell.x, TILE_CELLS) # Keep the local index positive in every quadrant.

static func reveal_cell_at(point: Vector2) -> Vector2i: # Resolve stable broad-visibility cells including negative world coordinates.
    return Vector2i(floori(point.x / REVEAL_CELL_SIZE), floori(point.y / REVEAL_CELL_SIZE)) # Quantize the visible landscape at the dedicated coarse sampling scale.

static func reveal_tile_at(cell: Vector2i) -> Vector2i: # Resolve the containing broad-visibility texture tile.
    return Vector2i(floori(float(cell.x) / REVEAL_TILE_CELLS), floori(float(cell.y) / REVEAL_TILE_CELLS)) # Preserve negative tile ownership for coarse samples.

static func reveal_pixel_at(cell: Vector2i) -> int: # Encode a local broad-visibility pixel into a compact integer key.
    return posmod(cell.y, REVEAL_TILE_CELLS) * REVEAL_TILE_CELLS + posmod(cell.x, REVEAL_TILE_CELLS) # Keep coarse pixel indices stable in every quadrant.

func has_visited(point: Vector2) -> bool: # Test exact travelled observation independently from marker and broad visibility knowledge.
    var cell: Vector2i = cell_at(point) # Resolve only the requested fine footprint.
    return _tiles.get(tile_at(cell), {}).has(pixel_at(cell)) # Avoid allocating terrain outside existing observations.

func has_revealed(point: Vector2) -> bool: # Test whether the broad visibility layer already contains this world position.
    var cell: Vector2i = reveal_cell_at(point) # Resolve the requested coarse visibility cell.
    return _revealed_tiles.get(reveal_tile_at(cell), {}).has(reveal_pixel_at(cell)) # Read sparse broad visibility without allocating storage.

func is_chunk_revealed(chunk: Vector2i) -> bool: # Report whether one complete terrain chunk has already been sampled for the broad map layer.
    return _revealed_chunks.has(chunk) # Keep chunk-completion ownership inside the exploration model.

func record_visit(point: Vector2, colour: Color) -> bool: # Store a fine observation supplied by the player's actual position.
    if not _valid_sample(point, colour): return false # Reject observations that cannot be stored as opaque valid terrain.
    var cell: Vector2i = cell_at(point) # Select the occupied fine cell alone.
    var tile: Vector2i = tile_at(cell) # Locate the sparse owning fine tile.
    var pixel: int = pixel_at(cell) # Locate the observed pixel within that tile.
    if not _tiles.has(tile): _tiles[tile] = {} # Allocate storage only on the first fine visit to a region.
    var encoded: int = int(colour.to_rgba32()) # Store primitive colour data compatible with existing save encoding.
    if _tiles[tile].get(pixel, -1) == encoded: return false # Skip unchanged repeat observations.
    _tiles[tile][pixel] = encoded # Update only the footprint actually occupied by the player.
    _revision += 1 # Notify revision-based views of this observation.
    _tile_revisions[tile] = _revision # Invalidate only the fine texture containing this changed observation.
    return true # Report a changed visible terrain sample.

func record_reveal(point: Vector2, colour: Color) -> bool: # Store one coarse terrain sample from the currently rendered world footprint.
    if not _valid_sample(point, colour): return false # Reject invalid broad samples before mutating persistent visibility.
    var cell: Vector2i = reveal_cell_at(point) # Resolve the coarse map cell represented by this terrain sample.
    var tile: Vector2i = reveal_tile_at(cell) # Locate its sparse broad-visibility tile.
    var pixel: int = reveal_pixel_at(cell) # Locate the sample inside the broad texture tile.
    if not _revealed_tiles.has(tile): _revealed_tiles[tile] = {} # Allocate broad visibility storage only when first observed.
    var encoded: int = int(colour.to_rgba32()) # Store the same lossless opaque colour representation used by fine observations.
    if _revealed_tiles[tile].get(pixel, -1) == encoded: return false # Avoid revision churn when a sample is already known unchanged.
    _revealed_tiles[tile][pixel] = encoded # Persist the newly visible terrain colour.
    _revision += 1 # Notify the map renderer that broad visibility changed.
    _revealed_tile_revisions[tile] = _revision # Invalidate only the affected coarse texture tile.
    return true # Report a changed broad visibility sample.

func mark_chunk_revealed(chunk: Vector2i) -> void: # Mark one terrain chunk complete after all of its broad visibility samples have been stored.
    _revealed_chunks[chunk] = true # Prevent future visits and save restores from re-querying deterministic terrain unnecessarily.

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

func get_tile_revision(tile: Vector2i) -> int: # Allow render caches to reject unknown or unchanged fine tiles without allocations.
    return _tile_revisions.get(tile, -1) # Return the fine observation revision without exposing pixel storage.

func get_tile(tile: Vector2i) -> Dictionary: # Supply one read-only fine tile snapshot to the renderer.
    return _tiles.get(tile, {}).duplicate() # Prevent view code from changing recorded visits.

func get_revealed_tile_revision(tile: Vector2i) -> int: # Allow render caches to reject unknown or unchanged broad visibility tiles.
    return _revealed_tile_revisions.get(tile, -1) # Return the broad observation revision without copying pixels.

func get_revealed_tile(tile: Vector2i) -> Dictionary: # Supply one read-only broad visibility tile snapshot to the renderer.
    return _revealed_tiles.get(tile, {}).duplicate() # Prevent view code from mutating persistent visibility.

func get_markers() -> Dictionary: # Supply marker facts without exposing mutable storage.
    return _markers.duplicate(true) # Preserve destination ownership inside the model.

func snapshot() -> Dictionary: # Freeze primitive exploration data for a save worker.
    return {"tiles": _tiles.duplicate(true), "revealed_tiles": _revealed_tiles.duplicate(true), "revealed_chunks": _revealed_chunks.duplicate(), "markers": _markers.duplicate(true)} # Keep travelled detail, broad visibility and hints visibly separate in persistence.

func restore(data: Dictionary) -> void: # Restore verified knowledge without generating any terrain.
    _tile_revisions.clear() # Drop fine render revision identities from the preceding session.
    _revealed_tile_revisions.clear() # Drop broad render revision identities from the preceding session.
    _tiles.clear() # Remove fine knowledge from the preceding session.
    _revealed_tiles.clear() # Remove broad visibility from the preceding session.
    _revealed_chunks.clear() # Remove chunk completion state from the preceding session.
    _markers.clear() # Remove hints from the preceding session.
    if valid_snapshot(data): # Require semantic validation before accepting persisted knowledge.
        for tile: Vector2i in data.get("tiles", {}): # Restore exactly the observed fine tiles.
            _tiles[tile] = {} # Allocate the validated fine observation region.
            for pixel: Variant in data.tiles[tile]: _tiles[tile][int(pixel)] = int(data.tiles[tile][pixel]) # Normalize JSON numeric keys without changing their observed positions.
        for tile: Vector2i in data.get("revealed_tiles", {}): # Restore broad visible terrain when present in newer saves.
            _revealed_tiles[tile] = {} # Allocate the validated broad observation region.
            for pixel: Variant in data.revealed_tiles[tile]: _revealed_tiles[tile][int(pixel)] = int(data.revealed_tiles[tile][pixel]) # Normalize saved coarse pixel keys.
        for chunk: Vector2i in data.get("revealed_chunks", {}): _revealed_chunks[chunk] = true # Restore only validated fully sampled render chunks.
        for id: String in data.get("markers", {}): _markers[id] = data.markers[id].duplicate(true) # Restore destinations independently from geography.
    _revision += 1 # Force views to discard their previous session cache.
    for tile: Vector2i in _tiles: _tile_revisions[tile] = _revision # Mark each restored fine tile as newly available.
    for tile: Vector2i in _revealed_tiles: _revealed_tile_revisions[tile] = _revision # Mark each restored broad tile as newly available.

static func valid_snapshot(data: Variant) -> bool: # Validate optional exploration state for backwards-compatible saves.
    if not data is Dictionary: return false # Reject incompatible exploration containers.
    if data.is_empty(): return true # Accept saves created before exploration existed.
    if not data.get("tiles") is Dictionary or not data.get("markers") is Dictionary: return false # Require the legacy fine observations and marker collections.
    if data.has("revealed_tiles") and not data.revealed_tiles is Dictionary: return false # Reject malformed broad visibility containers while accepting older saves without them.
    if data.has("revealed_chunks") and not data.revealed_chunks is Dictionary: return false # Require chunk completion state to remain a dictionary when present.
    if data.has("last_position") and (not data.last_position is Vector3 or not data.last_position.is_finite()): return false # Require finite persisted exterior arrow coordinates.
    if data.has("heading") and (not (data.heading is float or data.heading is int) or not is_finite(float(data.heading))): return false # Require a usable persisted exterior orientation.
    if not _valid_tiles(data.tiles, TILE_CELLS): return false # Validate every fine travelled sample.
    if data.has("revealed_tiles") and not _valid_tiles(data.revealed_tiles, REVEAL_TILE_CELLS): return false # Validate every coarse visible terrain sample.
    if data.has("revealed_chunks"): # Validate completion metadata independently from terrain colours.
        for chunk: Variant in data.revealed_chunks: # Inspect every fully sampled terrain coordinate.
            if not chunk is Vector2i or data.revealed_chunks[chunk] != true: return false # Accept only stable chunk coordinates explicitly marked complete.
    for id: Variant in data.markers: # Validate all supplied destination knowledge.
        var marker: Variant = data.markers[id] # Read the detached destination facts.
        if not id is String or id.is_empty() or not marker is Dictionary: return false # Require stable source identities.
        if not marker.get("title") is String or marker.title.is_empty() or not marker.get("kind") is String: return false # Require readable marker labels and types.
        if not marker.get("position") is Vector3 or not marker.position.is_finite(): return false # Reject unusable destination coordinates.
    return true # Accept only structurally sound knowledge.

static func _valid_sample(point: Vector2, colour: Color) -> bool: # Share finite opaque-colour validation across fine and broad observations.
    return point.is_finite() and is_finite(colour.r) and is_finite(colour.g) and is_finite(colour.b) and colour.a == 1.0 # Reject invalid coordinates, components and transparency.

static func _valid_tiles(tiles: Dictionary, cells_per_tile: int) -> bool: # Validate one sparse colour-tile collection without duplicating fine and broad rules.
    for tile: Variant in tiles: # Validate each sparse observation region.
        if not tile is Vector2i or not tiles[tile] is Dictionary: return false # Require codec-supported tile identities.
        for pixel: Variant in tiles[tile]: # Validate every recorded colour sample.
            var colour: Variant = tiles[tile][pixel] # Read a primitive packed colour value.
            if not (pixel is int or pixel is float) or not is_finite(float(pixel)) or pixel != floorf(float(pixel)) or pixel < 0 or pixel >= cells_per_tile * cells_per_tile: return false # Reject out-of-tile observation indices.
            if not (colour is int or colour is float) or colour != floorf(float(colour)) or colour < 0 or colour > 4294967295: return false # Require a lossless packed colour value.
            if (int(colour) & 255) != 255: return false # Reject transparency that could disguise invalid observations.
    return true # Accept structurally sound sparse colour tiles.

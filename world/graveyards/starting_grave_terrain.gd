extends RefCounted # Cuts the unique opened grave into the actual ground and collision buffers.
class_name StartingGraveTerrain # Keeps precise excavation independent of terrain grid resolution.

var _vertices: PackedVector3Array # Retains original grid vertices before appending clipped corners.
var _normals: PackedVector3Array # Preserves interpolated terrain lighting.
var _colours: PackedColorArray # Preserves interpolated terrain and dirt colours.
var _uvs: PackedVector2Array # Preserves world-space surface coordinates.
var _indices: PackedInt32Array = PackedInt32Array() # Retains only ground triangles outside the grave opening.
var _bounds: Rect2 # Holds the opening in the owning chunk's local coordinates.
var _height_sampler: TerrainHeightSampler # Supplies final biome-shaped terrain for exact rim heights.
var _origin: Vector2 # Converts chunk-local corners into stable absolute coordinates.

static func carve(arrays: Array, coordinate: Vector2i, height_sampler: TerrainHeightSampler) -> Array: # Removes the opening from both synchronous and worker-generated terrain.
    var origin: Vector2 = Vector2(coordinate) * TerrainConfiguration.CHUNK_SIZE # Resolves the current chunk's absolute origin.
    var area: Rect2 = Rect2(origin, Vector2.ONE * TerrainConfiguration.CHUNK_SIZE) # Resolves the current chunk footprint.
    if not area.intersects(GraveyardLayout.OPEN_BOUNDS): return arrays # Leaves every unrelated terrain chunk unchanged.
    var cutter: StartingGraveTerrain = StartingGraveTerrain.new() # Allocates private clipping buffers for this affected chunk.
    cutter._height_sampler = height_sampler # Reuses the worker-owned or synchronous authoritative terrain sampler.
    return cutter._carve(arrays, coordinate, origin) # Keeps workers free of shared mutable state and rendering resources.

func _carve(arrays: Array, coordinate: Vector2i, origin: Vector2) -> Array: # Clips only intersecting terrain triangles while preserving the original grid prefix.
    _origin = origin # Retains world-space texture conversion.
    _bounds = Rect2(GraveyardLayout.OPEN_BOUNDS.position - origin, GraveyardLayout.OPEN_BOUNDS.size) # Converts the opening into chunk-local geometry.
    _vertices = arrays[Mesh.ARRAY_VERTEX] # Preserves the original grid prefix used by water generation.
    _normals = arrays[Mesh.ARRAY_NORMAL] # Retains original terrain normals.
    _colours = arrays[Mesh.ARRAY_COLOR] # Retains original terrain surface colours.
    _uvs = arrays[Mesh.ARRAY_TEX_UV] # Retains original world-space texture coordinates.
    var source: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] # Reads the original clockwise terrain triangles.
    for offset: int in range(0, source.size(), 3): # Visits each source triangle once.
        var triangle: PackedInt32Array = PackedInt32Array([source[offset], source[offset + 1], source[offset + 2]]) # Retains the triangle's original indexed corners.
        var a: Vector3 = _vertices[triangle[0]] # Reads the first original corner.
        var b: Vector3 = _vertices[triangle[1]] # Reads the second original corner.
        var c: Vector3 = _vertices[triangle[2]] # Reads the third original corner.
        var triangle_bounds: Rect2 = Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).expand(Vector2(c.x, c.z)) # Bounds the triangle horizontally for cheap rejection.
        if not triangle_bounds.intersects(_bounds): # Identifies terrain that cannot cross the opening.
            _indices.append_array(triangle) # Preserves unrelated triangle indices exactly.
            continue # Avoids any clipping allocation for unrelated ground.
        var remaining: PackedInt32Array = triangle # Retains the portion potentially inside the opening.
        for plane: int in range(4): # Splits against each side of the rectangular excavation.
            var axis: int = 0 if plane < 2 else 2 # Selects the horizontal axis for this clipping plane.
            var minimum: bool = plane % 2 == 0 # Selects the near or far side of the opening.
            var boundary: float = (_bounds.position.x if minimum else _bounds.end.x) if axis == 0 else (_bounds.position.y if minimum else _bounds.end.y) # Resolves the current boundary.
            _append_polygon(_clip(remaining, axis, boundary, not minimum)) # Preserves the outside portion with its original clockwise winding.
            remaining = _clip(remaining, axis, boundary, minimum) # Carries the remaining inside portion to the next plane.
            if remaining.size() < 3: break # Stops once no triangle area remains inside the opening.
    if coordinate == Vector2i.ZERO: _add_pit() # Adds one dirt-lined pit without duplicating it in neighbouring chunks.
    arrays[Mesh.ARRAY_VERTEX] = _vertices # Publishes original and appended positions.
    arrays[Mesh.ARRAY_NORMAL] = _normals # Publishes aligned original and interpolated normals.
    arrays[Mesh.ARRAY_COLOR] = _colours # Publishes aligned terrain and excavation colours.
    arrays[Mesh.ARRAY_TEX_UV] = _uvs # Publishes aligned surface coordinates.
    arrays[Mesh.ARRAY_INDEX] = _indices # Publishes the precise open ground and solid pit.
    return arrays # Supplies identical final geometry to rendering and physics.

func _clip(polygon: PackedInt32Array, axis: int, boundary: float, greater: bool) -> PackedInt32Array: # Clips a convex polygon to one half-plane while interpolating all corner channels.
    var output: PackedInt32Array = PackedInt32Array() # Collects the retained indexed polygon.
    if polygon.is_empty(): return output # Handles fully rejected polygons without reading missing corners.
    var previous: int = polygon[polygon.size() - 1] # Starts clipping with the polygon's closing edge.
    var previous_inside: bool = _vertices[previous][axis] >= boundary if greater else _vertices[previous][axis] <= boundary # Classifies the preceding corner.
    for current: int in polygon: # Visits every edge of the current convex polygon.
        var current_inside: bool = _vertices[current][axis] >= boundary if greater else _vertices[current][axis] <= boundary # Classifies the current corner.
        if current_inside != previous_inside: # Detects an edge crossing the excavation boundary.
            var weight: float = (boundary - _vertices[previous][axis]) / (_vertices[current][axis] - _vertices[previous][axis]) # Resolves the exact boundary intersection.
            var index: int = _vertices.size() # Reserves the next appended corner index.
            _vertices.append(_vertices[previous].lerp(_vertices[current], weight)) # Keeps the corner on the original terrain triangle.
            _normals.append(_normals[previous].lerp(_normals[current], weight).normalized()) # Preserves terrain lighting across the cut.
            _colours.append(_colours[previous].lerp(_colours[current], weight)) # Preserves terrain surface appearance.
            _uvs.append(_uvs[previous].lerp(_uvs[current], weight)) # Preserves continuous world-space texture detail.
            output.append(index) # Adds the interpolated crossing corner.
        if current_inside: output.append(current) # Retains original corners in their existing winding order.
        previous = current # Advances to the next polygon edge.
        previous_inside = current_inside # Retains the preceding classification.
    return output # Returns the retained convex polygon.

func _append_polygon(polygon: PackedInt32Array) -> void: # Triangulates a retained convex fragment without changing winding.
    for index: int in range(1, polygon.size() - 1): # Fans the convex fragment around its first corner.
        var a: Vector3 = _vertices[polygon[0]] # Reads the fan anchor.
        var b: Vector3 = _vertices[polygon[index]] # Reads the fan edge start.
        var c: Vector3 = _vertices[polygon[index + 1]] # Reads the fan edge end.
        if (b - a).cross(c - a).length_squared() <= 0.00000001: continue # Drops boundary slivers and degenerate duplicates.
        _indices.append_array(PackedInt32Array([polygon[0], polygon[index], polygon[index + 1]])) # Preserves the terrain's clockwise front faces.

func _add_pit() -> void: # Closes the excavation with visible dirt walls and a solid empty floor.
    var top: float = _rim_height(Vector2.ZERO) # Reads final rendered elevation after biome shaping.
    var bottom: float = top - GraveyardLayout.OPEN_DEPTH # Resolves the excavated floor elevation.
    var a: Vector3 = Vector3(_bounds.position.x, _rim_height(_bounds.position + _origin), _bounds.position.y) # Resolves the northwest rim corner.
    var b: Vector3 = Vector3(_bounds.end.x, _rim_height(Vector2(_bounds.end.x, _bounds.position.y) + _origin), _bounds.position.y) # Resolves the northeast rim corner.
    var c: Vector3 = Vector3(_bounds.end.x, _rim_height(_bounds.end + _origin), _bounds.end.y) # Resolves the southeast rim corner.
    var d: Vector3 = Vector3(_bounds.position.x, _rim_height(Vector2(_bounds.position.x, _bounds.end.y) + _origin), _bounds.end.y) # Resolves the southwest rim corner.
    var floor_a: Vector3 = Vector3(a.x, bottom, a.z) # Resolves the northwest floor corner.
    var floor_b: Vector3 = Vector3(b.x, bottom, b.z) # Resolves the northeast floor corner.
    var floor_c: Vector3 = Vector3(c.x, bottom, c.z) # Resolves the southeast floor corner.
    var floor_d: Vector3 = Vector3(d.x, bottom, d.z) # Resolves the southwest floor corner.
    _quad(a, b, floor_b, floor_a, Vector3.BACK, Color(0.25, 0.15, 0.08, 1.0)) # Faces the northern dirt wall inward.
    _quad(b, c, floor_c, floor_b, Vector3.LEFT, Color(0.30, 0.19, 0.10, 1.0)) # Faces the eastern dirt wall inward.
    _quad(c, d, floor_d, floor_c, Vector3.FORWARD, Color(0.23, 0.14, 0.07, 1.0)) # Faces the southern dirt wall inward.
    _quad(d, a, floor_a, floor_d, Vector3.RIGHT, Color(0.28, 0.17, 0.09, 1.0)) # Faces the western dirt wall inward.
    _quad(floor_a, floor_b, floor_c, floor_d, Vector3.UP, Color(0.17, 0.10, 0.05, 1.0)) # Leaves an empty dirt floor below the opening.
    var step_height: float = bottom + 0.65 # Provides a collapsed-earth foothold within the player's ordinary jump reach.
    var step_back: float = _bounds.end.y - 0.70 # Keeps most of the empty grave floor unobstructed.
    var step_a: Vector3 = Vector3(a.x, step_height, step_back) # Resolves the northwest dirt-step corner.
    var step_b: Vector3 = Vector3(b.x, step_height, step_back) # Resolves the northeast dirt-step corner.
    var step_c: Vector3 = Vector3(c.x, step_height, c.z) # Resolves the southeast dirt-step corner.
    var step_d: Vector3 = Vector3(d.x, step_height, d.z) # Resolves the southwest dirt-step corner.
    _quad(step_a, step_b, step_c, step_d, Vector3.UP, Color(0.29, 0.18, 0.09, 1.0)) # Makes a solid earth ledge at the ruptured grave's foot.
    _quad(Vector3(a.x, bottom, step_back), Vector3(b.x, bottom, step_back), step_b, step_a, Vector3.FORWARD, Color(0.23, 0.14, 0.07, 1.0)) # Closes the ledge's inward-facing soil riser.

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, colour: Color) -> void: # Emits a solid excavation face into the terrain's ordinary collision buffers.
    var corners: PackedVector3Array = PackedVector3Array([a, b, c, a, c, d]) # Triangulates the rectangular pit face.
    if -(b - a).cross(c - a).dot(normal) < 0.0: corners = PackedVector3Array([a, c, b, a, d, c]) # Corrects front faces for inward pit walls or the upward floor.
    for corner: Vector3 in corners: # Appends each fully described excavation corner.
        _indices.append(_vertices.size()) # Appends the aligned new terrain index.
        _vertices.append(corner) # Stores the excavation position.
        _normals.append(normal) # Uses the actual wall or floor normal.
        _colours.append(colour) # Applies layered dirt appearance.
        _uvs.append(Vector2(corner.x + _origin.x, corner.z + _origin.y) * TerrainConfiguration.TERRAIN_UV_SCALE) # Preserves the terrain shader's absolute surface detail.

func _rim_height(point: Vector2) -> float: # Interpolates final ground triangles around the excavation rim.
    var spacing: float = TerrainConfiguration.CHUNK_SIZE / float(TerrainConfiguration.CHUNK_RESOLUTION - 1) # Matches actual terrain mesh spacing.
    var corner: Vector2 = (point / spacing).floor() * spacing # Resolves the owning terrain quad.
    var fraction: Vector2 = (point - corner) / spacing # Resolves position within the rendered quad.
    var a: float = _height_sampler.sample_height(corner.x, corner.y) # Reads the northwest final terrain corner.
    var b: float = _height_sampler.sample_height(corner.x + spacing, corner.y) # Reads the northeast final terrain corner.
    var c: float = _height_sampler.sample_height(corner.x, corner.y + spacing) # Reads the southwest final terrain corner.
    if fraction.x + fraction.y <= 1.0: return a + (b - a) * fraction.x + (c - a) * fraction.y # Matches the first terrain triangle.
    var d: float = _height_sampler.sample_height(corner.x + spacing, corner.y + spacing) # Reads the southeast final terrain corner.
    return d + (c - d) * (1.0 - fraction.x) + (b - d) * (1.0 - fraction.y) # Matches the second terrain triangle.

extends RefCounted # Cache one rounded stone silhouette for every summoned boulder.
class_name BoulderSpellGeometry # Keep shared appearance separate from mutable spell collision.

const RADIUS: float = 1.1 # Retain the boulder's horizontal footprint throughout vertical growth.
static var _mesh: ArrayMesh # Share immutable native rock geometry between active constructs.
static var _points: PackedVector3Array = PackedVector3Array() # Retain normalized convex vertices for exact scaled collision.

static func mesh() -> ArrayMesh: # Build a bounded irregular rounded rock only when first needed.
    if _mesh != null: return _mesh # Reuse the shared visual instead of remeshing during growth.
    var source: SphereMesh = SphereMesh.new() # Start with native closed rounded geometry and valid winding.
    source.radius = 1.0 # Normalize horizontal coordinates before applying the shared footprint.
    source.height = 2.0 # Normalize vertical coordinates before anchoring the rock's base.
    source.radial_segments = 12 # Retain a readable low-poly stone silhouette.
    source.rings = 6 # Bound vertex and convex collision work.
    var arrays: Array = source.surface_get_arrays(0) # Preserve native triangle indices and smooth normals.
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] # Mutate only normalized shared visual positions.
    var unique: Dictionary[Vector3, bool] = {} # Remove duplicated seam and pole vertices from the convex hull.
    for index: int in range(vertices.size()): # Add modest deterministic stone irregularity around each horizontal ring.
        var vertex: Vector3 = vertices[index] # Read the original rounded surface point.
        var relief: float = 0.92 + 0.06 * sin(vertex.x * 4.3 + vertex.z * 2.7) * cos(vertex.y * 3.1) # Keep relief bounded inside the shared horizontal footprint.
        vertex = Vector3(vertex.x * RADIUS * relief, (vertex.y + 1.0) * 0.5, vertex.z * RADIUS * relief) # Anchor the normalized rock between its bottom and upper surface.
        vertices[index] = vertex # Retain one constant width while height changes independently.
        unique[vertex] = true # Retain only distinct points for physical hull generation.
    arrays[Mesh.ARRAY_VERTEX] = vertices # Upload the base-anchored rounded appearance.
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] # Preserve the native outward normal directions.
    for index: int in range(normals.size()): normals[index] = Vector3(normals[index].x / RADIUS, normals[index].y * 2.0, normals[index].z / RADIUS).normalized() # Match the normalized rock's unequal horizontal and vertical scales.
    arrays[Mesh.ARRAY_NORMAL] = normals # Keep lighting coherent before runtime height scaling.
    _points = PackedVector3Array(unique.keys()) # Retain a bounded duplicate-free physical silhouette.
    _mesh = ArrayMesh.new() # Own one immutable native rendering resource.
    _mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays) # Preserve closed native surface winding.
    var material: StandardMaterial3D = StandardMaterial3D.new() # Share ordinary shaded stone without dynamic spell lighting.
    material.albedo_color = Color(0.32, 0.30, 0.27) # Give summoned stone a grounded weathered appearance.
    material.roughness = 0.95 # Keep the rock surface matte under the existing environment.
    _mesh.surface_set_material(0, material) # Bind stone shading once for all spell instances.
    return _mesh # Supply the shared native rock visual.

static func collision_points(height: float) -> PackedVector3Array: # Resolve an exact vertically scaled hull without changing width or rebuilding meshes.
    mesh() # Ensure normalized geometry exists before resolving physical vertices.
    var points: PackedVector3Array = _points.duplicate() # Give each shape detached scaled vertices.
    for index: int in range(points.size()): points[index].y *= height # Extend only the vertical coordinate above the fixed base.
    return points # Supply exact shape points for obstruction queries and accepted collision.

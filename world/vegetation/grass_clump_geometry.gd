extends RefCounted # Create shared low-cost grass meshes independently of terrain streaming.
class_name GrassClumpGeometry # Supply opaque blade clumps and the textured tuft alternative.

# Vertex channel layout shared by both styles and read by dense_ground_cover.gdshader:
#   VERTEX  shape in clump space; above the root, y is exactly UV.y * blade height.
#   UV      x across the blade (0..1), y root-to-tip (0..1). UV.y == 0 marks shared
#           base vertices, which never move with wind and only collapse with the tuft.
#   UV2     the tuft's root offset in clump space (shared by every vertex of a tuft).
#   NORMAL  horizontal facing direction (the shader bends it towards the sky).
#   COLOR   per-blade low-discrepancy values offset per world cell by the shader:
#           r LOD rank, g density threshold, b colour variation, a tip bleaching.
#
# Grass cost is dominated by vertex invocations, so blades are grouped into tufts
# that share a small cross-shaped base of four vertices. A straight blade then
# costs a single tip vertex; a curved blade adds two mid vertices. Hidden blades
# fold their upper vertices onto the tuft root, leaving zero-area triangles.

const GOLDEN_ANGLE: float = 2.39996323
const BASE_HALF_WIDTH: float = 0.035

# Builds one clump of `tuft_count` tufts spread over a disc of `radius` with a
# sunflower pattern, so neighbouring clumps merge into a continuous meadow. Each
# tuft fans `blades_per_tuft` blades outward; the tallest `curved_share` of them
# get a curved, tapered profile where a bend is visible.
static func blades(material: ShaderMaterial, tuft_count: int, blades_per_tuft: int = 6, radius: float = 1.3, width_scale: float = 1.0, curved_share: float = 0.25) -> ArrayMesh:
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var roots: PackedVector2Array = PackedVector2Array()
	var colours: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	var base_half_width: float = BASE_HALF_WIDTH * width_scale
	for tuft: int in range(tuft_count):
		var radial_fraction: float = sqrt((float(tuft) + 0.5) / float(tuft_count))
		var radial_angle: float = float(tuft) * GOLDEN_ANGLE + (_fraction(tuft, 7.31) - 0.5) * 0.5
		var root: Vector3 = Vector3(cos(radial_angle), 0.0, sin(radial_angle)) * radius * radial_fraction
		var root_2d: Vector2 = Vector2(root.x, root.z)
		var axis_angle: float = _fraction(tuft, 3.17) * PI
		var edges: Array[Vector3] = [Vector3(cos(axis_angle), 0.0, sin(axis_angle)), Vector3(-sin(axis_angle), 0.0, cos(axis_angle))]
		var base: int = vertices.size()
		var tuft_values: Color = _blade_values(tuft * blades_per_tuft)
		for edge: int in range(2): # Two crossed base edges keep some blades face-on from every direction.
			for side: float in [-1.0, 1.0]:
				vertices.append(root + edges[edge] * side * base_half_width)
				normals.append(edges[1 - edge])
				uvs.append(Vector2((side + 1.0) * 0.5, 0.0))
				roots.append(root_2d)
				colours.append(tuft_values)
		for blade: int in range(blades_per_tuft):
			var ordinal: int = tuft * blades_per_tuft + blade
			var values: Color = _blade_values(ordinal)
			var edge: int = blade % 2
			var right: Vector3 = edges[edge]
			var lean_angle: float = axis_angle + float(blade) * TAU / float(blades_per_tuft) + (_fraction(ordinal, 4.13) - 0.5) * 1.1
			var lean_direction: Vector3 = Vector3(cos(lean_angle), 0.0, sin(lean_angle))
			var forward: Vector3 = edges[1 - edge] * signf(lean_direction.dot(edges[1 - edge]) + 0.0001)
			# Mostly short turf with occasional taller stems for an uneven silhouette.
			var height_random: float = _fraction(ordinal, 1.91)
			var blade_height: float = lerpf(0.24, 0.6, height_random) + pow(_fraction(ordinal, 5.53), 6.0) * 0.28
			var lean: float = lerpf(0.2, 0.6, _fraction(ordinal, 4.41)) * blade_height
			var tip: Vector3 = root + Vector3.UP * blade_height + lean_direction * lean
			var first: int = base + edge * 2
			if height_random >= 1.0 - curved_share:
				var middle: int = vertices.size()
				var mid_centre: Vector3 = root + Vector3.UP * blade_height * 0.55 + lean_direction * lean * 0.3
				for side: float in [-1.0, 1.0]:
					vertices.append(mid_centre + right * side * base_half_width * 0.8)
					normals.append(forward)
					uvs.append(Vector2((side + 1.0) * 0.5, 0.55))
					roots.append(root_2d)
					colours.append(values)
				_append_tip(vertices, normals, uvs, roots, colours, tip, forward, root_2d, values)
				indices.append_array(PackedInt32Array([first, first + 1, middle, first + 1, middle + 1, middle, middle, middle + 1, middle + 2]))
			else:
				_append_tip(vertices, normals, uvs, roots, colours, tip, forward, root_2d, values)
				indices.append_array(PackedInt32Array([first, first + 1, vertices.size() - 1]))
	return _mesh(material, vertices, normals, uvs, roots, colours, indices)

static func tufts(material: ShaderMaterial, plane_count: int) -> ArrayMesh: # Build crossed textured clumps with tapered curved upper rows.
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var roots: PackedVector2Array = PackedVector2Array()
	var colours: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	for plane: int in range(plane_count): # Lower-detail cards are subsets of the detailed clump.
		var angle: float = float(plane) * PI / 3.0
		var right: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
		var forward: Vector3 = Vector3(-sin(angle), 0.0, cos(angle))
		var start: int = vertices.size()
		for row: int in range(3): # Root, middle and tip rows for curved wind animation.
			var fraction: float = float(row) * 0.5
			for side: float in [-1.0, 1.0]:
				vertices.append(right * side * 0.78 + Vector3.UP * fraction * 0.72 + forward * fraction * fraction * 0.12)
				normals.append(forward)
				uvs.append(Vector2((side + 1.0) * 0.5, fraction))
				roots.append(Vector2.ZERO) # Every card is rooted at the clump centre.
				colours.append(_blade_values(plane))
		indices.append_array(PackedInt32Array([start, start + 1, start + 2, start + 1, start + 3, start + 2, start + 2, start + 3, start + 4, start + 3, start + 5, start + 4]))
	return _mesh(material, vertices, normals, uvs, roots, colours, indices)

static func _append_tip(vertices: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, roots: PackedVector2Array, colours: PackedColorArray, tip: Vector3, forward: Vector3, root: Vector2, values: Color) -> void:
	vertices.append(tip)
	normals.append(forward)
	uvs.append(Vector2(0.5, 1.0))
	roots.append(root)
	colours.append(values)

static func _blade_values(blade: int) -> Color: # Stratified per-blade values; ranks are evenly spread so LOD fades evenly.
	return Color(fposmod(float(blade) * 0.61803399, 1.0), fposmod(float(blade) * 0.75487767 + 0.31, 1.0), _fraction(blade, 6.71), _fraction(blade, 8.29))

static func _fraction(blade: int, salt: float) -> float: # Deterministic per-blade value in [0, 1).
	return fposmod(sin(float(blade) * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

static func _mesh(material: ShaderMaterial, vertices: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, roots: PackedVector2Array, colours: PackedColorArray, indices: PackedInt32Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = roots
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh

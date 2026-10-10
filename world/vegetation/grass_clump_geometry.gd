extends RefCounted # Create shared low-cost grass meshes independently of terrain streaming.
class_name GrassClumpGeometry # Supply comparable opaque blades and textured tuft alternatives.

static func blades(material: ShaderMaterial, blade_count: int) -> ArrayMesh: # Build nested blade subsets so successive detail levels retain their shape.
    var vertices: PackedVector3Array = PackedVector3Array() # Build the shared indexed opaque blade clump.
    var normals: PackedVector3Array = PackedVector3Array() # Build the shared indexed opaque blade clump.
    var uvs: PackedVector2Array = PackedVector2Array() # Build the shared indexed opaque blade clump.
    var blade_roots: PackedVector2Array = PackedVector2Array() # Build the shared indexed opaque blade clump.
    var indices: PackedInt32Array = PackedInt32Array() # Build the shared indexed opaque blade clump.
    const GOLDEN_ANGLE: float = 2.39996323 # Build the shared indexed opaque blade clump.

    for ordinal: int in range(blade_count): # Build the shared indexed opaque blade clump.
        var blade: int = floori(float(ordinal)*12/blade_count) # Build the shared indexed opaque blade clump.
        var radial_fraction: float = sqrt((float(blade) + 0.5) / float(12)) # Build the shared indexed opaque blade clump.
        var radial_angle: float = float(blade) * GOLDEN_ANGLE # Build the shared indexed opaque blade clump.
        var base: Vector3 = Vector3(cos(radial_angle), 0.0, sin(radial_angle)) * 0.85 * radial_fraction # Build the shared indexed opaque blade clump.
        var facing_angle: float = radial_angle * 1.37 + sin(float(blade) * 5.17) * 0.72 # Build the shared indexed opaque blade clump.
        var right: Vector3 = Vector3(cos(facing_angle), 0.0, sin(facing_angle)) # Build the shared indexed opaque blade clump.
        var forward: Vector3 = Vector3(-sin(facing_angle), 0.0, cos(facing_angle)) # Build the shared indexed opaque blade clump.
        var blade_height: float = lerpf(0.35, 0.72, float((blade * 37) % 19) / 18.0) # Build the shared indexed opaque blade clump.
        var blade_width: float = lerpf(0.025, 0.055, float((blade * 23) % 17) / 16.0) # Build the shared indexed opaque blade clump.
        var lean: float = lerpf(0.06, 0.18, float((blade * 29) % 13) / 12.0) # Build the shared indexed opaque blade clump.
        var start: int = vertices.size() # Build the shared indexed opaque blade clump.
        vertices.append_array(PackedVector3Array([ # Build the shared indexed opaque blade clump.
            base - right * blade_width, # Build the shared indexed opaque blade clump.
            base + right * blade_width, # Build the shared indexed opaque blade clump.
            base + Vector3.UP * blade_height * 0.58 + forward * lean * 0.30 - right * blade_width * 0.58, # Build the shared indexed opaque blade clump.
            base + Vector3.UP * blade_height * 0.58 + forward * lean * 0.30 + right * blade_width * 0.58, # Build the shared indexed opaque blade clump.
            base + Vector3.UP * blade_height + forward * lean # Build the shared indexed opaque blade clump.
        ])) # Build the shared indexed opaque blade clump.
        for _unused: int in range(5): # Build the shared indexed opaque blade clump.
            normals.append(forward) # Build the shared indexed opaque blade clump.
            blade_roots.append(Vector2(base.x, base.z)) # Build the shared indexed opaque blade clump.
        uvs.append_array(PackedVector2Array([ # Build the shared indexed opaque blade clump.
            Vector2(0.0, 0.0), # Build the shared indexed opaque blade clump.
            Vector2(1.0, 0.0), # Build the shared indexed opaque blade clump.
            Vector2(0.18, 0.58), # Build the shared indexed opaque blade clump.
            Vector2(0.82, 0.58), # Build the shared indexed opaque blade clump.
            Vector2(0.5, 1.0) # Build the shared indexed opaque blade clump.
        ])) # Build the shared indexed opaque blade clump.
        indices.append_array(PackedInt32Array([ # Build the shared indexed opaque blade clump.
            start, # Build the shared indexed opaque blade clump.
            start + 1, # Build the shared indexed opaque blade clump.
            start + 2, # Build the shared indexed opaque blade clump.
            start + 1, # Build the shared indexed opaque blade clump.
            start + 3, # Build the shared indexed opaque blade clump.
            start + 2, # Build the shared indexed opaque blade clump.
            start + 2, # Build the shared indexed opaque blade clump.
            start + 3, # Build the shared indexed opaque blade clump.
            start + 4 # Build the shared indexed opaque blade clump.
        ])) # Build the shared indexed opaque blade clump.

    var arrays: Array = [] # Build the shared indexed opaque blade clump.
    arrays.resize(Mesh.ARRAY_MAX) # Build the shared indexed opaque blade clump.
    arrays[Mesh.ARRAY_VERTEX] = vertices # Build the shared indexed opaque blade clump.
    arrays[Mesh.ARRAY_NORMAL] = normals # Build the shared indexed opaque blade clump.
    arrays[Mesh.ARRAY_TEX_UV] = uvs # Build the shared indexed opaque blade clump.
    arrays[Mesh.ARRAY_TEX_UV2] = blade_roots # Build the shared indexed opaque blade clump.
    arrays[Mesh.ARRAY_INDEX] = indices # Build the shared indexed opaque blade clump.
    var mesh: ArrayMesh = ArrayMesh.new() # Build the shared indexed opaque blade clump.
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays) # Build the shared indexed opaque blade clump.
    mesh.surface_set_material(0, material) # Build the shared indexed opaque blade clump.
    return mesh # Build the shared indexed opaque blade clump.

static func tufts(material: ShaderMaterial, plane_count: int) -> ArrayMesh: # Build crossed textured clumps with tapered curved upper rows.
    var vertices: PackedVector3Array = PackedVector3Array() # Retain the small shared card mesh positions.
    var normals: PackedVector3Array = PackedVector3Array() # Supply stable two-sided lighting normals.
    var uvs: PackedVector2Array = PackedVector2Array() # Map the shared blade silhouette texture.
    var roots: PackedVector2Array = PackedVector2Array() # Keep all cards rooted at the same sampled terrain point.
    var indices: PackedInt32Array = PackedInt32Array() # Reuse shared row vertices across triangles.
    for plane: int in range(plane_count): # Build only this level's retained crossing planes.
        var angle: float = float(plane) * PI / 3.0 # Keep lower-detail cards as subsets of the detailed clump.
        var right: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) # Resolve the card's horizontal width direction.
        var forward: Vector3 = Vector3(-sin(angle), 0.0, cos(angle)) # Resolve the card's lighting and bend direction.
        var start: int = vertices.size() # Retain this plane's index offset.
        for row: int in range(3): # Add root, middle and tip rows for curved wind animation.
            var fraction: float = float(row) * 0.5 # Resolve the card's normalized blade height.
            for side: float in [-1.0, 1.0]: # Add the two edges of each row.
                vertices.append(right * side * 0.78 + Vector3.UP * fraction * 0.72 + forward * fraction * fraction * 0.12) # Build a compact bent plane around its fixed root.
                normals.append(forward) # Preserve consistent normals across detail levels.
                uvs.append(Vector2((side + 1.0) * 0.5, fraction)) # Match root-to-tip shader and atlas coordinates.
                roots.append(Vector2.ZERO) # Sample ground at the actual clump root.
        indices.append_array(PackedInt32Array([start, start + 1, start + 2, start + 1, start + 3, start + 2, start + 2, start + 3, start + 4, start + 3, start + 5, start + 4])) # Join the curved rows with shared triangle indices.
    var arrays: Array = [] # Prepare the native mesh surface channels.
    arrays.resize(Mesh.ARRAY_MAX) # Reserve the Godot surface layout.
    arrays[Mesh.ARRAY_VERTEX] = vertices # Supply shared card positions.
    arrays[Mesh.ARRAY_NORMAL] = normals # Supply two-sided lighting normals.
    arrays[Mesh.ARRAY_TEX_UV] = uvs # Supply the silhouette and wind coordinates.
    arrays[Mesh.ARRAY_TEX_UV2] = roots # Supply fixed root positions for terrain grounding.
    arrays[Mesh.ARRAY_INDEX] = indices # Supply the compact triangle topology.
    var mesh: ArrayMesh = ArrayMesh.new() # Allocate one reusable mesh for this detail level.
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays) # Upload the prepared shared buffers.
    mesh.surface_set_material(0, material) # Share the style's material across all tiles.
    return mesh # Return the reusable clump geometry.

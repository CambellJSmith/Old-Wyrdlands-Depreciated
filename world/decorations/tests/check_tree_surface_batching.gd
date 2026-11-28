extends SceneTree
class TwoSurfaceReference extends TreeGeometry:
    func build(variant: int, lod: int) -> ArrayMesh:
        variant = posmod(variant,VARIANT_COUNT)
        var species: int = species_of(variant)
        var form: int = variant%FORMS_PER_SPECIES
        var rng = RandomNumberGenerator.new()
        rng.seed = 31871+variant*9277
        var wood = SurfaceTool.new()
        wood.begin(Mesh.PRIMITIVE_TRIANGLES)
        var leaves = SurfaceTool.new()
        leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
        var segments: int = 6 if lod==0 else 5 if lod==1 else 4
        var bark: Color = Color("594334")
        var foliage: Color = Color("416643")
        match species:
            Species.BIRCH: bark = Color("b9b5a2"); foliage = Color("668048")
            Species.BEECH: bark = Color("797568"); foliage = Color("726849") if form==1 else Color("4f7046")
            Species.PINE: bark = Color("83513b"); foliage = Color("3e6150")
            Species.SPRUCE: bark = Color("564639"); foliage = Color("36564c")
            Species.WILLOW: bark = Color("686046"); foliage = Color("7a8957")
            Species.WIND_BENT: bark = Color("615043"); foliage = Color("536747")
            Species.SNAG: bark = Color("8c8473")
        foliage.a = 0.0
        if species in [Species.PINE,Species.SPRUCE]:
            _conifer(wood,leaves,rng,species,form,lod,segments,bark,foliage)
        elif species == Species.SNAG:
            _snag(wood,rng,form,lod,segments,bark)
        else:
            _broadleaf(wood,leaves,rng,species,form,lod,segments,bark,foliage)
        var mesh = ArrayMesh.new()
        mesh.resource_name = "%s_Form%d_LOD%d"%[NAMES[species],form,lod]
        wood.commit(mesh)
        mesh.surface_set_material(0,_wood)
        if species != Species.SNAG:
            leaves.commit(mesh)
            mesh.surface_set_material(1,_wood)
        return mesh


func _initialize(): run.call_deferred()
func run() -> void:
    var reference := TwoSurfaceReference.new()
    var builder := TreeGeometry.new()
    var original_surfaces: int = 0
    for lod: int in range(3):
        for variant: int in range(TreeGeometry.VARIANT_COUNT):
            var old := reference.build(variant, lod)
            var updated := builder.build(variant, lod)
            assert(updated.get_surface_count() == 1)
            var arrays: Array = old.surface_get_arrays(0)
            for surface: int in range(1, old.get_surface_count()):
                var extra := old.surface_get_arrays(surface)
                for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
                    var values = arrays[channel]
                    values.append_array(extra[channel])
                    arrays[channel] = values
            var actual: Array = updated.surface_get_arrays(0)
            var indices: PackedInt32Array = actual[Mesh.ARRAY_INDEX]
            for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
                var expanded = (actual[channel] as Variant).duplicate()
                expanded.resize(indices.size())
                for i: int in range(indices.size()): expanded[i] = actual[channel][indices[i]]
                assert(arrays[channel] == expanded, "Merged indexed surface differs from the two-surface reference")
            original_surfaces += old.get_surface_count()
    assert(original_surfaces == 90)
    print("PASS tree surfaces 90 -> 48 with exact legacy triangle order, positions, normals and colours across every variant and LOD")
    quit()

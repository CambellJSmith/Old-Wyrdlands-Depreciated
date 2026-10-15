extends SceneTree
# Run after changing TreeGeometry or the boulder geometry/material builders:
# godot --headless --path . --script world/decorations/authoring/bake_decoration_meshes.gd
func _initialize() -> void:
    var library := WorldDecorationMeshLibrary.new(false, false)
    var assets := DecorationMeshAssets.new()
    assets.tree_meshes = library._tree_meshes
    assets.boulder_meshes = library._boulder_meshes
    var error: Error = ResourceSaver.save(assets, WorldDecorationMeshLibrary.ASSET_PATH, ResourceSaver.FLAG_COMPRESS)
    if error != OK:
        push_error("Could not bake decoration meshes: %s" % error_string(error))
        quit(1)
        return
    print("Baked ", assets.tree_meshes.size(), " tree meshes and ", assets.boulder_meshes.size(), " boulder meshes")
    quit()

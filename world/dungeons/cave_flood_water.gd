extends RefCounted
class_name CaveFloodWater
const WATER_SHADER: Shader = preload("res://world/dungeons/cave_water.gdshader")

static func sample(layout: DungeonLayout, field: DungeonHeightField, point: Vector2) -> Dictionary:
    var grid := point / DungeonGeometryBuilder.CELL_SIZE + Vector2(layout.width, layout.height) * 0.5
    var cell := Vector2i(grid.floor())
    if not layout.is_walkable(cell): return {"present": false, "surface_height": 0.0}
    var floor_height := floor_triangle(field, cell, grid - Vector2(cell))
    for pool: Dictionary in layout.pools:
        if Vector2(grid - Vector2(pool.cell) - Vector2.ONE * 0.5).length() > float(pool.radius) + 1.0: continue
        if floor_height < float(pool.level):
            return {"present": true, "surface_height": float(pool.level)}
    return {"present": false, "surface_height": 0.0}

static func floor_triangle(field: DungeonHeightField, cell: Vector2i, fraction: Vector2) -> float:
    var a := field.get_floor_height(cell.x, cell.y)
    var b := field.get_floor_height(cell.x, cell.y + 1)
    var c := field.get_floor_height(cell.x + 1, cell.y + 1)
    var d := field.get_floor_height(cell.x + 1, cell.y)
    if fraction.y >= fraction.x: return a + fraction.y * (b - a) + fraction.x * (c - b)
    return a + fraction.x * (d - a) + fraction.y * (c - d)

static func build(layout: DungeonLayout, field: DungeonHeightField) -> ArrayMesh:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var builder := DungeonHeightFieldMeshBuilder.new()
    var count := 0
    for index: int in range(layout.get_floor_cell_count()):
        var cell := layout.get_floor_cell_at(index)
        var a := builder._get_floor_vertex(layout, field, cell.x, cell.y)
        var b := builder._get_floor_vertex(layout, field, cell.x, cell.y + 1)
        var c := builder._get_floor_vertex(layout, field, cell.x + 1, cell.y + 1)
        var d := builder._get_floor_vertex(layout, field, cell.x + 1, cell.y)
        for pool: Dictionary in layout.pools:
            if Vector2(cell - pool.cell).length() > float(pool.radius) + 1.5: continue
            count += _clip_triangle(tool, [a, b, c], float(pool.level))
            count += _clip_triangle(tool, [a, c, d], float(pool.level))
    if count == 0: return ArrayMesh.new()
    tool.generate_normals()
    var mesh := tool.commit()
    var material := ShaderMaterial.new()
    material.shader = WATER_SHADER
    mesh.surface_set_material(0, material)
    return mesh

static func _clip_triangle(tool: SurfaceTool, triangle: Array[Vector3], level: float) -> int:
    var polygon: Array[Vector3] = []
    var previous: Vector3 = triangle.back()
    for current: Vector3 in triangle:
        if (current.y < level) != (previous.y < level):
            polygon.append(previous.lerp(current, (level - previous.y) / (current.y - previous.y)))
        if current.y < level: polygon.append(current)
        previous = current
    for i: int in range(1, polygon.size() - 1):
        for point: Vector3 in [polygon[0], polygon[i], polygon[i + 1]]:
            tool.add_vertex(Vector3(point.x, level, point.z))
    return maxi(0, polygon.size() - 2)

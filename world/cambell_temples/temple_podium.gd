extends StaticBody3D
class_name TemplePodium

var temple_id: String

func _init() -> void:
    name = "Temple Podium"
    _cylinder(1.2, 0.25, 0.125, Color(0.27, 0.28, 0.29))
    _cylinder(0.65, 0.95, 0.725, Color(0.43, 0.44, 0.45))
    _cylinder(1.0, 0.25, 1.325, Color(0.48, 0.31, 0.15))
    var crystal: MeshInstance3D = MeshInstance3D.new()
    var orb: SphereMesh = SphereMesh.new()
    orb.radius = 0.24
    orb.height = 0.48
    crystal.mesh = orb
    crystal.position.y = 1.62
    var material: StandardMaterial3D = StandardMaterial3D.new()
    material.albedo_color = Color(0.03, 0.35, 1.0)
    material.emission_enabled = true
    material.emission = Color(0.03, 0.35, 1.0)
    material.emission_energy_multiplier = 2.0
    crystal.material_override = material
    add_child(crystal)
    var collision: CollisionShape3D = CollisionShape3D.new()
    var shape: CylinderShape3D = CylinderShape3D.new()
    shape.radius = 1.0
    shape.height = 1.45
    collision.shape = shape
    collision.position.y = 0.725
    add_child(collision)

func _cylinder(radius: float, height: float, centre: float, colour: Color) -> void:
    var visual: MeshInstance3D = MeshInstance3D.new()
    var mesh: CylinderMesh = CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 12
    visual.mesh = mesh
    visual.position.y = centre
    var material: StandardMaterial3D = StandardMaterial3D.new()
    material.albedo_color = colour
    material.roughness = 0.85
    visual.material_override = material
    add_child(visual)

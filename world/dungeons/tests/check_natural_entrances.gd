extends SceneTree
const GAME = preload("res://application/game/game.tscn")
func _initialize(): run.call_deferred()
func run() -> void:
    for endpoint: int in [DungeonPairDefinition.Endpoint.A, DungeonPairDefinition.Endpoint.B]:
        for yaw: float in [0.0, 0.7, 2.4, 4.8]:
            var door := NaturalExteriorDungeonDoor.new()
            root.add_child(door)
            door.configure(731, endpoint, true, yaw, "Original Identity")
            door.global_position = Vector3(10, 4, 20)
            assert(door.get_pair_id() == 731 and door.get_endpoint() == endpoint and door.is_exterior())
            assert(door.has_node("NaturalRockMouth") and door.has_node("PortalSurface"))
            assert(not door.has_node("LeftJamb") and not door.has_node("Lintel"))
            assert(door.get_node("DoorLabel").visibility_range_end == 5.0)
            var mesh := door.get_node("NaturalRockMouth").mesh as ArrayMesh
            assert(mesh.get_surface_count() == 1)
            var clone := NaturalExteriorDungeonDoor.new()
            root.add_child(clone)
            clone.configure(731, endpoint, true, yaw, "Original Identity")
            assert(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == clone.get_node("NaturalRockMouth").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
            clone.free()
            await physics_frame
            await physics_frame
            var from := door.to_global(Vector3(0, 1.5, -3))
            var to := door.to_global(Vector3(0, 1.5, 1))
            var query := PhysicsRayQueryParameters3D.create(from, to, DungeonDoor.INTERACTION_COLLISION_LAYER)
            query.collide_with_areas = true
            query.collide_with_bodies = false
            var hit := root.get_world_3d().direct_space_state.intersect_ray(query)
            assert(not hit.is_empty() and hit.collider == door)
            var solid := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
            assert(not solid.is_empty() and from.distance_to(hit.position) < from.distance_to(solid.position))
            var capsule := CapsuleShape3D.new()
            capsule.radius = 0.3
            capsule.height = 1.8
            var clearance := PhysicsShapeQueryParameters3D.new()
            clearance.shape = capsule
            clearance.transform = Transform3D(Basis.IDENTITY, door.to_global(Vector3(0, 1.0, -1.85)))
            clearance.collision_mask = 1
            assert(root.get_world_3d().direct_space_state.intersect_shape(clearance).is_empty())
            assert(door.get_forward_direction().dot(door.global_transform.basis * Vector3.FORWARD) > 0.999)
            door.free()
    var first := NaturalExteriorDungeonDoor.new()
    var second := NaturalExteriorDungeonDoor.new()
    first.configure(731, DungeonPairDefinition.Endpoint.A, true, 0, "A")
    second.configure(732, DungeonPairDefinition.Endpoint.A, true, 0, "A")
    assert(first._mouth != second._mouth)
    first.free()
    second.free()
    print("PASS natural cave mouths: seeded irregular geometry, no masonry, close-range hint, exact A/B metadata, rotated interaction, solid backstop and clear return landing")
    quit()

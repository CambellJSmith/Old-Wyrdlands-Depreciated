extends SceneTree
class Walker extends CharacterBody3D:
    var direction := Vector3.ZERO
    func _physics_process(_delta: float) -> void:
        velocity = direction * 6.0 + Vector3.DOWN * 3.0
        move_and_slide()
func _initialize() -> void: run.call_deferred()
func ticks(count: int) -> void:
    for i: int in range(count): await physics_frame
func run() -> void:
    var floor_body := StaticBody3D.new()
    var floor_shape := BoxShape3D.new()
    floor_shape.size = Vector3(200, 1, 200)
    var floor_collider := CollisionShape3D.new()
    floor_collider.shape = floor_shape
    floor_collider.position.y = -0.5
    floor_body.add_child(floor_collider)
    root.add_child(floor_body)
    var walker := Walker.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.4
    capsule.height = 1.8
    var collider := CollisionShape3D.new()
    collider.name = "CollisionShape3D"
    collider.shape = capsule
    collider.position.y = 0.9
    walker.add_child(collider)
    root.add_child(walker)
    var library := WorldDecorationMeshLibrary.new()
    for variant: int in range(3):
        var basis := Basis(Vector3.UP, 0.73).rotated(Vector3.RIGHT, 0.16).rotated(Vector3.FORWARD, -0.12).scaled(Vector3(2.85, 2.05, 0.9))
        var placement := WorldDecorationPlacement.new(WorldDecorationPlacement.Kind.BOULDER, variant, Transform3D(basis, Vector3(0, 0.9, 0)))
        var rock := WorldDecorationChunk.new()
        root.add_child(rock)
        rock.set_collision_player(walker)
        rock.configure([placement], library, 0)
        walker.position = Vector3(0, 0.01, 8)
        rock.set_collision_active(true)
        assert(rock._collision_shape_owners.size() == 1)
        var owner: int = rock._collision_shape_owners[0]
        var shape := rock.shape_owner_get_shape(owner, 0) as ConvexPolygonShape3D
        assert(shape != null, "Boulders must be solid convex hulls")
        assert(rock.shape_owner_get_transform(owner).basis == Basis.IDENTITY, "Physics must not inherit nonuniform sphere scaling")
        var reference: PackedVector3Array = library.get_boulder_mesh(variant, 0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        assert(shape.points.size() == reference.size())
        for i: int in range(reference.size()): assert(shape.points[i] == basis * reference[i])
        # Walk into the rock, then move sideways and past it with real physics.
        walker.direction = Vector3.FORWARD
        await ticks(90)
        walker.direction = Vector3.RIGHT
        await ticks(90)
        assert(walker.position.x > 5.0, "Walking beside the boulder became trapped")
        walker.direction = Vector3.FORWARD
        await ticks(90)
        assert(walker.position.z < -3.0 and walker.position.y > -0.1, "Could not walk away from the boulder")
        walker.direction = Vector3.ZERO
        # Simulate loading/activation around a saved player position inside a rock.
        rock.set_collision_active(false)
        walker.position = Vector3.ZERO
        rock.set_collision_active(true)
        assert(rock._collision_shape_owners.is_empty() and rock._deferred_boulders.size() == 1, "Loading enclosed the player in a collider")
        walker.direction = Vector3.RIGHT
        await ticks(90)
        assert(walker.position.x > 5.0, "Player could not leave a newly loaded overlapping boulder")
        assert(rock._collision_shape_owners.size() == 1 and rock._deferred_boulders.is_empty(), "Cleared boulder never became solid")
        rock.set_collision_active(false)
        walker.direction = Vector3.ZERO
        walker.position = Vector3.ZERO
        rock.set_collision_active(true)
        rock.refresh_path_candidate(0, Rect2(-10, -10, 20, 20), func(_point: Vector2): return 1.0)
        rock.commit_path_visibility()
        await ticks(5)
        assert(rock._deferred_boulders.is_empty() and rock._collision_shape_owners.is_empty(), "A hidden boulder gained collision later")
        rock.queue_free()
        await process_frame
    walker.queue_free()
    floor_body.queue_free()
    await process_frame
    print("PASS all boulder variants, transformed convex geometry, walking/sliding escape, load-overlap deferral and hidden-rock cleanup")
    quit()

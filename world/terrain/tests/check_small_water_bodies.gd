extends SceneTree

func _initialize() -> void: run.call_deferred()

func worker_plan(cells: Array[Vector2i]) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for cell in cells: result.append(WaterBodyPlan.small_body_for_cell(cell))
    return result

func run() -> void:
    var counts := {"pond":0,"lake":0}
    var cells: Array[Vector2i] = []
    var bodies: Array[Dictionary] = []
    var fixtures: Dictionary = {}
    for z in range(-8,9):
        for x in range(-8,9):
            var cell := Vector2i(x,z)
            var body := WaterBodyPlan.small_body_for_cell(cell)
            if body.is_empty(): continue
            counts[body.water_type] += 1
            cells.append(cell)
            bodies.append(body)
            if not fixtures.has(body.water_type): fixtures[body.water_type] = body
            assert(body.centre.length() > WaterBodyPlan.SPAWN_DRY_RADIUS)
            var origin := Vector2(cell)*WaterBodyPlan.SMALL_BODY_CELL_SIZE
            for t: int in range(0,1025,64):
                for point: Vector2 in [origin+Vector2(0,t),origin+Vector2(1024,t),origin+Vector2(t,0),origin+Vector2(t,1024)]:
                    assert(WaterBodyPlan._small_boundary(point,body) < -WaterBodyPlan.SHORE_WIDTH,"Small basin crossed its ownership boundary")
    assert(counts.pond >= 20 and counts.lake >= 5,"New ponds/lakes are too sparse in the sampled world")
    WaterBodyPlan._small_mutex.lock()
    WaterBodyPlan._small_bodies.clear()
    WaterBodyPlan._small_mutex.unlock()
    var worker_bodies: Array[Dictionary] = []
    var task := WorkerThreadPool.add_task(func(): worker_bodies.assign(worker_plan(cells)))
    WorkerThreadPool.wait_for_task_completion(task)
    assert(worker_bodies == bodies,"Worker regenerated different basins after cache eviction")
    var sampler := SeamlessTerrainHeightSampler.new()
    var planner := WaterBodyPlan.new()
    var query := WaterQueryService.new(sampler)
    for body in bodies:
        assert(query.sample(body.centre).present,"A planned pond was too small to contain actual water")
    var water_builder := SeamlessTerrainWaterMeshBuilder.new(sampler,SeamlessTerrainWaterLevelSampler.new(),null)
    for body: Dictionary in fixtures.values():
        var centre: Vector2 = body.centre
        var sample := query.sample(centre)
        assert(sample.present and sample.body_id == body.body_id and sample.depth > 1.0,"Small body did not contain usable water")
        assert(sample.flow == Vector2.ZERO and sample.downstream_id == "","Closed pond invented a river outlet")
        assert(is_equal_approx(sample.surface_height,body.level))
        assert(planner.definition(centre) == WaterBodyPlan.definition_at(centre),"Private/static blueprints differ")
        for i in range(24):
            var direction := Vector2.RIGHT.rotated(i*TAU/24.0)
            var bank := centre+direction*maxf(body.axes.x,body.axes.y)*1.08
            assert(not query.sample(bank).present,"Small lake leaked beyond its containing shore")
        var chunk := Vector2i((centre/TerrainConfiguration.CHUNK_SIZE).floor())
        var arrays := water_builder.build_chunk_arrays(chunk)
        assert(not arrays.is_empty(),"Small body has gameplay water but no rendered surface")
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var origin := Vector2(chunk)*TerrainConfiguration.CHUNK_SIZE
        for i in range(0,vertices.size(),3):
            assert(vertices[i].y == vertices[i+1].y and vertices[i].y == vertices[i+2].y,"Small body surface was inclined")
            var middle := (vertices[i]+vertices[i+1]+vertices[i+2])/3.0
            var point := origin+Vector2(middle.x,middle.z)
            var wet := query.sample(point)
            assert(wet.present and absf(wet.surface_height-middle.y)<0.001,"Rendered pond disagreed with gameplay water")
        var job := TerrainGenerationJob.new(chunk,{})
        var worker: int = WorkerThreadPool.add_task(job.generate)
        WorkerThreadPool.wait_for_task_completion(worker)
        var generated := job.generate()
        assert(generated[1] == arrays,"Terrain worker water buffers differed from direct pond generation")
    assert(not query.sample(Vector2.ZERO).present)
    print("PASS small-water density ",counts,", bounded footprints, cache/worker determinism, calm closed basins, containing shores and rendered/query/worker parity")
    quit()

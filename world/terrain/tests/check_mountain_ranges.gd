extends SceneTree

func _initialize() -> void:
    for phase: float in [0.0, 0.7, 2.4, 4.8]:
        var peaks := 0
        var previous := 0.0
        var rising := false
        for along: int in range(-1000, 1001, 20):
            var spine := 1760.0 + 110.0 * sin(along * 0.0018 + phase)
            var direction := Vector2.RIGHT.rotated(along / 1800.0)
            var height := SeamlessTerrainHeightSampler._rocky_range_profile(direction * spine, phase)
            assert(height >= 300.0, "Range lost its connecting saddle")
            if height < previous and rising: peaks += 1
            rising = height > previous
            previous = height
            var shoulder := SeamlessTerrainHeightSampler._rocky_range_profile(direction * (spine + 400.0), phase)
            assert(shoulder > 200.0 and shoulder < height, "Range needs broad supporting shoulders")
        assert(peaks >= 2, "Range still reads as a single peak")
        assert(is_zero_approx(SeamlessTerrainHeightSampler._rocky_range_profile(Vector2.RIGHT.rotated(1900.0 / 1800.0) * 1760.0, phase)))
    var sampler := SeamlessTerrainHeightSampler.new()
    var independent := SeamlessTerrainHeightSampler.new()
    for cell: Vector2i in [Vector2i(1, 1), Vector2i(-2, 1), Vector2i(1, -2)]:
        var definition := BiomeProfile.region(cell)
        assert(SeamlessTerrainHeightSampler.rocky_mountain_uplift(definition.centre) == 0.0, "Biome core changed")
        for offset: Vector2 in [Vector2(1800, 0), Vector2(1800, 500), Vector2(1800, -500)]:
            var point: Vector2 = definition.centre + offset.rotated(-definition.phase)
            assert(SeamlessTerrainHeightSampler.rocky_mountain_uplift(point) == SeamlessTerrainHeightSampler.rocky_mountain_uplift(point, definition))
            assert(sampler.sample_height(point.x, point.y) == independent.sample_height(point.x, point.y), "Independent sampler diverged")
        var boundary := Vector2(cell) * BiomeProfile.REGION_SIZE
        for t: int in range(0, 4097, 128):
            var point := boundary + Vector2(0, t)
            assert(SeamlessTerrainHeightSampler.rocky_mountain_uplift(point) == 0.0)
            var left := SeamlessTerrainHeightSampler.rocky_mountain_uplift(point - Vector2(0.1, 0))
            var right := SeamlessTerrainHeightSampler.rocky_mountain_uplift(point + Vector2(0.1, 0))
            assert(absf(left - right) < 0.01, "Range seam at biome boundary")
    assert(SeamlessTerrainHeightSampler.rocky_mountain_uplift(Vector2.ZERO) == 0.0)
    _check_walkable_summits(sampler)
    print("PASS multiple connected summits, broad shoulders, tapered ends, protected biome/spawn cores, boundary continuity and independent sampler parity")
    quit()

func _check_walkable_summits(sampler: SeamlessTerrainHeightSampler) -> void:
    var tested := 0
    var accessible := 0
    const SIZE := 129
    const STEP := 32.0
    for cell: Vector2i in [Vector2i(1, 1), Vector2i(-2, 1), Vector2i(1, -2), Vector2i(3, 2), Vector2i(-3, -2)]:
        var origin := Vector2(cell) * BiomeProfile.REGION_SIZE
        var heights := PackedFloat64Array()
        var uplifts := PackedFloat64Array()
        heights.resize(SIZE * SIZE)
        uplifts.resize(SIZE * SIZE)
        for z: int in range(SIZE):
            for x: int in range(SIZE):
                var point := origin + Vector2(x, z) * STEP
                heights[z * SIZE + x] = sampler.sample_height(point.x, point.y)
                uplifts[z * SIZE + x] = SeamlessTerrainHeightSampler.rocky_mountain_uplift(point)
        var walkable := PackedByteArray()
        var reached := PackedByteArray()
        var parents := PackedInt32Array()
        walkable.resize(SIZE * SIZE)
        reached.resize(SIZE * SIZE)
        parents.resize(SIZE * SIZE)
        parents.fill(-1)
        var queue: Array[int] = []
        for z: int in range(1, SIZE - 1):
            for x: int in range(1, SIZE - 1):
                var index := z * SIZE + x
                var dx := maxf(absf(heights[index + 1] - heights[index]), absf(heights[index - 1] - heights[index])) / STEP
                var dz := maxf(absf(heights[index + SIZE] - heights[index]), absf(heights[index - SIZE] - heights[index])) / STEP
                if Vector2(dx, dz).length() >= tan(deg_to_rad(40.0)): continue
                walkable[index] = 1
                if uplifts[index] < 20.0:
                    reached[index] = 1
                    queue.append(index)
        var cursor := 0
        while cursor < queue.size():
            var index: int = queue[cursor]
            cursor += 1
            for offset: int in [-1, 1, -SIZE, SIZE]:
                var next := index + offset
                if next < 0 or next >= reached.size() or reached[next] or not walkable[next]: continue
                reached[next] = 1
                parents[next] = index
                queue.append(next)
        for z: int in range(2, SIZE - 2):
            for x: int in range(2, SIZE - 2):
                var index := z * SIZE + x
                if uplifts[index] < 150.0: continue
                var peak := true
                for offset: int in [-1, 1, -SIZE, SIZE, -SIZE - 1, -SIZE + 1, SIZE - 1, SIZE + 1]:
                    if heights[index + offset] >= heights[index]: peak = false
                if not peak: continue
                tested += 1
                if not reached[index]: continue
                var route_walkable := true
                var current := index
                while parents[current] >= 0:
                    var previous: int = parents[current]
                    var start := origin + Vector2(current % SIZE, current / SIZE) * STEP
                    var end := origin + Vector2(previous % SIZE, previous / SIZE) * STEP
                    for fraction: float in [0.0, 0.25, 0.5, 0.75]:
                        var point := start.lerp(end, fraction)
                        var h := sampler.sample_height(point.x, point.y)
                        var dx := (sampler.sample_height(point.x + 8.0, point.y) - h) / 8.0
                        var dz := (sampler.sample_height(point.x, point.y + 8.0) - h) / 8.0
                        if Vector2(dx, dz).length() >= tan(deg_to_rad(45.0)): route_walkable = false
                    current = previous
                if route_walkable: accessible += 1
    print("Walkable final-terrain summits: %d/%d" % [accessible, tested])
    assert(tested >= 6 and accessible >= ceili(tested * 0.8), "Most mountain summits need an ordinary walking approach")
    for height: int in range(0, 600):
        var low := TerrainHeightSampler.mountain_benches(float(height), 75.0, 0.65)
        var high := TerrainHeightSampler.mountain_benches(float(height) + 0.01, 75.0, 0.65)
        assert(high >= low and high - low < 0.017, "Terrace introduced a discontinuity")

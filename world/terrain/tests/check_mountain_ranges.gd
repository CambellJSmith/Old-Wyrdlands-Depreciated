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
            assert(height >= 950.0, "Range lost its connecting saddle")
            if height < previous and rising: peaks += 1
            rising = height > previous
            previous = height
            var shoulder := SeamlessTerrainHeightSampler._rocky_range_profile(direction * (spine + 400.0), phase)
            assert(shoulder > 350.0 and shoulder < height, "Range needs broad supporting shoulders")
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
    print("PASS multiple connected summits, broad shoulders, tapered ends, protected biome/spawn cores, boundary continuity and independent sampler parity")
    quit()

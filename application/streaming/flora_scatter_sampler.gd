extends RefCounted
class_name FloraScatterSampler
const HASH_MAXIMUM := 2147483647.0
const VISIBILITY_MARGIN := 90.0
const SLOPE_SAMPLE_DISTANCE := 4.0

enum Species { GRASS, SHRUB, FERN, REED, FLOWER }

const SPECIES_NAMES := ["Grass", "Shrubs", "Ferns", "Reeds", "Wildflowers"]
const CELL_SIZES := [4.8, 13.0, 16.0, 10.5, 14.5]
const VISIBILITY_RANGES := [310.0, 720.0, 560.0, 560.0, 480.0]
const SLOPE_LIMITS := [3.8, 5.4, 4.4, 3.0, 3.1]
const ALTITUDE_FADE_STARTS := [1500.0, 1200.0, 1050.0, 1450.0, 1250.0]
const ALTITUDE_FADE_ENDS := [2750.0, 2150.0, 1900.0, 2250.0, 2200.0]
const MIN_WATER_CLEARANCES := [7.0, 16.0, 10.0, -0.75, 8.0]
const MAX_WATER_CLEARANCES := [INF, INF, INF, 4.4, INF]
const JITTERS := [0.82, 0.72, 0.78, 0.84, 0.80]
const SALTS := [17, 71, 131, 191, 251]
const FLOWER_COLORS := [
    Color(0.94, 0.78, 0.20),
    Color(0.86, 0.84, 0.73),
    Color(0.56, 0.35, 0.72),
    Color(0.35, 0.53, 0.77),
]

var surface: ChunkSurfaceSnapshot
var reservations: DecorationReservationIndex
var _fertility_noise: FastNoiseLite
var _moisture_noise: FastNoiseLite
var _patch_noise: FastNoiseLite
var _wetland_noise: FastNoiseLite
var _flower_noise: FastNoiseLite
func _init():
    _fertility_noise = _create_noise(601, 0.00085, 3, 0.54)
    _moisture_noise = _create_noise(617, 0.00145, 3, 0.52)
    _patch_noise = _create_noise(641, 0.0075, 2, 0.48)
    _wetland_noise = _create_noise(659, 0.0032, 2, 0.50)
    _flower_noise = _create_noise(683, 0.0023, 3, 0.53)
func candidates(cell: Vector2i) -> Array[Vector2]:
    var result: Array[Vector2] = []
    var origin := Vector2(cell) * TerrainConfiguration.CHUNK_SIZE
    for species: int in range(1, SPECIES_NAMES.size()):
        var spacing: float = CELL_SIZES[species]
        for z: int in range(floori(origin.y / spacing), floori((origin.y + TerrainConfiguration.CHUNK_SIZE - 0.001) / spacing) + 1):
            for x: int in range(floori(origin.x / spacing), floori((origin.x + TerrainConfiguration.CHUNK_SIZE - 0.001) / spacing) + 1):
                var point := _get_candidate(x, z, spacing, JITTERS[species], SALTS[species])
                if not _inside_chunk(point, origin) or BiomeProfile.vegetation_weight(point) < 0.5: continue
                var probability := _get_probability(species, _sample_noise(_fertility_noise, point), _sample_noise(_moisture_noise, point), _sample_noise(_patch_noise, point), point)
                if _hash01(x, z, SALTS[species] + 11) <= probability: result.append(point)
    return result
func sample(cell: Vector2i) -> Dictionary:
    var result: Dictionary = {}
    for species: int in range(1, SPECIES_NAMES.size()):
        var transforms: Array[Transform3D] = []
        var colours: Array[Color] = []
        var limits: Array[float] = []
        _sample_species(species, Vector2(cell) * TerrainConfiguration.CHUNK_SIZE, transforms, colours, limits)
        result[species] = [transforms, colours, limits]
    return result
func _sample_species(species: int, chunk_origin: Vector2, transforms: Array[Transform3D], colours: Array[Color], limits: Array[float]) -> void:
    var cell_size: float = CELL_SIZES[species]
    var min_x := floori(chunk_origin.x / cell_size)
    var max_x := floori((chunk_origin.x + TerrainConfiguration.CHUNK_SIZE - 0.001) / cell_size)
    var min_z := floori(chunk_origin.y / cell_size)
    var max_z := floori((chunk_origin.y + TerrainConfiguration.CHUNK_SIZE - 0.001) / cell_size)
    for cell_z in range(min_z, max_z + 1):
        for cell_x in range(min_x, max_x + 1):
            var candidate := _get_candidate(cell_x, cell_z, cell_size, JITTERS[species], SALTS[species])
            if not _inside_chunk(candidate, chunk_origin): continue
            if BiomeProfile.vegetation_weight(candidate) < 0.5:
                continue
            var fertility := _sample_noise(_fertility_noise, candidate)
            var moisture := _sample_noise(_moisture_noise, candidate)
            var patch := _sample_noise(_patch_noise, candidate)
            var probability: float = _get_probability(species, fertility, moisture, patch, candidate)
            var roll := _hash01(cell_x, cell_z, SALTS[species] + 11)
            if roll > probability:
                continue
            if reservations.excluded(candidate, 0.0): continue
            var height := surface.ground_at(candidate)
            var altitude_weight := 1.0 - smoothstep(ALTITUDE_FADE_STARTS[species], ALTITUDE_FADE_ENDS[species], height)
            if roll > probability * altitude_weight:
                continue
            var water_clearance := height - surface.water_at(candidate)
            if water_clearance < MIN_WATER_CLEARANCES[species] or water_clearance > MAX_WATER_CLEARANCES[species]:
                continue
            var shore_weight: float = 1.0 # Retain the species-specific shore probability for later road filtering.
            if species != Species.REED:
                shore_weight = smoothstep(MIN_WATER_CLEARANCES[species], MIN_WATER_CLEARANCES[species] + 24.0, water_clearance)
                if roll > probability * altitude_weight * shore_weight:
                    continue
            if _sample_slope(candidate, height) > SLOPE_LIMITS[species]:
                continue
            transforms.append(_make_transform(species, cell_x, cell_z, candidate, chunk_origin, height))
            colours.append(_get_colour(species, cell_x, cell_z, fertility, moisture, candidate))
            limits.append(1.0 - roll / (probability * altitude_weight * shore_weight) if probability * altitude_weight * shore_weight > 0.0 else 1.0) # Preserve the original probability decision when road suppression changes.

func _get_probability(species: int, fertility: float, moisture: float, patch: float, position: Vector2) -> float:
    match species:
        Species.GRASS:
            return .15 + smoothstep(.32,.72,patch) * lerpf(.30,.72,fertility)
        Species.SHRUB:
            return 0.12 + smoothstep(0.30, 0.78, fertility) * lerpf(0.30, 1.0, patch) * 0.58
        Species.FERN:
            return 0.04 + smoothstep(0.48, 0.78, moisture) * smoothstep(0.34, 0.72, fertility) * lerpf(0.45, 1.0, patch) * 0.62
        Species.REED:
            var wetland := _sample_noise(_wetland_noise, position)
            return clampf(0.28 + smoothstep(0.26, 0.76, wetland) * 0.60 + moisture * 0.08, 0.0, 0.94)
        Species.FLOWER:
            var flower_field := _sample_noise(_flower_noise, position)
            return 0.025 + smoothstep(0.52, 0.76, flower_field) * smoothstep(0.32, 0.70, fertility) * lerpf(0.45, 1.0, patch) * 0.54
    return 0.0

func _make_transform(species: int, cell_x: int, cell_z: int, position: Vector2, chunk_origin: Vector2, height: float) -> Transform3D:
    var width_min: float = [0.76, 0.72, 0.70, 0.78, 0.70][species]
    var width_max: float = [1.34, 1.65, 1.38, 1.42, 1.26][species]
    var height_min: float = [0.62, 0.62, 0.68, 0.72, 0.64][species]
    var height_max: float = [1.52, 1.45, 1.30, 1.58, 1.30][species]
    var width_scale: float = lerpf(width_min, width_max, _hash01(cell_x, cell_z, SALTS[species] + 23))
    var height_scale: float = lerpf(height_min, height_max, _hash01(cell_x, cell_z, SALTS[species] + 29))
    var yaw := _hash01(cell_x, cell_z, SALTS[species] + 31) * TAU
    var basis := Basis(Vector3.UP, yaw).scaled(Vector3(width_scale, height_scale, width_scale))
    var y_offset := -0.08 if species == Species.REED else -0.02
    var local_position := Vector3(position.x - chunk_origin.x, height + y_offset, position.y - chunk_origin.y)
    return Transform3D(basis, local_position)

func _get_colour(species: int, cell_x: int, cell_z: int, fertility: float, moisture: float, position: Vector2) -> Color:
    var colour: Color = Color.WHITE
    match species:
        Species.GRASS:
            colour = Color(0.30, 0.37, 0.11).lerp(Color(0.16, 0.42, 0.10), moisture * 0.62 + fertility * 0.38)
        Species.SHRUB:
            colour = Color(0.18, 0.29, 0.09).lerp(Color(0.09, 0.31, 0.08), moisture * 0.55 + fertility * 0.45)
        Species.FERN:
            colour = Color(0.07, 0.25, 0.09).lerp(Color(0.16, 0.43, 0.13), moisture * 0.70 + fertility * 0.30)
        Species.REED:
            var wetland := _sample_noise(_wetland_noise, position)
            colour = Color(0.42, 0.43, 0.16).lerp(Color(0.20, 0.42, 0.13), moisture * 0.65 + wetland * 0.35)
        Species.FLOWER:
            var index := mini(floori(_hash01(cell_x, cell_z, 281) * FLOWER_COLORS.size()), FLOWER_COLORS.size() - 1)
            colour = FLOWER_COLORS[index].lerp(Color(0.16, 0.42, 0.10), 0.18 + moisture * 0.10)
    var brightness := lerpf(0.84, 1.16, _hash01(cell_x, cell_z, SALTS[species] + 37))
    return Color(clampf(colour.r * brightness, 0.0, 1.0), clampf(colour.g * brightness, 0.0, 1.0), clampf(colour.b * brightness, 0.0, 1.0), 1.0)

func _get_candidate(cell_x: int, cell_z: int, cell_size: float, jitter: float, salt: int) -> Vector2:
    var centre := Vector2((cell_x + 0.5) * cell_size, (cell_z + 0.5) * cell_size)
    var half_jitter := cell_size * jitter * 0.5
    return centre + Vector2(
        lerpf(-half_jitter, half_jitter, _hash01(cell_x, cell_z, salt)),
        lerpf(-half_jitter, half_jitter, _hash01(cell_x, cell_z, salt + 1))
    )

func _inside_chunk(position: Vector2, origin: Vector2) -> bool:
    return position.x >= origin.x and position.x < origin.x + TerrainConfiguration.CHUNK_SIZE and position.y >= origin.y and position.y < origin.y + TerrainConfiguration.CHUNK_SIZE

func _sample_slope(position: Vector2, centre_height: float) -> float:
    var diagonal := Vector2(SLOPE_SAMPLE_DISTANCE, SLOPE_SAMPLE_DISTANCE)
    return maxf(absf(surface.height_at(position + diagonal) - centre_height), absf(surface.height_at(position - diagonal) - centre_height))

func _sample_noise(noise: FastNoiseLite, position: Vector2) -> float:
    return clampf((noise.get_noise_2d(position.x, position.y) + 1.0) * 0.5, 0.0, 1.0)

func _hash01(x: int, z: int, salt: int) -> float:
    var value := x * 374761393 + z * 668265263 + salt * 982451653 + TerrainHeightSampler.WORLD_SEED * 31
    value = (value ^ (value >> 13)) & 0x7fffffff
    value = (value * 1274126177) & 0x7fffffff
    value = value ^ (value >> 16)
    return float(value & 0x7fffffff) / HASH_MAXIMUM

func _create_noise(seed_offset: int, frequency: float, octaves: int, gain: float) -> FastNoiseLite:
    var noise := FastNoiseLite.new()
    noise.seed = TerrainHeightSampler.WORLD_SEED + seed_offset
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = frequency
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = octaves
    noise.fractal_gain = gain
    noise.fractal_lacunarity = 2.0
    return noise


func candidates_incremental(cell: Vector2i, scheduler: GenerationScheduler) -> Array[Vector2]:
    var result: Array[Vector2] = []
    var origin := Vector2(cell) * TerrainConfiguration.CHUNK_SIZE
    for species: int in range(1, SPECIES_NAMES.size()):
        var spacing: float = CELL_SIZES[species]
        for z: int in range(floori(origin.y / spacing), floori((origin.y + TerrainConfiguration.CHUNK_SIZE - 0.001) / spacing) + 1):
            for x: int in range(floori(origin.x / spacing), floori((origin.x + TerrainConfiguration.CHUNK_SIZE - 0.001) / spacing) + 1):
                if not await scheduler.checkpoint(): return []
                var point := _get_candidate(x, z, spacing, JITTERS[species], SALTS[species])
                if not _inside_chunk(point, origin) or BiomeProfile.vegetation_weight(point) < 0.5: continue
                var probability := _get_probability(species, _sample_noise(_fertility_noise, point), _sample_noise(_moisture_noise, point), _sample_noise(_patch_noise, point), point)
                if _hash01(x, z, SALTS[species] + 11) <= probability: result.append(point)
    return result

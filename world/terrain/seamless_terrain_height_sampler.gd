extends TerrainHeightSampler # Reuses the complete deterministic geological terrain generator while replacing only its discontinuous local-water profile.
class_name SeamlessTerrainHeightSampler # Retains smooth coastal terrain while water rendering and gameplay use horizontal surfaces.

var _water_body_plan: WaterBodyPlan = WaterBodyPlan.new() # Caches the immutable province privately for final terrain shaping.
var _biome_cell := Vector2i(2147483647, 2147483647)
var _biome_definition: Dictionary = {}

func biome_definition_at(point: Vector2) -> Dictionary:
    var cell := Vector2i((point / BiomeProfile.REGION_SIZE).floor())
    if cell != _biome_cell:
        _biome_cell = cell
        _biome_definition = BiomeProfile.region(cell)
    return _biome_definition

func _get_local_water_level(regional_height: float) -> float: # Replaces hard water-tier selection with the shared continuous geological water profile.
    return TerrainWaterProfile.get_continuous_level(regional_height) # Preserves existing terrain and saved locations when changing the water surface.

func sample_height(world_x: float, world_z: float) -> float:
    var point := Vector2(world_x, world_z)
    var definition := biome_definition_at(point)
    var height := BiomeProfile.height(point, super.sample_height(world_x, world_z), definition)
    return _water_body_plan.shape(point, height + rocky_mountain_uplift(point, definition)) # Resolve the basin shore after biome and mountain terrain shaping.

static func rocky_mountain_uplift(point: Vector2, cached_definition: Dictionary = {}) -> float:
    # Compact ranges fill the temperate margins between broad biome centres.
    # Absolute coordinates keep workers, physics and adjacent chunks identical.
    var biome := BiomeProfile.region_at(point) if cached_definition.is_empty() else cached_definition
    var local: Vector2 = (point - biome.centre).rotated(biome.phase)
    var uplift := _rocky_range_profile(local, biome.phase)
    # Leave the initial province gentle and the ice/river/volcano cores intact.
    var cell_local: Vector2 = point - Vector2(Vector2i(floori(point.x / BiomeProfile.REGION_SIZE), floori(point.y / BiomeProfile.REGION_SIZE))) * BiomeProfile.REGION_SIZE
    var edge_distance := minf(minf(cell_local.x, cell_local.y), minf(BiomeProfile.REGION_SIZE - cell_local.x, BiomeProfile.REGION_SIZE - cell_local.y))
    return uplift * smoothstep(0.0, 280.0, edge_distance) * smoothstep(1000.0, 1500.0, point.length()) * (1.0 - BiomeProfile.weight(point, biome))

static func _rocky_range_profile(local: Vector2, phase: float) -> float:
    # One continuous spine supports every summit, instead of overlapping cones.
    # Broad smooth shoulders and rounded ends avoid needle peaks and hard walls.
    # Curve around the biome's core instead of squeezing a straight wall
    # between that core and the region boundary.
    var along := atan2(local.y, local.x) * 1800.0
    var end_weight := 1.0 - smoothstep(1150.0, 1900.0, absf(along))
    if end_weight <= 0.0: return 0.0
    var spine := 1760.0 + 110.0 * sin(along * 0.0018 + phase)
    var across := absf(local.length() - spine)
    if across >= 1050.0: return 0.0
    var foothills := 1.0 - smoothstep(0.0, 1050.0, across)
    var crest := 1.0 - smoothstep(0.0, 620.0, across)
    # Roughly four peaks joined by elevated saddles over the full range length.
    var summits := 0.5 + 0.5 * cos(along * TAU / 820.0 + phase)
    var secondary := 0.5 + 0.5 * sin(along * TAU / 1370.0 - phase)
    var ridge_height := 650.0 + 450.0 * summits + 140.0 * secondary
    # Slanting side ridges join the spine and soften into its supporting mass.
    var spurs := 0.5 + 0.5 * cos(along * TAU / 680.0 + across * 0.0035 + phase)
    return end_weight * (300.0 * foothills + ridge_height * crest + 180.0 * spurs * foothills * (1.0 - crest))

extends RefCounted # Compose persistent loot chests beneath the disposable active cave.
class_name CaveLootPopulation # Install rewards only while their owning cave is active.

static func populate(dungeon: ProceduralDungeonWorld, occupied: Dictionary) -> void: # Build deterministic reward containers after reserving NPC patrols.
    var identity: String = dungeon.get_content_identity() # Include region, pair and generation seed in persistent reward identity.
    var placements: Array[Transform3D] = CaveLootPlanner.plan(dungeon.get_layout(), hash("cave-chests:" + identity), occupied) # Select safe cave-local positions without changing NPC generation.
    for index: int in range(placements.size()): # Create only the bounded planned reward set.
        var placement: Transform3D = placements[index] # Retain the selected orientation and floor position.
        var chest: LootChest = LootChest.new() # Reuse existing collision, search UI and saved inventory behaviour.
        chest.name = "CaveChest%d" % index # Give each reward a stable diagnostic node name.
        chest.loot_key = "cave-chest:%s:%d" % [identity, index] # Preserve emptied or partially looted contents across visits and saves.
        chest.seed_value = hash(chest.loot_key) # Vary contents independently between cave rewards.
        placement.origin.y = _support_height(dungeon, placement) + 0.02 # Keep the chest base above the highest sampled floor beneath its footprint.
        chest.transform = placement # Apply the complete cave-local placement before scene activation.
        dungeon.add_child(chest) # Let the cave own and release its rewards with the rest of its interior.

static func _support_height(dungeon: ProceduralDungeonWorld, placement: Transform3D) -> float: # Ground the complete chest footprint using the cave's authoritative height source.
    var height: float = dungeon.get_floor_height(Vector2(placement.origin.x, placement.origin.z)) # Begin at the chest's floor centre.
    for x: float in [-0.61, 0.61]: # Sample the horizontal collision footprint edges.
        for z: float in [-0.38, 0.38]: # Sample the depth collision footprint edges.
            var corner: Vector3 = placement * Vector3(x, 0.0, z) # Rotate each footprint corner into cave-local coordinates.
            height = maxf(height, dungeon.get_floor_height(Vector2(corner.x, corner.z))) # Keep the rigid chest above sloping floor corners.
    return height # Return the supported base elevation without physics raycasts.

extends RefCounted # Furnish each actual room with deterministic domestic or magical details.
class_name HouseInteriorFurniture # Keep prop composition separate from physical architecture and travel.

static func build(geometry: InteriorGeometry, plan: Dictionary) -> void: # Give every usable floor a deliberate household purpose.
    var layout: int = int(plan.parameters.get("layout", HouseRecipe.Layout.COTTAGE)) # Resolve the family's exterior identity.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Keep decorative choices isolated from world generation.
    rng.seed = int(plan.parameters.get("seed", 1)) ^ 381709 # Preserve room identity across visits and save reloads.
    var blanket: Color = [Color("855264"), Color("4f7680"), Color("85804d"), Color("745d92")][rng.randi_range(0, 3)] # Give households a stable textile palette.
    var modules: Array[Dictionary] = plan.modules # Read the actual main and annex rooms.
    for index: int in range(modules.size()): # Furnish connected wings instead of leaving empty add-on volumes.
        var module: Dictionary = modules[index] # Read this room's generated dimensions.
        for level: int in range(int(module.floors)): # Build useful rooms on every floor.
            var rect: Rect2 = HouseInteriorPlan.floor_rect(module, level, layout) # Match the current room's real footprint.
            var y: float = float(level) * float(plan.height) + 0.09 # Rest furnishings on the visual floor surface.
            var main: bool = bool(module.get("main", false)) # Keep the main stairwell and entry reserved.
            if main and layout == HouseRecipe.Layout.CROSS: # Keep the central stair hall clear between both connected side wings.
                if level > 0 and int(modules[1].floors) <= level: _bed(geometry, Vector3(rect.position.x + 0.6, y, rect.get_center().y), 0.8, blanket) # Furnish the upper dead-end alcove only when no side room needs this passage.
            elif not main: # Give annexes independent purposes linked to their floor.
                _annex(geometry, rect, y, level, blanket) # Furnish lower side rooms as kitchens or stores and upper wings as bedrooms.
            elif layout == HouseRecipe.Layout.WIZARD_TOWER: # Give every tower storey a distinct magical use.
                _wizard(geometry, rect, y, level, blanket) # Build alchemy, library and private study floors.
            elif level == 0: # Keep ordinary ground floors useful as living spaces.
                _kitchen(geometry, rect, y, int(module.floors) > 1) # Add working surfaces, food stores and a fireplace or oven.
                _table(geometry, Vector3(rect.end.x - 0.65, y, rect.position.y + 1.85), minf(0.85, rect.size.x - 3.15), 0.9) # Keep dining furniture in the side strip beside the entrance aisle.
                if int(module.floors) == 1: # Add sleeping space to houses without an upper bedroom.
                    _bed(geometry, Vector3(rect.position.x + 0.75, y, rect.get_center().y - 0.25), 1.1, blanket) # Keep the bed outside the central walking aisle.
                if layout == HouseRecipe.Layout.LONGHALL: _longhall(geometry, rect, y, blanket) # Extend communal seating and bunks along the longer hall.
            else: # Give upper domestic floors private sleeping and storage space.
                _bed(geometry, Vector3(rect.end.x - 0.18 - clampf(rect.size.x - 3.2, 0.8, 1.25) * 0.5, y, rect.get_center().y - 0.25), clampf(rect.size.x - 3.2, 0.8, 1.25), blanket) # Keep even compact bedrooms outside the stairwell and corridor.
                _wardrobe(geometry, Vector3(rect.end.x - 0.45, y, rect.end.y - 0.55), 0.7) # Place storage against the rear wall.
                if rect.size.y >= 5.2: _desk(geometry, Vector3(rect.end.x - 0.55, y, rect.position.y + 1.0), 0.8) # Give upper rooms a small writing nook beside the front landing.
            var rug_width: float = 0.65 if main and int(module.floors) > 1 else 0.95 # Keep rugs inside the circulation aisle.
            var rug_x: float = float(plan.corridor) if main else rect.get_center().x # Align textiles with a clear walking route.
            geometry.box("Woven Runner", Vector3(rug_x, y + 0.012, rect.get_center().y), Vector3(rug_width, 0.012, maxf(0.9, rect.size.y - 2.4)), blanket.darkened(0.2)) # Add a low-profile textile without creating a physical trip edge.
            if rect.size.x >= 6.0 and level > 0: _partition(geometry, rect, y, float(plan.height), float(plan.corridor)) # Give larger upstairs rooms actual bedroom privacy around an open doorway.
    var main_rect: Rect2 = HouseInteriorPlan.floor_rect(modules[0], 0, layout) # Resolve the household's common storage position.
    var chest: LootChest = LootChest.new() # Use the existing interactive persistent container behavior.
    chest.name = "Household Chest" # Identify the usable room storage clearly.
    chest.loot_key = String(plan.parameters.get("interior_key", "house:%d" % int(plan.parameters.get("seed", 1)))) # Retain contents independently from disposable room instances.
    chest.seed_value = int(plan.parameters.get("seed", 1)) # Reuse the house's stable identity for initial loot.
    chest.position = Vector3(0.0 if layout == HouseRecipe.Layout.CROSS else float(plan.corridor), 0.1, main_rect.end.y - 0.6) # Keep storage away from the exit and stairs.
    geometry.add_component(chest) # Tie the container's native interaction and lifecycle to the room.

static func _bed(geometry: InteriorGeometry, position: Vector3, width: float, blanket: Color) -> void: # Build a recognizable bed with frame, mattress, pillow and bedding.
    geometry.box("Bed Frame", position + Vector3(0.0, 0.26, 0.0), Vector3(width, 0.5, 1.9), Color("584130"), true) # Give the bed its physical footprint.
    geometry.box("Mattress", position + Vector3(0.0, 0.55, 0.0), Vector3(width - 0.06, 0.16, 1.82), Color("d6c7a7")) # Add a soft contrasting mattress surface.
    geometry.box("Bed Blanket", position + Vector3(0.0, 0.65, -0.12), Vector3(width - 0.08, 0.06, 1.4), blanket) # Give each household a stable textile identity.
    geometry.box("Pillow", position + Vector3(0.0, 0.68, 0.65), Vector3(width * 0.72, 0.12, 0.38), Color("ede1c9")) # Place bedding at the head end.
    geometry.box("Bed Headboard", position + Vector3(0.0, 0.68, 0.96), Vector3(width + 0.04, 0.85, 0.08), Color("634a35")) # Distinguish the bed from a plain box.

static func _table(geometry: InteriorGeometry, position: Vector3, width: float, depth: float, seating: bool = true) -> void: # Build a compact dining table and place setting without blocking the aisle.
    width = maxf(0.55, width) # Keep small house tables physically usable.
    geometry.box("Dining Table", position + Vector3(0.0, 0.4, 0.0), Vector3(width, 0.8, depth), Color("745338"), true) # Match a simple physical table footprint.
    geometry.box("Tabletop", position + Vector3(0.0, 0.82, 0.0), Vector3(width + 0.04, 0.08, depth + 0.04), Color("967049")) # Add a distinct table edge.
    geometry.box("Wooden Bowl", position + Vector3(0.0, 0.9, 0.05), Vector3(0.24, 0.08, 0.24), Color("b89762")) # Add a visible place setting.
    geometry.box("Bread Loaf", position + Vector3(0.15, 0.97, -0.1), Vector3(0.23, 0.1, 0.14), Color("bf914d")) # Make dining spaces feel occupied.
    if seating: geometry.box("Dining Stool", position + Vector3(0.0, 0.24, -depth * 0.5 - 0.36), Vector3(width * 0.62, 0.48, 0.44), Color("66503a"), true) # Place seating along the wall strip rather than across the central route.

static func _kitchen(geometry: InteriorGeometry, rect: Rect2, y: float, stairs: bool) -> void: # Build a pantry worktop and a visible cooking hearth.
    var centre: Vector3 = Vector3(rect.end.x - 0.45, y, rect.end.y - 0.75) # Place the pantry counter against the rear side wall.
    geometry.box("Kitchen Cabinet", centre + Vector3.UP * 0.48, Vector3(0.66, 0.96, 1.0), Color("735439"), true) # Give kitchen storage matching physical collision.
    geometry.box("Kitchen Worktop", centre + Vector3.UP * 1.0, Vector3(0.72, 0.08, 1.05), Color("ac9570")) # Add a readable work surface.
    geometry.box("Flour Sack", centre + Vector3(0.0, 1.18, 0.2), Vector3(0.28, 0.3, 0.3), Color("cbb998")) # Dress the counter with household supplies.
    geometry.box("Cooking Pot", centre + Vector3(0.0, 1.16, -0.22), Vector3(0.3, 0.25, 0.3), Color("444d52")) # Suggest a working kitchen rather than empty shelving.
    if stairs and rect.size.y < 5.2: return # Use the compact pantry worktop as the cooking area when a separate hearth would overlap it.
    var hearth_x: float = rect.end.x - 0.44 if stairs else rect.position.x + 0.44 # Preserve the entire left stair block in multi-storey houses.
    var hearth_z: float = rect.get_center().y + 0.85 if stairs else rect.end.y - 0.6 # Keep the hearth separate from the pantry counter and beds.
    geometry.box("Stone Hearth", Vector3(hearth_x, y + 0.75, hearth_z), Vector3(0.62, 1.5, 0.8), Color("65665d"), true) # Build a solid fireplace surround.
    geometry.box("Fireplace Opening", Vector3(hearth_x + (-0.33 if stairs else 0.33), y + 0.5, hearth_z), Vector3(0.025, 0.65, 0.5), Color("302d2b")) # Face the firebox toward the room.
    geometry.box("Hearth Embers", Vector3(hearth_x + (-0.35 if stairs else 0.35), y + 0.25, hearth_z), Vector3(0.03, 0.12, 0.38), Color("cd793c")) # Add restrained fire colour without animated lights.

static func _wardrobe(geometry: InteriorGeometry, position: Vector3, width: float) -> void: # Build storage with visible doors and fittings.
    geometry.box("Wardrobe", position + Vector3.UP * 0.9, Vector3(width, 1.8, 0.6), Color("5c4432"), true) # Give the cabinet a solid footprint against the wall.
    for x: float in [-width * 0.15, width * 0.15]: geometry.box("Wardrobe Handle", position + Vector3(x, 0.95, -0.32), Vector3(0.04, 0.1, 0.04), Color("b59a61")) # Mark the paired cabinet doors.

static func _desk(geometry: InteriorGeometry, position: Vector3, width: float) -> void: # Add a writing desk with paper and a small book stack.
    geometry.box("Writing Desk", position + Vector3.UP * 0.4, Vector3(width, 0.8, 0.55), Color("715138"), true) # Keep the solid desk within its room's side strip.
    geometry.box("Writing Paper", position + Vector3(-0.12, 0.82, 0.0), Vector3(0.28, 0.02, 0.3), Color("e5d4b3")) # Give the desktop readable purpose.
    for index: int in range(3): geometry.box("Desk Book", position + Vector3(width * 0.25, 0.84 + float(index) * 0.05, 0.0), Vector3(0.18, 0.04, 0.26), Color("604975") if index % 2 == 0 else Color("447375")) # Build bounded coloured book stacks.

static func _annex(geometry: InteriorGeometry, rect: Rect2, y: float, level: int, blanket: Color) -> void: # Give real side wings useful domestic room layouts.
    if level == 0: # Keep ground annexes useful as dedicated kitchens and stores.
        _kitchen(geometry, rect, y, false) # Fit pantry surfaces and a hearth to the wing's actual footprint.
        _table(geometry, Vector3(rect.get_center().x, y, rect.end.y - 1.2), minf(1.4, rect.size.x - 1.2), 0.7, rect.size.y >= 3.4) # Keep the connection side open for walking into the wing.
    else: # Use upper annexes as private sleeping rooms.
        _bed(geometry, Vector3(rect.get_center().x, y, rect.end.y - 1.25), minf(1.3, rect.size.x - 1.0), blanket) # Place bedding beyond the connected doorway.
        _wardrobe(geometry, Vector3(rect.end.x - 0.5, y, rect.position.y + 0.55), 0.75) # Keep clothes storage away from the bed and entrance.

static func _longhall(geometry: InteriorGeometry, rect: Rect2, y: float, blanket: Color) -> void: # Extend the longer communal house with additional seating and bunks.
    for z: float in [rect.get_center().y + 2.0, rect.get_center().y + 4.2]: # Use the extra hall depth without blocking the centre route.
        if z + 1.0 >= rect.end.y - 1.5: continue # Preserve the rear pantry and hearth area.
        _bed(geometry, Vector3(rect.position.x + 0.75, y, z), 1.1, blanket) # Build wall-side communal sleeping places.
        _table(geometry, Vector3(rect.end.x - 0.75, y, z), 0.9, 1.3) # Build additional communal dining places.

static func _wizard(geometry: InteriorGeometry, rect: Rect2, y: float, level: int, blanket: Color) -> void: # Furnish every wizard storey with a distinct magical purpose.
    var side_x: float = rect.end.x - 0.55 # Preserve the entire left stairwell and central aisle.
    if level == 0: # Reserve the entrance floor for practical alchemy work.
        _desk(geometry, Vector3(side_x, y, rect.get_center().y - 0.1), 0.85) # Build a bounded alchemy workbench beside circulation.
        for z: float in [-0.15, 0.1, 0.3]: geometry.box("Alchemy Phial", Vector3(side_x, y + 0.96, rect.get_center().y + z), Vector3(0.08, 0.25, 0.08), Color("6b9b87")) # Give the bench visible potion-making supplies.
        _wardrobe(geometry, Vector3(side_x, y, rect.end.y - 0.55), 0.75) # Store reagents at the back of the laboratory.
    elif level == 1: # Give the middle floor a clear library identity.
        geometry.box("Library Cabinet", Vector3(side_x, y + 1.0, rect.get_center().y), Vector3(0.65, 2.0, 1.6), Color("493a32"), true) # Keep the library shelving within the wall-side strip.
        for shelf: int in range(3): # Fill a few wide shelves with readable spellbook spines.
            for book: int in range(5): geometry.box("Library Spellbook", Vector3(side_x - 0.35, y + 0.35 + float(shelf) * 0.6, rect.get_center().y - 0.6 + float(book) * 0.3), Vector3(0.08, 0.4, 0.22), Color("6e487b") if book % 2 == 0 else Color("547b93")) # Keep book detail batched and bounded.
        if rect.size.y >= 5.2: _desk(geometry, Vector3(side_x, y, rect.position.y + 1.0), 0.85) # Add a reading desk beside the front landing.
    else: # Make the upper tower a private study and sleeping area.
        _bed(geometry, Vector3(rect.end.x - 0.18 - clampf(rect.size.x - 3.2, 0.8, 1.25) * 0.5, y, rect.get_center().y - 0.25), clampf(rect.size.x - 3.2, 0.8, 1.25), blanket) # Place a private bed clear of the stair opening.
        _desk(geometry, Vector3(side_x, y, rect.end.y - 0.7), 0.85) # Give the upper study a writing surface beside the rear window.
        var crystal: SphereMesh = SphereMesh.new() # Add a native faceted arcane focal point.
        crystal.radius = 0.18 # Keep the ornament proportional to the desktop.
        crystal.height = 0.36 # Preserve the crystal's spherical proportions.
        crystal.radial_segments = 8 # Bound decorative triangle density.
        crystal.rings = 4 # Keep a deliberate low-poly silhouette.
        geometry.append_mesh(crystal, Transform3D(Basis.IDENTITY, Vector3(side_x, y + 1.0, rect.end.y - 0.7)), Color("67aabe")) # Keep magical ornament geometry in the single opaque room draw batch.

static func _partition(geometry: InteriorGeometry, rect: Rect2, y: float, height: float, corridor: float) -> void: # Add bedroom privacy with a real open circulation doorway.
    var left: float = maxf(corridor + 0.65, rect.get_center().x + 0.8) # Keep the shared stair and walking aisle outside the partition.
    var right: float = rect.end.x - 0.1 # Stop the partition inside the outer wall.
    if right - left < 1.45: return # Keep compact rooms open instead of forcing unusable doorways.
    var door: float = (left + right) * 0.5 # Place the opening within the available private room span.
    for interval: Vector2 in [Vector2(left, door - 0.52), Vector2(door + 0.52, right)]: # Leave an actual capsule-width doorway.
        geometry.box("Bedroom Partition", Vector3((interval.x + interval.y) * 0.5, y + height * 0.5, rect.get_center().y + 0.9), Vector3(interval.y - interval.x, height, 0.12), Color("c4b08e"), true) # Keep privacy walls physically solid beside the open passage.
    geometry.box("Bedroom Door Header", Vector3(door, y + height - 0.2, rect.get_center().y + 0.9), Vector3(1.04, 0.3, 0.12), Color("634b36")) # Frame the open doorway above player headroom.

extends RefCounted # Furnish all wizard tower storeys through the shared static interior geometry.
class_name WizardTowerInterior # Keep alchemy, library and private study composition separate from domestic rooms.

static func furnish(geometry: InteriorGeometry, rect: Rect2, y: float, level: int, blanket: Color) -> void: # Furnish every wizard storey with a distinct magical purpose.
    var side_x: float = rect.end.x - 0.55 # Preserve the entire left stairwell and central aisle.
    if level == 0: # Reserve the entrance floor for practical alchemy work.
        HouseInteriorFurniture.desk(geometry, Vector3(side_x, y, rect.get_center().y - 0.1), 0.85) # Build a bounded alchemy workbench beside circulation.
        for z: float in [-0.15, 0.1, 0.3]: geometry.box("Alchemy Phial", Vector3(side_x, y + 0.96, rect.get_center().y + z), Vector3(0.08, 0.25, 0.08), Color("6b9b87")) # Give the bench visible potion-making supplies.
        HouseInteriorFurniture.wardrobe(geometry, Vector3(side_x, y, rect.end.y - 0.55), 0.75) # Store reagents at the back of the laboratory.
    elif level == 1: # Give the middle floor a clear library identity.
        geometry.box("Library Cabinet", Vector3(side_x, y + 1.0, rect.get_center().y), Vector3(0.65, 2.0, 1.6), Color("493a32"), true) # Keep the library shelving within the wall-side strip.
        for shelf: int in range(3): # Fill a few wide shelves with readable spellbook spines.
            for book: int in range(5): geometry.box("Library Spellbook", Vector3(side_x - 0.35, y + 0.35 + float(shelf) * 0.6, rect.get_center().y - 0.6 + float(book) * 0.3), Vector3(0.08, 0.4, 0.22), Color("6e487b") if book % 2 == 0 else Color("547b93")) # Keep book detail batched and bounded.
        if rect.size.y >= 5.2: HouseInteriorFurniture.desk(geometry, Vector3(side_x, y, rect.position.y + 1.0), 0.85) # Add a reading desk beside the front landing.
    else: # Make the upper tower a private study and sleeping area.
        HouseInteriorFurniture.bed(geometry, Vector3(rect.end.x - 0.18 - clampf(rect.size.x - 3.2, 0.8, 1.25) * 0.5, y, rect.get_center().y - 0.25), clampf(rect.size.x - 3.2, 0.8, 1.25), blanket) # Place a private bed clear of the stair opening.
        HouseInteriorFurniture.desk(geometry, Vector3(side_x, y, rect.end.y - 0.7), 0.85) # Give the upper study a writing surface beside the rear window.
        var crystal: SphereMesh = SphereMesh.new() # Add a native faceted arcane focal point.
        crystal.radius = 0.18 # Keep the ornament proportional to the desktop.
        crystal.height = 0.36 # Preserve the crystal's spherical proportions.
        crystal.radial_segments = 8 # Bound decorative triangle density.
        crystal.rings = 4 # Keep a deliberate low-poly silhouette.
        geometry.append_mesh(crystal, Transform3D(Basis.IDENTITY, Vector3(side_x, y + 1.0, rect.end.y - 0.7)), Color("67aabe")) # Keep magical ornament geometry in the single opaque room draw batch.


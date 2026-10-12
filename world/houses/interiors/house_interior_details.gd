extends RefCounted # Give furnished houses distinct household identities without occupying their walking routes.
class_name HouseInteriorDetails # Keep decorative dressing independent from furniture collision and room architecture.

const THEMES: Array[String] = ["Herbalist", "Craftsperson", "Scholar", "Traveller"] # Name deterministic household dressing styles.
const COLOURS: Array[Color] = [Color("587452"), Color("a16b45"), Color("65567f"), Color("507889")] # Share the household's textile and pottery palette.

static func build(geometry: InteriorGeometry, plan: Dictionary) -> String: # Dress existing furniture and retain the household's recognizable identity.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Isolate decorative randomness from house generation and loot.
    rng.seed = int(plan.parameters.get("seed", 1)) ^ 916237 # Keep household identity consistent across visits.
    var style: int = rng.randi_range(0, THEMES.size() - 1) # Choose a bounded coherent household theme.
    var wizard: bool = int(plan.parameters.get("layout", 0)) == HouseRecipe.Layout.WIZARD_TOWER # Retain the wizard tower's specialized room purposes.
    var colour: Color = Color("68548d") if wizard else COLOURS[style] # Carry one palette through the room details.
    _wall_hangings(geometry, plan, colour, style, wizard) # Add visual identity beside the main entrance and upstairs windows.
    for bounds: AABB in geometry.get_feature_bounds("Kitchen Cabinet"): _pantry(geometry, bounds, colour, style) # Dress existing pantry worktops without extending their footprints.
    for bounds: AABB in geometry.get_feature_bounds("Stone Hearth"): _hearth(geometry, bounds, colour) # Add a mantle and pottery inside the hearth envelope.
    for bounds: AABB in geometry.get_feature_bounds("Tabletop"): _tableware(geometry, bounds, colour) # Give dining places cups and utensils around existing food.
    for bounds: AABB in geometry.get_feature_bounds("Desk Top"): _writing(geometry, bounds, colour, style, wizard) # Dress domestic desks and magical workbenches.
    for bounds: AABB in geometry.get_feature_bounds("Bed Blanket"): _bedding(geometry, bounds, colour) # Add textile borders to existing bedding.
    for bounds: AABB in geometry.get_feature_bounds("Wardrobe"): _linens(geometry, bounds, colour) # Stack folded household linens on existing storage.
    for bounds: AABB in geometry.get_feature_bounds("Library Cabinet"): _library(geometry, bounds, colour) # Give wizard libraries folios and labelled scroll cases.
    return "Arcane" if wizard else THEMES[style] # Expose the resolved room identity for inspection and regression checks.

static func _wall_hangings(geometry: InteriorGeometry, plan: Dictionary, colour: Color, style: int, wizard: bool) -> void: # Keep household textiles on a clear strip beside the entrance.
    var main: Dictionary = plan.modules[0] # Resolve the main entrance-bearing room.
    for level: int in range(int(main.floors)): # Give each main storey coherent household identity.
        var rect: Rect2 = HouseInteriorPlan.floor_rect(main, level, int(plan.parameters.get("layout", 0))) # Match projecting upper storeys rather than floating in front of their walls.
        var point: Vector3 = Vector3(rect.position.x + 0.65, float(level) * float(plan.height) + 1.5, rect.position.y + 0.12) # Stay beside the door and outside centered window openings.
        geometry.box("Arcane Wall Hanging" if wizard else "%s Wall Hanging" % THEMES[style], point, Vector3(0.65, 0.8, 0.025), colour) # Hang a small woven panel flat against the wall.
        for side: float in [-1.0, 1.0]: geometry.box("Hanging Border", point + Vector3(side * 0.28, 0.0, 0.018), Vector3(0.025, 0.75, 0.012), Color("c8b37a")) # Give textiles restrained contrasting borders.
        geometry.box("Hanging Rail", point + Vector3(0.0, 0.43, 0.0), Vector3(0.74, 0.045, 0.07), Color("62462e")) # Support the hanging with a visible wooden rod.
        if wizard: # Give towers an arcane geometric emblem.
            geometry.box("Arcane Sigil", point + Vector3(0.0, 0.0, 0.022), Vector3(0.07, 0.42, 0.012), Color("d3c18c")) # Form the central stitched rune.
            for side: float in [-1.0, 1.0]: geometry.box("Arcane Sigil Arm", point + Vector3(side * 0.12, side * 0.13, 0.022), Vector3(0.24, 0.04, 0.012), Color("d3c18c")) # Complete a deliberate geometric motif.
        elif style == 0: HouseInteriorProps.herbs(geometry, point + Vector3(0.0, -0.17, 0.04), Color("bcc38b")) # Give herbalist homes a botanical emblem.
        else: # Give other homes distinct stitched geometric motifs.
            for index: int in range(style + 1): geometry.box("Household Stitch", point + Vector3(0.0, -0.22 + float(index) * 0.14, 0.022), Vector3(0.3 - float(index % 2) * 0.1, 0.04, 0.012), Color("d3c18c")) # Keep the motif distinct without text or imported textures.

static func _pantry(geometry: InteriorGeometry, bounds: AABB, colour: Color, style: int) -> void: # Add pantry shelves directly above their existing cabinet footprint.
    var point: Vector3 = bounds.get_center() # Resolve the existing cabinet's centre.
    var shelf: Vector3 = Vector3(point.x, bounds.end.y + 0.65, point.z) # Stay clear of existing worktop supplies.
    geometry.box("Pantry Shelf", shelf, Vector3(bounds.size.x, 0.065, bounds.size.z), Color("75573b")) # Keep the shelf inside the cabinet's tested horizontal envelope.
    for side: float in [-1.0, 1.0]: geometry.box("Shelf Bracket", shelf + Vector3(bounds.size.x * 0.4, -0.16, side * bounds.size.z * 0.3), Vector3(0.045, 0.3, 0.06), Color("5a452e")) # Support the pantry shelf from its wall-facing edge.
    for index: int in range(3): HouseInteriorProps.vessel(geometry, shelf + Vector3(0.0, 0.04, float(index - 1) * 0.29), 0.09, 0.22 + float(index % 2) * 0.04, colour.lightened(float(index) * 0.08), true) # Stock the pantry with varied sealed pottery.
    if style == 0: HouseInteriorProps.herbs(geometry, shelf + Vector3(-0.16, 0.04, -0.2), Color("819464")) # Give herbalist pantries dried botanical supplies.
    elif style == 1: geometry.box("Pantry Spice Box", shelf + Vector3(-0.16, 0.09, -0.2), Vector3(0.17, 0.1, 0.18), Color("b18a56")) # Give craft households a small fitted wooden container.

static func _hearth(geometry: InteriorGeometry, bounds: AABB, colour: Color) -> void: # Dress the existing hearth without widening its physical footprint.
    var point: Vector3 = Vector3(bounds.get_center().x, bounds.end.y + 0.045, bounds.get_center().z) # Resolve the top of the stone surround.
    geometry.box("Hearth Mantle", point, Vector3(bounds.size.x, 0.09, bounds.size.z), Color("856646")) # Cap the stone hearth with warm timber.
    HouseInteriorProps.vessel(geometry, point + Vector3(0.0, 0.05, 0.2), 0.1, 0.2, colour) # Rest a household pot on the mantle.

static func _tableware(geometry: InteriorGeometry, bounds: AABB, colour: Color) -> void: # Add place settings beside the existing bowl and bread.
    var point: Vector3 = Vector3(bounds.get_center().x, bounds.end.y + 0.005, bounds.get_center().z) # Rest all pieces on the actual tabletop.
    for side: float in [-1.0, 1.0]: HouseInteriorProps.vessel(geometry, point + Vector3(side * bounds.size.x * 0.3, 0.0, -bounds.size.z * 0.31), 0.055, 0.12, colour) # Keep compact cups away from the central food.
    geometry.box("Dining Spoon", point + Vector3(-bounds.size.x * 0.3, 0.012, 0.1), Vector3(0.025, 0.012, 0.2), Color("baa478")) # Add a simple wooden utensil to the place setting.

static func _writing(geometry: InteriorGeometry, bounds: AABB, colour: Color, style: int, wizard: bool) -> void: # Add occupation-specific supplies inside the existing desktop.
    var point: Vector3 = Vector3(bounds.position.x + 0.1, bounds.end.y + 0.005, bounds.get_center().z - 0.22) # Reserve the back corner beside existing paper and books.
    HouseInteriorProps.vessel(geometry, point, 0.045, 0.08, Color("354147"), true) # Rest a small ink bottle on the writing surface.
    geometry.box("Writing Quill", point + Vector3(0.09, 0.065, 0.01), Vector3(0.02, 0.13, 0.035), Color("e4d7ba")) # Give the paper an identifiable writing tool.
    if wizard: # Give magical workbenches sealed reagents instead of ordinary desktop supplies.
        HouseInteriorProps.vessel(geometry, point + Vector3(0.16, 0.0, 0.0), 0.04, 0.13, colour, true) # Keep a colored reagent beside the ink.
        geometry.box("Rolled Spell Scroll", point + Vector3(0.27, 0.035, 0.0), Vector3(0.13, 0.06, 0.05), Color("d9c99f")) # Add a compact parchment spell scroll.
    elif style == 0: HouseInteriorProps.herbs(geometry, point + Vector3(0.15, 0.0, 0.0), Color("7b9162")) # Place study herbs beside the herbalist's notes.
    elif style == 1: geometry.box("Craft Measuring Rule", point + Vector3(0.22, 0.02, 0.02), Vector3(0.24, 0.02, 0.035), Color("bb995d")) # Dress craft desks with a measuring tool.
    elif style == 2: geometry.box("Scholar Folio", point + Vector3(0.22, 0.035, 0.02), Vector3(0.17, 0.06, 0.11), colour) # Dress scholarly desks with another bound reference.
    else: geometry.box("Traveller Map Case", point + Vector3(0.22, 0.035, 0.02), Vector3(0.21, 0.06, 0.075), Color("9a805d")) # Give travelling households a compact route-chart case.

static func _bedding(geometry: InteriorGeometry, bounds: AABB, colour: Color) -> void: # Add woven bands on the existing bed blanket.
    for side: float in [-1.0, 1.0]: geometry.box("Blanket Woven Border", Vector3(bounds.get_center().x + side * bounds.size.x * 0.4, bounds.end.y + 0.006, bounds.get_center().z), Vector3(0.04, 0.012, bounds.size.z - 0.08), colour.lightened(0.3)) # Keep decorative stitches on the mattress footprint.

static func _linens(geometry: InteriorGeometry, bounds: AABB, colour: Color) -> void: # Stack folded textiles on an existing wardrobe.
    for index: int in range(2): geometry.box("Folded Linen", Vector3(bounds.get_center().x, bounds.end.y + 0.04 + float(index) * 0.07, bounds.get_center().z), Vector3(bounds.size.x * 0.65, 0.065, bounds.size.z * 0.65), colour.lightened(float(index) * 0.2)) # Retain headroom and the existing cabinet footprint.

static func _library(geometry: InteriorGeometry, bounds: AABB, colour: Color) -> void: # Dress the tower library's top with research materials.
    geometry.box("Library Folio", Vector3(bounds.get_center().x, bounds.end.y + 0.035, bounds.get_center().z - 0.32), Vector3(bounds.size.x * 0.7, 0.06, 0.36), colour) # Add a large bound reference above existing spellbooks.
    for index: int in range(2): geometry.box("Library Scroll Case", Vector3(bounds.get_center().x, bounds.end.y + 0.055, bounds.get_center().z + 0.12 + float(index) * 0.23), Vector3(bounds.size.x * 0.6, 0.1, 0.13), Color("bfa678")) # Give tower research rooms visible parchment storage.

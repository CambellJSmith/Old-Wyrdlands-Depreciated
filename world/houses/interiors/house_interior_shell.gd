extends RefCounted # Build connected room volumes, storeys, windows and structural finishes.
class_name HouseInteriorShell # Keep circulation-aware architecture separate from furnishings.
static var _glass: StandardMaterial3D # Share native translucent window shading.

static func build(geometry: InteriorGeometry, plan: Dictionary) -> void: # Compose the full exterior footprint as connected interior rooms.
    var modules: Array[Dictionary] = plan.modules # Read the exact generated room modules.
    var layout: int = int(plan.parameters.get("layout", HouseRecipe.Layout.COTTAGE)) # Resolve the authored house type.
    var height: float = float(plan.height) # Match actual recipe storey spacing.
    for index: int in range(modules.size()): # Build the main house and each actual exterior wing.
        var module: Dictionary = modules[index] # Read this room volume.
        for level: int in range(int(module.floors)): # Build usable floors instead of a single tall hollow box.
            var rect: Rect2 = HouseInteriorPlan.floor_rect(module, level, layout) # Match jettied upper floor projections.
            var y: float = float(level) * height # Place this story in room-local coordinates.
            var cuts: Array[Rect2] = [] # Remove stair openings and overlapping floor strips.
            if level > 0: cuts.append(plan.stairs) # Leave the complete stairwell open above the ground floor.
            for previous: int in range(index): # Avoid duplicate slabs where generated wings overlap the main house.
                if int(modules[previous].floors) > level: cuts.append(HouseInteriorPlan.floor_rect(modules[previous], level, layout)) # Keep each connected floor region physically unique.
            _floor(geometry, rect, y, cuts) # Build planked floor pieces around the real circulation openings.
            _walls(geometry, plan, index, level, rect, y) # Remove internal shared walls while retaining the outer envelope.
            if bool(module.get("main", false)) or level == 0: _light(geometry, rect.get_center(), y, height, rect.size) # Bound lighting to main storeys and ground-floor wings.
            for x: float in [rect.position.x + rect.size.x * 0.25, rect.position.x + rect.size.x * 0.75]: # Add visible timber beams beneath the ceiling.
                var beam: Rect2 = Rect2(Vector2(x - 0.065, rect.position.y), Vector2(0.13, rect.size.y)) # Resolve the timber course as a horizontal strip.
                var beam_pieces: Array[Rect2] = [beam] # Retain typed timber strips on unobstructed ceilings.
                if bool(module.get("main", false)) and level + 1 < int(module.floors): beam_pieces = HouseInteriorPlan.subtract(beam, plan.stairs) # Keep lower ceiling beams outside the real stair opening.
                for piece: Rect2 in beam_pieces: geometry.box("Ceiling Beam", Vector3(piece.get_center().x, y + height - 0.18, piece.get_center().y), Vector3(piece.size.x, 0.18, piece.size.y), Color("503c2e")) # Preserve visible rafters without clipping stair circulation.
        var roof_level: int = int(module.floors) # Resolve the final ceiling plane for this room volume.
        var top_rect: Rect2 = HouseInteriorPlan.floor_rect(module, roof_level - 1, layout) # Use the uppermost room footprint.
        var ceiling_cuts: Array[Rect2] = [] # Remove ceiling overlap beneath taller connected rooms.
        for other: int in range(modules.size()): # Keep annex ceilings clear of the main house's upper floor.
            if other != index and int(modules[other].floors) > roof_level: ceiling_cuts.append(HouseInteriorPlan.floor_rect(modules[other], roof_level, layout)) # Avoid duplicate intersecting ceiling slabs.
        _slabs(geometry, top_rect, float(roof_level) * height, ceiling_cuts, Color("6f5940"), "Ceiling") # Close each room at its actual storey height.
    var main: Dictionary = modules[0] # Retain the entrance-bearing room.
    var door: Vector3 = Vector3(0.0, 1.08, -float(main.depth) * 0.5 + 0.11) # Face the closed exit door into the main entrance space.
    geometry.box("Exit Door", door, Vector3(1.2, 2.12, 0.09), Color("795735")) # Distinguish the usable exit from surrounding walls.
    geometry.box("Door Handle", door + Vector3(0.38, -0.02, 0.07), Vector3(0.08, 0.13, 0.08), Color("b69753")) # Mark the door's interaction side.
    var label: Label3D = Label3D.new() # Provide a native spatial exit marker without a screen overlay.
    label.name = "Exit Marker" # Keep the generated interaction anchor inspectable.
    label.text = "Exit" # Identify the door independently from keyboard rebinding.
    label.position = door + Vector3(0.0, 0.6, 0.065) # Place the marker above eye level on the door face.
    label.pixel_size = 0.003 # Keep lettering proportional to the doorway.
    label.font_size = 32 # Retain legible spatial text.
    label.no_depth_test = false # Let real walls and furnishings occlude the marker.
    geometry.add_component(label) # Tie the marker to the interior lifecycle.

static func _pieces(rect: Rect2, cuts: Array[Rect2]) -> Array[Rect2]: # Resolve floor pieces around all requested openings.
    var pieces: Array[Rect2] = [rect] # Begin with the full requested floor.
    for cut: Rect2 in cuts: # Apply bounded stair and annex overlap cuts.
        var next: Array[Rect2] = [] # Retain disjoint floor pieces after this cut.
        for piece: Rect2 in pieces: next.append_array(HouseInteriorPlan.subtract(piece, cut)) # Keep subdivisions nonoverlapping.
        pieces = next # Continue from the reduced room area.
    return pieces # Return the final physical floor regions.

static func _slabs(geometry: InteriorGeometry, rect: Rect2, y: float, cuts: Array[Rect2], colour: Color, title: String) -> void: # Build solid slabs without closing circulation openings.
    for piece: Rect2 in _pieces(rect, cuts): # Build only real remaining floor or ceiling regions.
        geometry.box(title, Vector3(piece.get_center().x, y, piece.get_center().y), Vector3(piece.size.x, 0.16, piece.size.y), colour, true) # Give each visible slab matching native collision.

static func _floor(geometry: InteriorGeometry, rect: Rect2, y: float, cuts: Array[Rect2]) -> void: # Add readable plank courses to physically accurate floor slabs.
    _slabs(geometry, rect, y, cuts, Color("745b42"), "Floor") # Keep the walkable surface continuous around openings.
    for piece: Rect2 in _pieces(rect, cuts): # Align visual boards with each retained slab.
        var count: int = maxi(1, ceili(piece.size.x / 0.55)) # Keep floor detail bounded by room width.
        for index: int in range(count): # Lay wide boards rather than many tiny floor tiles.
            var board_width: float = piece.size.x / float(count) # Fit the boards exactly inside the slab.
            geometry.box("Floorboard", Vector3(piece.position.x + (float(index) + 0.5) * board_width, y + 0.085, piece.get_center().y), Vector3(maxf(0.005, board_width - 0.012), 0.012, piece.size.y), Color("967650") if index % 3 == 0 else Color("826546")) # Add visible grain courses without separate draw calls or collision seams.

static func _walls(geometry: InteriorGeometry, plan: Dictionary, module_index: int, level: int, rect: Rect2, y: float) -> void: # Build outer walls while keeping overlapping annex connections open.
    var modules: Array[Dictionary] = plan.modules # Inspect neighboring room volumes at this storey.
    var layout: int = int(plan.parameters.get("layout", HouseRecipe.Layout.COTTAGE)) # Resolve upper floor footprint rules.
    var wall: int = int(plan.parameters.get("wall", HouseRecipe.WallStyle.STONE)) # Resolve the house's exterior construction style.
    var colour: Color = Color("bda98a") if wall == HouseRecipe.WallStyle.TIMBER_FRAME else Color("aa755c") if wall == HouseRecipe.WallStyle.BRICK else Color("927251") if wall == HouseRecipe.WallStyle.WOOD else Color("8b8d83") # Carry exterior materials into the room palette.
    for side: int in range(4): # Inspect both horizontal and vertical room boundaries.
        var along_x: bool = side < 2 # Identify which axis runs along this wall.
        var edge: float = rect.position.y if side == 0 else rect.end.y if side == 1 else rect.position.x if side == 2 else rect.end.x # Resolve the boundary coordinate.
        var intervals: Array[Vector2] = [Vector2(rect.position.x, rect.end.x) if along_x else Vector2(rect.position.y, rect.end.y)] # Begin with the complete room edge.
        for other: int in range(modules.size()): # Remove walls where another generated room overlaps this boundary.
            if other == module_index or int(modules[other].floors) <= level: continue # Ignore this room and absent upper annex storeys.
            var neighbor: Rect2 = HouseInteriorPlan.floor_rect(modules[other], level, layout) # Read the adjacent room footprint.
            var low: float = neighbor.position.y if along_x else neighbor.position.x # Resolve its extent across this wall.
            var high: float = neighbor.end.y if along_x else neighbor.end.x # Resolve its opposite extent.
            if edge <= low or edge >= high: continue # Preserve walls outside the neighboring room's overlap.
            var cut: Vector2 = Vector2(neighbor.position.x, neighbor.end.x) if along_x else Vector2(neighbor.position.y, neighbor.end.y) # Identify the connected span along this wall.
            var next: Array[Vector2] = [] # Retain unconnected wall intervals.
            for interval: Vector2 in intervals: # Split the boundary around this room connection.
                if cut.y <= interval.x or cut.x >= interval.y: next.append(interval) # Retain untouched wall segments.
                else: # Remove only the actual overlapping connection.
                    if cut.x > interval.x: next.append(Vector2(interval.x, cut.x)) # Retain the edge before the opening.
                    if cut.y < interval.y: next.append(Vector2(cut.y, interval.y)) # Retain the edge after the opening.
            intervals = next # Continue from the connected room boundary.
        for interval: Vector2 in intervals: # Build each remaining outer wall section.
            var length: float = interval.y - interval.x # Measure the actual retained span.
            var centre: Vector3 = Vector3((interval.x + interval.y) * 0.5, y, edge) if along_x else Vector3(edge, y, (interval.x + interval.y) * 0.5) # Place the wall in room coordinates.
            var front_door: bool = module_index == 0 and level == 0 and side == 0 and interval.x <= 0.0 and interval.y >= 0.0 # Keep the entrance wall's closed door visually unambiguous.
            _wall_span(geometry, centre, length, float(plan.height), along_x, colour, length > 2.5 and not front_door) # Add true window apertures only on suitable outer spans.

static func _wall_box(geometry: InteriorGeometry, title: String, centre: Vector3, length: float, height: float, along_x: bool, colour: Color, solid: bool = true) -> void: # Convert a wall-aligned panel into native room geometry.
    geometry.box(title, centre, Vector3(length, height, 0.18) if along_x else Vector3(0.18, height, length), colour, solid) # Keep visible and physical wall dimensions aligned.

static func _wall_span(geometry: InteriorGeometry, centre: Vector3, length: float, height: float, along_x: bool, colour: Color, window: bool) -> void: # Build a closed wall or a glazed opening with timber trim.
    if not window: # Keep short connection edges and the exit wall solid.
        _wall_box(geometry, "Wall", centre + Vector3.UP * height * 0.5, length, height, along_x, colour) # Close the full span with matching collision.
        return # Skip window geometry on this wall.
    var sill: float = 1.05 # Keep window bottoms above ordinary furniture.
    var top: float = 2.0 # Keep glazing below normal room head beams.
    var opening: float = minf(1.3, length - 1.0) # Leave enough masonry beside each window.
    _wall_box(geometry, "Window Wall Base", centre + Vector3.UP * sill * 0.5, length, sill, along_x, colour) # Build the wall below the opening.
    _wall_box(geometry, "Window Wall Header", centre + Vector3.UP * (height + top) * 0.5, length, height - top, along_x, colour) # Build the wall above the opening.
    for sign_value: float in [-1.0, 1.0]: # Keep the outer wall connected beside both window jambs.
        var offset: Vector3 = Vector3.RIGHT if along_x else Vector3.BACK # Resolve the axis along the wall.
        _wall_box(geometry, "Window Jamb", centre + offset * sign_value * (length + opening) * 0.25 + Vector3.UP * (sill + top) * 0.5, (length - opening) * 0.5, top - sill, along_x, colour) # Close both sides of the actual aperture.
        _wall_box(geometry, "Window Frame", centre + offset * sign_value * opening * 0.5 + Vector3.UP * (sill + top) * 0.5, 0.07, top - sill + 0.14, along_x, Color("49372c"), false) # Add clear vertical timber framing.
    for frame_y: float in [sill, (sill + top) * 0.5, top]: # Add sill, crossbar and lintel details.
        _wall_box(geometry, "Window Frame", centre + Vector3.UP * frame_y, opening + 0.14, 0.065, along_x, Color("49372c"), false) # Keep window framing in the static draw batch.
    var size: Vector3 = Vector3(opening, top - sill, 0.025) if along_x else Vector3(0.025, top - sill, opening) # Fit glazing exactly into the wall opening.
    var pane: MeshInstance3D = MeshInstance3D.new() # Keep translucent glass outside the opaque mesh batch.
    var mesh: BoxMesh = BoxMesh.new() # Use a bounded native pane primitive.
    mesh.size = size # Match the glazed aperture.
    pane.name = "Window Glass" # Identify the room's real window component.
    pane.mesh = mesh # Retain native glazing geometry.
    if _glass == null: # Share one translucent material across all windows.
        _glass = StandardMaterial3D.new() # Use native alpha shading for clear room windows.
        _glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA # Let daylight and sky show through the actual apertures.
        _glass.albedo_color = Color(0.5, 0.72, 0.8, 0.25) # Tint glazing gently without painting over the view.
        _glass.roughness = 0.3 # Give glass a distinct material response.
    pane.material_override = _glass # Reuse the shared translucent surface.
    pane.position = centre + Vector3.UP * (sill + top) * 0.5 # Align the pane with the real opening.
    geometry.add_component(pane) # Tie glazing to room ownership.
    geometry.collider_box("Window Barrier", pane.position, size) # Prevent jumping out through glazing into the isolated interior space.

static func _light(geometry: InteriorGeometry, point: Vector2, y: float, height: float, size: Vector2) -> void: # Keep interiors readable independently from outdoor night lighting.
    var light: OmniLight3D = OmniLight3D.new() # Compose bounded native room lighting.
    light.name = "Room Lantern Light" # Identify the lighting purpose clearly.
    light.position = Vector3(point.x, y + height - 0.55, point.y) # Place illumination above the walking space.
    light.light_color = Color("ffe1b0") # Give ordinary rooms a warm domestic tone.
    light.light_energy = 0.65 # Keep surfaces readable without flattening their palette.
    light.omni_range = maxf(size.x, size.y) * 1.2 # Cover the room's actual dimensions.
    light.shadow_enabled = false # Bound interior lighting cost without dynamic shadow maps.
    geometry.add_component(light) # Retire lights with the disposable room scene.
    geometry.box("Hanging Lantern", light.position, Vector3(0.18, 0.25, 0.18), Color("d8ba79")) # Give the light a visible fixture instead of an unexplained glow.

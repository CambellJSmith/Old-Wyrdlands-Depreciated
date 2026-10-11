extends RefCounted # Resolve deterministic room volumes and walkable circulation independently from mesh construction.
class_name HouseInteriorPlan # Share exact exterior modules between shells, stairs and furnishings.

static func create(parameters: Dictionary) -> Dictionary: # Prepare a detached interior plan from generated building metadata.
    var modules: Array[Dictionary] = [] # Retain strongly typed room volumes without mutating exterior metadata.
    for source: Dictionary in parameters.get("modules", []): modules.append(source.duplicate()) # Preserve actual generated annex dimensions and offsets.
    if modules.is_empty(): # Keep older generated buildings and direct callers compatible.
        modules.append({"position": Vector3.ZERO, "width": maxf(4.0, float(parameters.get("width", 8.0))), "depth": maxf(4.0, float(parameters.get("depth", 8.0))), "floors": clampi(int(parameters.get("floors", 1)), 1, 3), "main": true}) # Supply the original main module when exterior metadata predates detailed interiors.
    var main: Dictionary = modules[0] # Retain the central module that owns entrance and stairs.
    var height: float = clampf(float(parameters.get("floor_height", 3.0)), 2.55, minf(4.4, (float(main.depth) - 2.15) * 1.64)) # Keep storeys consistent with authored recipes and player headroom.
    var width: float = float(main.width) # Read the validated main shaft width.
    var depth: float = float(main.depth) # Read the validated main room depth.
    var stair_width: float = 1.92 # Fit two capsule-width flights into compact validated house plots.
    var run: float = minf(depth - 2.15, maxf(1.65, height * 0.5 / 0.82)) # Keep each half-flight within the room and below the player's climb angle.
    var stair_x: float = -0.96 if int(parameters.get("layout", 0)) == HouseRecipe.Layout.CROSS else -width * 0.5 + 0.12 # Keep both cross-house side connections outside the central stairwell.
    var stairs: Rect2 = Rect2(Vector2(stair_x, -depth * 0.5 + 1.10), Vector2(stair_width, run + 0.85)) # Reserve stair flights and their turning landing.
    var corridor: float = maxf(0.0, stairs.end.x + 0.54) if int(main.floors) > 1 else 0.0 # Keep the main walking aisle clear of upper floor openings and furniture.
    return {"parameters": parameters.duplicate(), "modules": modules, "height": height, "stairs": stairs, "run": run, "corridor": corridor, "spawn": Vector3(corridor, 0.16, -depth * 0.5 + 1.05), "exit": Vector3(0.0, 0.9, -depth * 0.5 + 0.25)} # Retain circulation and interaction anchors with the room plan.

static func floor_rect(module: Dictionary, level: int, layout: int) -> Rect2: # Match generated main and annex footprints at every storey.
    var width: float = float(module.width) # Read the exact exterior module width.
    var depth: float = float(module.depth) # Read the exact exterior module depth.
    if bool(module.get("main", false)) and layout == HouseRecipe.Layout.JETTIED and level > 0: # Match projecting upper storeys on timber town houses.
        width += 0.7 # Preserve the exterior's horizontal upper-storey projection.
        depth += 0.49 # Preserve the exterior's depth projection.
    var position: Vector3 = module.position # Read the module's building-local offset.
    return Rect2(Vector2(position.x - width * 0.5, position.z - depth * 0.5), Vector2(width, depth)) # Return the exact horizontal room volume.

static func subtract(rect: Rect2, cut: Rect2) -> Array[Rect2]: # Split a floor around an opening or overlapping annex.
    var result: Array[Rect2] = [] # Return bounded rectangular floor pieces.
    if not rect.intersects(cut): # Preserve untouched floor regions.
        result.append(rect) # Retain the whole floor when no opening overlaps it.
        return result # Avoid unnecessary splitting.
    var intersection: Rect2 = rect.intersection(cut) # Restrict the opening to the actual room volume.
    for piece: Rect2 in [Rect2(rect.position, Vector2(intersection.position.x - rect.position.x, rect.size.y)), Rect2(Vector2(intersection.end.x, rect.position.y), Vector2(rect.end.x - intersection.end.x, rect.size.y)), Rect2(Vector2(intersection.position.x, rect.position.y), Vector2(intersection.size.x, intersection.position.y - rect.position.y)), Rect2(Vector2(intersection.position.x, intersection.end.y), Vector2(intersection.size.x, rect.end.y - intersection.end.y))]: # Partition the remaining area without overlapping slabs.
        if piece.size.x > 0.005 and piece.size.y > 0.005: result.append(piece) # Skip degenerate floor strips.
    return result # Keep stair openings and annex seams physically clear.

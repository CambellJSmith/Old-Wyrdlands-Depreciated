extends RefCounted # Turn actual furniture bounds into body-clear resident activity anchors.
class_name HouseholdFurnitureActivities # Keep furniture use locations tied to the generated room rather than guessed coordinates.

static func create(room: Node3D, navigation: HouseholdInteriorNavigation) -> Array[Dictionary]: # Describe accessible beds, seats and working furniture.
    var result: Array[Dictionary] = [] # Retain only reachable usable furniture.
    var plan: Dictionary = room.get_meta("interior_plan") # Resolve real storey heights.
    for feature: Dictionary in room.get_meta("interior_features"): # Read the actual composed physical furniture.
        var kind: String = _kind(String(feature.name)) # Resolve this furniture's household use.
        if kind.is_empty(): continue # Ignore architecture, textiles and duplicate surface details.
        var bounds: AABB = feature.bounds # Read this furniture's true footprint.
        var level: int = floori((bounds.position.y + 0.05) / float(plan.height)) # Resolve the furniture's real storey.
        var y: float = float(level) * float(plan.height) + 0.08 # Align approach points with the physical floor.
        var centre: Vector3 = bounds.get_center() # Read the furniture centre once.
        var candidates: Array[Vector3] = [Vector3(bounds.position.x - 0.4, y, centre.z), Vector3(bounds.end.x + 0.4, y, centre.z), Vector3(centre.x, y, bounds.position.z - 0.4), Vector3(centre.x, y, bounds.end.z + 0.4)] # Try each side without occupying furniture collision.
        var approach: Vector3 = Vector3(INF, INF, INF) # Track the closest reachable floor anchor.
        var best: float = INF # Prefer short actual approaches to furniture.
        for candidate: Vector3 in candidates: # Inspect a bounded set of possible use sides.
            var point: Vector3 = navigation.nearest(candidate, 0.6) # Require nearby actual walking clearance.
            if not point.is_finite() or absf(point.y - y) > 0.12: continue # Keep activity anchors on the furniture's own storey.
            var path: PackedVector3Array = navigation.path(plan.spawn, point) # Require a connected route from the home entrance.
            if path.is_empty(): continue # Leave inaccessible furnishings decorative rather than teleporting an NPC to them.
            var score: float = point.distance_squared_to(candidate) # Prefer the best-fitting real approach.
            if score < best: approach = point; best = score # Retain this accessible side.
        if not approach.is_finite(): continue # Ignore furniture with no body-clear approach.
        var facing: float = atan2(centre.x - approach.x, centre.z - approach.z) # Face the furniture while cooking, reading or tidying.
        var pose: Vector3 = approach # Keep standing activities on the actual approach surface.
        if kind == "sleep": # Match the sleeping body to the bed's actual long axis.
            var horizontal: bool = bounds.size.x > bounds.size.z # Support sideways beds in shallow single-storey cross-house wings.
            facing = PI * 0.5 if horizontal else 0.0 # Face the pillow end of the generated bed.
            pose = Vector3(centre.x - 0.8 if horizontal else centre.x, bounds.end.y + 0.18, centre.z if horizontal else centre.z - 0.8) # Place the lying body's feet on the mattress instead of the walking aisle.
        elif kind in ["eat", "sit"]: # Face the actual table or sitting room after settling onto its seat.
            pose = Vector3(centre.x, y, centre.z) # Use the actual stool or bench centre after reaching its approach.
            facing = 0.0 if kind == "eat" else PI * 0.5 # Face the table behind its stool or the room beside its wall-side bench.
        result.append({"key": "%s:%d" % [kind, result.size()], "kind": kind, "approach": approach, "pose": pose, "yaw": facing, "level": level}) # Retain bounded room-local activity facts.
    for source: Dictionary in room.get_meta("household_activities", []): # Allow authored special furnishings to share the same checked navigation and reservations.
        var approach: Vector3 = navigation.nearest(source.approach, 0.6)
        if not approach.is_finite() or absf(approach.y - float(source.approach.y)) > 0.12: continue
        if navigation.path(plan.spawn, approach).is_empty(): continue
        var activity: Dictionary = source.duplicate()
        activity["approach"] = approach
        activity["level"] = floori(approach.y / float(plan.height))
        result.append(activity)
    return result # Supply deterministic accessible furniture uses.

static func _kind(title: String) -> String: # Match only canonical physical furniture owners.
    match title: # Keep surface ornaments from becoming duplicate activity slots.
        "Bed Frame": return "sleep" # Reserve real mattresses for their household's bedtime.
        "Dining Stool": return "eat" # Seat residents at their actual dining furniture.
        "Settle Bench": return "sit" # Offer a comfortable sitting-room activity.
        "Writing Desk": return "work" # Support writing, study and alchemy workbench routines.
        "Kitchen Cabinet": return "cook" # Prepare meals at the actual kitchen worktop.
        "Wardrobe": return "tidy" # Let residents organize household storage.
        "Library Cabinet": return "relax" # Read and inspect the wizard's actual library.
    return "" # Keep unrelated room features outside the activity system.

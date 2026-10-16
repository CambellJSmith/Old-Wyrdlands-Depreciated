extends RefCounted
class_name RoadBridgePath

static func points(definition: Dictionary) -> Array[Vector2]:
    var result: Array[Vector2] = []
    result.assign(definition.get("points", [definition.a, definition.b]))
    return result

static func length(path: Array[Vector2]) -> float:
    var total := 0.0
    for i in range(1, path.size()): total += path[i-1].distance_to(path[i])
    return total

static func position(path: Array[Vector2], distance: float) -> Vector2:
    for i in range(1, path.size()):
        var span := path[i-1].distance_to(path[i])
        if distance <= span: return path[i-1].lerp(path[i], clampf(distance / span, 0.0, 1.0))
        distance -= span
    return path[-1]

static func curve(a: Vector2, b: Vector2, incoming: Vector2, outgoing: Vector2, handle_scale: float = 0.35) -> Array[Vector2]:
    var span := a.distance_to(b)
    var stub := minf(4.0, span * 0.08)
    var head := a + incoming * stub
    var tail := b - outgoing * stub
    var control_a := head + incoming * span * handle_scale
    var control_b := tail - outgoing * span * handle_scale
    var path: Array[Vector2] = [a, head]
    var count := maxi(4, ceili(span / 3.0))
    for i in range(1, count):
        var t := float(i) / count
        var u := 1.0 - t
        path.append(head * u*u*u + control_a * 3*u*u*t + control_b * 3*u*t*t + tail * t*t*t)
    path.append(tail)
    path.append(b)
    return path

static func deck_height(definition: Dictionary, along: float, total: float, ground_a: float, ground_b: float) -> float:
    var ramp := minf(10.0, total * 0.3)
    var a: float = definition.get("height_a", definition.height)
    var b: float = definition.get("height_b", definition.height)
    if along < ramp: return lerpf(ground_a + 0.06, lerpf(a, b, ramp / total), along / ramp)
    if along > total - ramp: return lerpf(lerpf(a, b, 1.0 - ramp / total), ground_b + 0.06, (along - total + ramp) / ramp)
    return lerpf(a, b, along / total)

static func sections(definition: Dictionary, ground: Callable) -> Array[Dictionary]:
    var path := points(definition)
    var total := length(path)
    var distances: Array[float] = [0.0, minf(10.0, total * 0.3), total - minf(10.0, total * 0.3), total]
    var along := 0.0
    for i in range(1, path.size()):
        var span := path[i-1].distance_to(path[i])
        var count := maxi(1, ceili(span / 4.0))
        for j in range(1, count + 1): distances.append(along + span * j / count)
        along += span
    distances.sort()
    var result: Array[Dictionary] = []
    var ground_a: float = ground.call(path[0])
    var ground_b: float = ground.call(path[-1])
    var centres: Array[Vector2] = []
    var unique: Array[float] = []
    for distance in distances:
        if not unique.is_empty() and distance - unique[-1] < 0.001: continue
        unique.append(distance)
        centres.append(position(path, distance))
    for i in range(centres.size()):
        var incoming := (centres[i] - centres[maxi(0, i-1)]).normalized()
        var outgoing := (centres[mini(centres.size()-1, i+1)] - centres[i]).normalized()
        if i == 0: incoming = outgoing
        if i == centres.size()-1: outgoing = incoming
        var tangent := (incoming + outgoing).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        var miter: float = definition.width * 0.5 / maxf(0.75, tangent.dot(incoming))
        var p := centres[i]
        var h := deck_height(definition, unique[i], total, ground_a, ground_b)
        result.append({"centre": Vector3(p.x,h,p.y), "side":Vector3(normal.x,0,normal.y)*miter, "along":unique[i]})
    for i in range(1,result.size()):
        result[i]["bounds"] = Rect2(centres[i-1],Vector2.ZERO).expand(centres[i]).grow(maxf(result[i-1].side.length(),result[i].side.length())+0.001)
    return result

static func height_at(point: Vector2, sections_data: Array[Dictionary]):
    for i in range(1, sections_data.size()):
        if not sections_data[i].bounds.has_point(point): continue
        var a: Vector3 = sections_data[i-1].centre - sections_data[i-1].side
        var b: Vector3 = sections_data[i-1].centre + sections_data[i-1].side
        var c: Vector3 = sections_data[i].centre - sections_data[i].side
        var d: Vector3 = sections_data[i].centre + sections_data[i].side
        for triangle in [[a,b,c],[b,d,c]]:
            var p := Vector2(triangle[0].x,triangle[0].z)
            var q := Vector2(triangle[1].x,triangle[1].z)
            var r := Vector2(triangle[2].x,triangle[2].z)
            var area := (q-p).cross(r-p)
            if absf(area) < 0.00001: continue
            var v := (point-p).cross(r-p) / area
            var w := (q-p).cross(point-p) / area
            if v >= -0.00001 and w >= -0.00001 and v+w <= 1.00001:
                return triangle[0].y * (1.0-v-w) + triangle[1].y*v + triangle[2].y*w
    return null

static func has_segment(definition: Dictionary, a: Vector2, b: Vector2) -> bool:
    var path: Array = definition.points if definition.has("points") else [definition.a,definition.b]
    for i in range(1,path.size()):
        if path[i-1] == a and path[i] == b: return true
    return false

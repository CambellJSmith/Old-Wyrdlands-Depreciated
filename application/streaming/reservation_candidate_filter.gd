extends RefCounted
class_name ReservationCandidateFilter
# Cache a conservative superset of seeded candidate centres, never accepted plans.
var _sites: Dictionary[Vector2i, PackedVector2Array] = {}
func sites(cell: Vector2i, generate: Callable) -> PackedVector2Array:
    if not _sites.has(cell):
        CacheEviction.make_room(_sites, 256)
        _sites[cell] = generate.call(cell)
    return _sites[cell]
func touches(point: Vector2, radius: float, cell: Vector2i, generate: Callable) -> bool:
    for site: Vector2 in sites(cell, generate):
        if point.distance_squared_to(site) < radius * radius: return true
    return false
func touches_area(area: Rect2, radius: float, cell: Vector2i, generate: Callable) -> bool:
    var expanded := area.grow(radius)
    for site: Vector2 in sites(cell, generate):
        if expanded.has_point(site): return true
    return false

extends StaticBody3D # Own one solid summoned stone anchored to its selected surface.
class_name SpellBoulder # Keep growth collision and timed construct lifetime separate from mana and input.

const INITIAL_HEIGHT: float = 0.4 # Begin with a visible low stone at the chosen ground point.
const MAXIMUM_HEIGHT: float = 12.0 # Bound growth and its collision footprint in the active scene.
var _height: float = 0.0 # Retain the actual accepted visible and physical stone height.
var _lifetime: float = 0.0 # Retain the authored lifetime after growth stops.
var _shape: ConvexPolygonShape3D = ConvexPolygonShape3D.new() # Own mutable physical collision independently from shared visuals.
var _probe: ConvexPolygonShape3D = ConvexPolygonShape3D.new() # Inspect proposed growth without changing live collision first.
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new() # Reuse one bounded overlap query while this stone is growing.
@onready var _visual: MeshInstance3D = $Stone # Resolve the authored ordinary stone visual node.
@onready var _collider: CollisionShape3D = $CollisionShape3D # Resolve native physical construct ownership.
@onready var _expiry: Timer = $Expiry # Resolve one sleeping lifetime timer instead of an idle per-frame callback.

func _ready() -> void: # Compose shared appearance and private collision once.
    _visual.mesh = BoulderSpellGeometry.mesh() # Share immutable geometry between summoned stones.
    _shape.points = BoulderSpellGeometry.collision_points(INITIAL_HEIGHT) # Bind a complete valid native hull before attaching it to the physics body.
    _collider.shape = _shape # Bind only this boulder's mutable physical hull.
    _query.shape = _probe # Keep speculative growth separate from actual collision.
    _query.collision_mask = 1 | 2 | 4 # Respect world surfaces, the player and other physical actors.
    _query.exclude = [get_rid()] # Ignore only the current stone when checking its expanded volume.
    _expiry.timeout.connect(queue_free) # Remove expired geometry and collision together.

func initialize(point: Vector3, lifetime: float) -> bool: # Place a construct only when its initial complete hull is physically clear.
    if not point.is_finite() or not is_finite(lifetime) or lifetime <= 0.0: return false # Reject malformed placement before admitting a construct.
    global_position = point + Vector3.UP * 0.03 # Keep the fixed base slightly clear of the selected surface.
    _lifetime = lifetime # Retain the authored temporary construct duration.
    if not try_grow(INITIAL_HEIGHT): return false # Avoid creating stone through an actor or surrounding architecture.
    collision_layer = 1 # Admit successfully placed stone to ordinary world collision.
    add_to_group("spell_boulder") # Count only accepted constructs toward the shared scene budget.
    _expiry.start(_lifetime) # Retire an orphaned channel even if its original caster disappears.
    return true # Report an accepted visible and solid initial construct.

func get_height() -> float: # Expose actual accepted growth for resource accounting and gameplay checks.
    return _height # Keep visual and physical height mutations encapsulated.

func try_grow(amount: float) -> bool: # Accept only clear additional height while keeping the base and width fixed.
    if not is_finite(amount) or amount <= 0.0: return false # Reject invalid or empty growth without rebuilding collision.
    var target: float = minf(_height + amount, MAXIMUM_HEIGHT) # Bound the new physical extent.
    if target <= _height: return false # Stop after the supported maximum height is reached.
    var points: PackedVector3Array = BoulderSpellGeometry.collision_points(target) # Resolve the complete proposed real stone hull.
    _probe.points = points # Inspect proposed collision without expanding the existing collider.
    _query.transform = global_transform # Keep overlap queries aligned with actual scene and floating-origin coordinates.
    if not get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty(): return false # Stop growth before enclosing an actor or intersecting a ceiling or wall.
    _shape.points = points # Admit exactly the hull that passed physical clearance checks.
    _visual.scale = Vector3(1.0, target, 1.0) # Grow only height while preserving the same fixed footprint.
    _height = target # Retain the accepted shape and visual extent together.
    return true # Charge mana only for actual accepted additional stone.

func finish_growth() -> void: # Retain completed solid stone for its authored duration after the channel ends.
    if is_inside_tree() and not is_queued_for_deletion(): _expiry.start(_lifetime) # Extend useful lifetime from release without admitting idle physics callbacks.

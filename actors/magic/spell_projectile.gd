extends Node3D # Sweep travelling magic against actual world geometry and living actors.
class_name SpellProjectile # Share collision delivery between player, NPC and compatible legacy casts.
const MAX_LIFETIME: float = 3.0 # Bound projectile travel and physics work after a cast misses.
var _spell: SpellDefinition # Retain immutable authored impact rules.
var _source: WeakRef # Preserve caster identity without retaining streamed actors.
var _space: Object # Retain the originating world-space identity for travel isolation.
var _direction: Vector3 = Vector3.ZERO # Retain normalized travelling direction.
var _remaining: float = MAX_LIFETIME # Retain the disposable projectile lifetime.
var _spent: bool = false # Prevent one travelling spell from applying its impact more than once.
var _initial_overlap: bool = true # Catch launches inside blocking scenery before the first motion sweep.
@onready var _sweep: ShapeCast3D = $Sweep # Resolve the authored finite-width collision sweep.
@onready var _visual: MeshInstance3D = $Visual # Resolve the authored lightweight spell visual.

func launch_spell(source: Node3D, spell: SpellDefinition, origin: Vector3, direction: Vector3, space: Object) -> void: # Initialize a shared travelling spell after world parenting.
    _source = weakref(source) # Preserve actual attacker attribution weakly.
    _spell = spell # Retain canonical spell rules for this delivery.
    _space = space # Stop projectiles from following their caster into another world space.
    _direction = direction.normalized() # Keep travelling speed independent from aim distance.
    global_position = origin # Use actual cast coordinates within the parent's rebasing space.
    add_to_group("magic_projectile") # Include this live delivery in the shared budget.
    if source is CollisionObject3D: _sweep.add_exception(source as CollisionObject3D) # Prevent immediate collision with the caster's own body.
    var material: StandardMaterial3D = SpellVisuals.material(spell.get_colour()) # Reuse emissive materials across identical abilities.
    _visual.material_override = material # Apply authored visual identity without a dynamic light.

func _physics_process(delta: float) -> void: # Perform collision queries on the physics thread's allowed scene callback.
    if _spent or _spell == null: return # Avoid unconfigured or already consumed delivery work.
    var source: Node3D = _source.get_ref() as Node3D if _source != null else null # Resolve the actual source at the point of collision.
    var magic: MagicCaster = source.get_node_or_null("MagicCaster") as MagicCaster if is_instance_valid(source) else null # Resolve source-space changes through shared composition.
    if not is_instance_valid(source) or not source.is_inside_tree() or not source.can_process() or (magic != null and (not source.is_physics_processing() or magic.get_space() != _space)): # Reject departed casters and projectiles crossing travel boundaries.
        _expire() # End disposable delivery before it reaches unrelated scene coordinates.
        return # Avoid any target query in an invalid space.
    var elapsed: float = minf(delta, _remaining) # Never move farther than the projectile's remaining lifetime allows.
    _remaining -= elapsed # Advance disposable lifetime independently from actor animation cadence.
    if _initial_overlap: # Handle the initial overlap case that motion casts can otherwise ignore.
        _initial_overlap = false # Check launch overlap only once per projectile.
        _sweep.target_position = Vector3.ZERO # Inspect the finite-width shape at its launch position.
        _sweep.force_shapecast_update() # Query current physics geometry immediately without Area3D synchronization delays.
        if _sweep.is_colliding(): # Reject a launch inside a wall or an already touching target.
            _impact(source) # Deliver to the first actual blocking contact.
            return # Prevent a second motion impact from the same projectile.
    var motion: Vector3 = _direction * _spell.get_speed() * elapsed # Derive a full-frame travel sweep even for fast projectiles.
    _sweep.target_position = global_basis.inverse() * motion # Express the actual world motion in the authored sweep's local coordinates.
    _sweep.force_shapecast_update() # Sweep finite-width magic across the entire travelled interval.
    if _sweep.is_colliding(): # Respect walls, cover and intercepted actors.
        _impact(source) # Apply the effect to the real contact rather than the originally aimed actor.
        return # End this disposable collision delivery.
    global_position += motion # Move only after the swept path is confirmed clear.
    if _remaining <= 0.0: _expire() # Remove missed spells at their lifetime boundary.

func _impact(source: Node3D) -> void: # Resolve the closest physical blocker and apply at most one actor effect.
    var index: int = 0 # Start with the first reported collision contact.
    var distance: float = INF # Find the closest collision rather than relying on result enumeration order.
    for candidate: int in range(_sweep.get_collision_count()): # Inspect only the authored bounded contact result set.
        var candidate_distance: float = global_position.distance_squared_to(_sweep.get_collision_point(candidate)) # Measure actual contact order along this frame's sweep.
        if candidate_distance < distance: # Prefer the nearest blocker to the projectile's current position.
            distance = candidate_distance # Retain the closest contact distance.
            index = candidate # Retain the actual closest collider result.
    var position: Vector3 = _sweep.get_collision_point(index) # Preserve physical impact coordinates.
    var target: Node3D = MagicImpact.actor_from(_sweep.get_collider(index)) # Resolve a living actor only if the blocker belongs to one.
    if target == null and _spell.get_effect() == &"blast": MagicArea.burst(_spell, source, position - _direction * 0.15) # Burst on scenery from the exposed side of the actual contact surface.
    _impact_rumble(source, target, position)
    if target != null and target != source: MagicImpact.apply(_spell, target, source, position) # Attribute interception and effects to the actor actually struck.
    if get_parent() is MagicProjectileWorld: (get_parent() as MagicProjectileWorld).pulse(position, _spell.get_colour()) # Display bounded impact feedback in the same coordinate space.
    _expire() # Consume delivery even when the blocker is ordinary scenery.

func _impact_rumble(source: Node3D, target: Node3D, point: Vector3) -> void: # Only the player's own hits and nearby explosions are felt.
    var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
    if player == null: return
    var distance: float = player.global_position.distance_to(point)
    if _spell.get_effect() == &"blast":
        var reach: float = maxf(_spell.get_power() * 3.0, 14.0)
        if distance < reach:
            var near: float = 1.0 - distance / reach
            OddityHaptics.pattern([[0.4 + 0.6 * near, 0.4 + 0.6 * near, 0.14], [0.2 + 0.3 * near, 0.2 + 0.6 * near, 0.2], [0.1 * near, 0.35 * near, 0.2]])
    elif source != player: return
    elif target != null and target != player:
        var health: HealthState = MagicImpact.health_of(target)
        if health != null and not health.is_dead(): OddityHaptics.pulse(0.55, 0.2 + clampf(_spell.get_damage() / 50.0, 0.0, 0.6), 0.11)
    elif distance < 30.0:
        OddityHaptics.pulse(0.22 * (1.0 - distance / 30.0) + 0.05, 0.1 * (1.0 - distance / 30.0), 0.06)

func _expire() -> void: # End collision work immediately before deferred node removal.
    _spent = true # Make duplicate callback attempts inert.
    set_physics_process(false) # Stop further sweep work in this frame sequence.
    remove_from_group("magic_projectile") # Release the active projectile budget immediately.
    queue_free() # Remove disposable visual and collision nodes safely.

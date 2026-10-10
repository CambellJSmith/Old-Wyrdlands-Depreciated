extends RefCounted # Resolve bounded secondary spell impacts independently from individual actor effects.
class_name MagicArea # Share cover-aware area and chain delivery without creating persistent sensors.
const MAX_TARGETS: int = 12 # Bound secondary impacts for one delivered area spell.
const MAX_QUERIES: int = 24 # Bound physical cover queries even when a crowded area is fully obstructed.
const MAX_JUMPS: int = 2 # Bound additional contacts for one delivered chain spell.

static func eligible(actor: Node3D, source: Node3D) -> bool: # Reject unrelated spaces, suspended actors and corpses before collision queries.
    if not is_instance_valid(actor) or actor == source or not actor.is_visible_in_tree() or not actor.can_process(): return false # Keep the caster and unavailable actors outside secondary effects.
    var health: HealthState = MagicImpact.health_of(actor) # Resolve authoritative life state.
    if health == null or health.is_dead(): return false # Reject scenery and already dead actors.
    var target_magic: MagicCaster = actor.get_node_or_null("MagicCaster") as MagicCaster # Read the target's actual casting coordinate identity.
    var source_magic: MagicCaster = source.get_node_or_null("MagicCaster") as MagicCaster # Read the source's actual casting coordinate identity.
    return target_magic == null or source_magic == null or target_magic.get_space() == source_magic.get_space() # Keep city, cave and exterior delivery isolated.

static func visible(source: Node3D, origin: Vector3, target: Node3D, excluded: Node3D = null) -> bool: # Require an unobstructed physical path for each secondary impact.
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, target.global_position + Vector3.UP, 5) # Query actual world and actor collision at casting height.
    var exceptions: Array[RID] = [] # Retain explicit original contact and caster exclusions.
    if source is CollisionObject3D: exceptions.append((source as CollisionObject3D).get_rid()) # Avoid the caster's body blocking an outward area ray.
    if excluded is CollisionObject3D: exceptions.append((excluded as CollisionObject3D).get_rid()) # Avoid a chain's previous contacted body blocking its own outgoing jump.
    query.exclude = exceptions # Install the detached query exclusion collection.
    query.hit_from_inside = true # Detect cover containing an explosion origin rather than leaking through it.
    var contact: Dictionary = source.get_world_3d().direct_space_state.intersect_ray(query) # Perform bounded cover checks only during actual delivery.
    return contact.is_empty() or MagicImpact.actor_from(contact.collider) == target # Accept only empty paths or the intended physically contacted actor.

static func burst(spell: SpellDefinition, source: Node3D, point: Vector3, primary: Node3D = null) -> void: # Deliver a caster-safe distance-fading burst after one actual spell impact.
    if not is_instance_valid(source) or not source.is_inside_tree(): return # Reject departed sources before querying scene services.
    var radius: float = spell.get_power() # Resolve authored area reach.
    var count: int = 0 # Bound actual secondary impacts independently from nearby population size.
    var queried: int = 0 # Bound cover work separately from successful contacts.
    for actor: Node3D in NearbyActorIndex.nearby(source.get_tree(), point - Vector3.UP, radius): # Reuse the frame's spatial actor index instead of scanning every population.
        if count >= MAX_TARGETS or queried >= MAX_QUERIES: break # End delivery when its bounded impact budget is exhausted.
        if actor == primary or not eligible(actor, source): continue # Avoid duplicate direct damage and unrelated recipients.
        var distance: float = point.distance_to(actor.global_position + Vector3.UP) # Measure falloff at actual actor casting height.
        if distance > radius: continue # Reject out-of-radius candidates before any physical cover query.
        queried += 1 # Consume a cover query budget even when the actor is obstructed.
        if not visible(source, point, actor, primary): continue # Respect actual intervening scenery or actors.
        var strength: float = spell.get_damage() * (1.0 - 0.75 * distance / radius) # Fade damage with distance while retaining an edge effect.
        MagicImpact.damage(actor, source, strength, actor.global_position + Vector3.UP) # Reuse ordinary wards, resistance, offensive modifiers and attacker attribution.
        feedback(source, actor.global_position + Vector3.UP, spell.get_colour()) # Show bounded actual affected actor feedback.
        count += 1 # Consume one actual secondary impact slot.

static func chain(spell: SpellDefinition, source: Node3D, primary: Node3D) -> void: # Jump lightning to nearby visible actors without repeats or recursive propagation.
    if not is_instance_valid(source) or not is_instance_valid(primary) or not source.is_inside_tree(): return # Reject invalid propagation ownership before querying scene services.
    var struck: Array[Node3D] = [source, primary] # Exclude the caster and already contacted actor from later jumps.
    var previous: Node3D = primary # Begin propagation at the actual physically struck actor.
    var strength: float = spell.get_damage() # Retain fading contact strength independently from authored metadata.
    for jump: int in range(MAX_JUMPS): # Bound successive additional lightning contacts.
        var next: Node3D # Retain the closest eligible visible next recipient.
        var nearest: float = INF # Compare squared distances without unnecessary square roots.
        var queried: int = 0 # Bound physical query work for this actual hop.
        for candidate: Node3D in NearbyActorIndex.nearby(source.get_tree(), previous.global_position, spell.get_power()): # Reuse local indexed candidates for this hop.
            if queried >= MAX_QUERIES: break # Stop inspecting cover when this hop exhausts its bounded query budget.
            if candidate in struck or not eligible(candidate, source): continue # Prevent repeat damage, self hits and unrelated-space propagation.
            var distance: float = previous.global_position.distance_squared_to(candidate.global_position) # Measure actual next-hop proximity.
            if distance >= nearest: continue # Avoid physical queries for candidates that cannot improve the chosen contact.
            queried += 1 # Bound cover work independently from whether the candidate is visible.
            if visible(source, previous.global_position + Vector3.UP, candidate, previous): # Require a closer physically unobstructed recipient.
                next = candidate # Select this actual eligible recipient.
                nearest = distance # Retain its comparison distance.
        if next == null: break # Stop when cover or spacing prevents another hop.
        strength *= 0.7 # Fade successive lightning impacts without modifying shared spell definitions.
        MagicImpact.damage(next, source, strength, next.global_position + Vector3.UP) # Attribute actual jump damage through ordinary health protections.
        feedback(source, next.global_position + Vector3.UP, spell.get_colour()) # Mark the actual contacted recipient with bounded feedback.
        struck.append(next) # Prevent revisiting this contact later in the chain.
        previous = next # Continue from the actual last contacted actor.

static func feedback(source: Node3D, point: Vector3, colour: Color) -> void: # Reuse existing short-lived visual feedback for secondary contacts.
    var caster: MagicCaster = source.get_node_or_null("MagicCaster") as MagicCaster # Resolve actual disposable visual ownership.
    if caster != null: MagicProjectileWorld.for_caster(caster).pulse(point, colour) # Respect existing visual lifetime, space and mesh budgets.

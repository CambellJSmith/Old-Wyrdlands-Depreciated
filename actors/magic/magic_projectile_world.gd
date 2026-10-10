extends Node3D # Own disposable spell visuals within the actual casting space.
class_name MagicProjectileWorld # Bound travelling spell work and preserve floating-origin parenting.
const MAX_PROJECTILES: int = 48 # Bound active collision sweeps independently from population size.
const PROJECTILE: PackedScene = preload("res://actors/magic/spell_projectile.tscn") # Reuse authored collision and visual composition.
const PULSE: PackedScene = preload("res://actors/magic/spell_pulse.tscn") # Reuse lightweight cast and impact feedback.

static func for_caster(caster: MagicCaster) -> MagicProjectileWorld: # Resolve disposable magic ownership in the caster's current world space.
    var parent: Node3D = caster.get_projectile_parent() # Prefer isolated interiors or the floating-origin entity root.
    var world: MagicProjectileWorld = parent.get_node_or_null("MagicProjectiles") as MagicProjectileWorld # Reuse the existing active-space container.
    if world == null: # Create no projectile container until the first actual cast needs it.
        world = MagicProjectileWorld.new() # Create an actor-space-owned disposable container.
        world.name = "MagicProjectiles" # Keep world ownership discoverable for tests and lifecycle cleanup.
        parent.add_child(world) # Inherit exterior rebasing or interior suspension correctly.
    return world # Retain no global projectile pool across different scenes.

func can_spawn() -> bool: # Guard bounded collision work before mana is spent.
    return get_tree().get_nodes_in_group("magic_projectile").size() < MAX_PROJECTILES # Enforce a shared scene cap across simultaneous casting spaces.

func spawn(caster: MagicCaster, spell: SpellDefinition, origin: Vector3, direction: Vector3) -> bool: # Create one authored travelling spell after a validated cast completes.
    if not can_spawn() or not origin.is_finite() or not direction.is_finite() or direction.is_zero_approx(): return false # Reject over-budget or malformed delivery without charging resources.
    var projectile: SpellProjectile = PROJECTILE.instantiate() as SpellProjectile # Reuse authored sweep and visual nodes.
    add_child(projectile) # Parent before assigning an absolute launch position.
    projectile.launch_spell(caster.get_actor(), spell, origin, direction, caster.get_space()) # Preserve source identity and current-space lifetime.
    return true # Report accepted delivery before the caster spends its mana.

func pulse(point: Vector3, colour: Color) -> void: # Provide lightweight feedback without dynamic lights or persistent particles.
    if get_child_count() >= MAX_PROJECTILES * 2: return # Bound optional visual feedback during large fights.
    var pulse: SpellPulse = PULSE.instantiate() as SpellPulse # Reuse authored low-poly feedback geometry.
    add_child(pulse) # Keep feedback in the same lifecycle and coordinate space as its impact.
    pulse.show_at(point, colour) # Initialize a short-lived emissive pulse.

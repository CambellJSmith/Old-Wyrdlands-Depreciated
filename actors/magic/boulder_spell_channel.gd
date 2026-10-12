extends RefCounted # Hold one aimed construct without producing repeated rocks while attack remains pressed.
class_name BoulderSpellChannel # Keep surface targeting and sustained growth separate from shared caster resources.

const SCENE: PackedScene = preload("res://actors/magic/spell_boulder.tscn") # Reuse native scene-authored construct composition.
const RANGE: float = 40.0 # Bound surface targeting to visible local collision.
const MANA_PER_SECOND: float = 8.0 # Charge sustained growth through the caster's authoritative resource pool.
const MAXIMUM_BOULDERS: int = 12 # Bound retained solid constructs across all active spaces.
var _boulder: SpellBoulder # Retain only the one construct admitted by this cast.
var _spell: SpellDefinition # Retain the authored growth and lifetime rules while channeling.
var _space: WeakRef # Reject channel growth after its actual coordinate space changes or expires.

func is_active() -> bool: # Expose logical channel ownership even if a construct was independently removed.
    return _spell != null # Require explicit channel completion before another cast starts.

func get_spell() -> SpellDefinition: # Supply recovery timing to the shared caster when this channel stops.
    return _spell # Preserve authored spell ownership inside the channel.

func begin(caster: MagicCaster, spell: SpellDefinition) -> bool: # Resolve the first physical aimed surface and anchor one accepted boulder there.
    var player: FirstPersonPlayer = caster.get_actor() as FirstPersonPlayer # Use the actual player's view and body exclusion.
    if player == null or is_active() or player.get_tree().get_nodes_in_group("spell_boulder").size() >= MAXIMUM_BOULDERS: return false # Reject unsupported actors and exhausted construct budgets before spending mana.
    var camera: Camera3D = player.get_view_camera() # Resolve the authoritative pointing direction at release.
    if camera == null: return false # Require an actual gameplay view for aimed placement.
    var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z * RANGE, 1 | 2 | 4) # Respect the first surface and any intervening physical actor.
    ray.exclude = [player.get_rid()] # Keep the caster's own body out of view targeting.
    ray.hit_from_inside = true # Reject casts whose camera starts inside obstructing world geometry.
    var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(ray) # Aim against real terrain, architecture and existing stone collision.
    if hit.is_empty() or (hit.normal as Vector3).dot(Vector3.UP) < 0.7 or hit.collider is CharacterBody3D or hit.collider is RigidBody3D: return false # Require an upward-facing supported surface rather than sky, walls or another actor.
    var boulder: SpellBoulder = SCENE.instantiate() as SpellBoulder # Compose one new physical construct after validating the aimed surface.
    caster.get_projectile_parent().add_child(boulder) # Inherit the actual room lifetime or exterior floating-origin root.
    if not boulder.initialize(hit.position, spell.get_duration()): # Recheck complete initial volume before charging the successful cast.
        boulder.queue_free() # Dispose an obstructed unadmitted construct without consuming budget or mana.
        return false # Report failed physical placement.
    _boulder = boulder # Retain the original accepted rock even when the player's aim moves.
    _spell = spell # Retain canonical vertical growth speed and completion timing.
    _space = weakref(caster.get_space()) # Retain weak actual-space identity without keeping disposed rooms alive.
    return true # Admit one successful aimed channel for atomic initial mana spending.

func advance(delta: float, space: Object) -> float: # Return actual accepted growth time for precise shared mana accounting.
    if not is_active() or not is_instance_valid(_boulder) or _boulder.is_queued_for_deletion() or _space.get_ref() != space or not is_finite(delta) or delta <= 0.0: return 0.0 # Stop growth across exhausted resources, expired constructs and travel boundaries.
    var before: float = _boulder.get_height() # Retain actual prior physical growth.
    if not _boulder.try_grow(_spell.get_power() * delta): return 0.0 # Keep blocked growth from consuming any channel mana.
    return (_boulder.get_height() - before) / _spell.get_power() # Charge only actual accepted height, including the final capped fraction.

func stop() -> void: # Release channel references while keeping accepted stone available as ordinary world collision.
    if is_instance_valid(_boulder): _boulder.finish_growth() # Retain the completed rock after release, depletion or interruption.
    _boulder = null # Release disposable construct lifetime ownership.
    _spell = null # Release the active casting slot.
    _space = null # Release weak coordinate-space identity.

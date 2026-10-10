extends Node3D # Preserve the older direct projectile test API while routing delivery through the shared spell collision system.
var _projectile: SpellProjectile # Retain the disposable shared delivery rather than a separate fireball implementation.

func launch(source: Node3D, aim: Vector3, amount: float) -> void: # Adapt existing scripted projectile calls without reintroducing bespoke NPC combat casting.
    if not is_instance_valid(source) or not is_finite(amount) or amount <= 0.0: # Reject malformed compatibility delivery before creating physics work.
        queue_free() # Remove a rejected disposable compatibility wrapper.
        return # Leave target health and spell rules untouched.
    var row: Array = SpellCatalogue.ROWS[&"fire_bolt"].duplicate(true) # Detach compatibility impact metadata from immutable authored spell rules.
    row[5] = amount # Preserve the original direct-impact caller's requested damage.
    row[7] = "" # Preserve the older impact-only API without adding an unrequested lasting status.
    row[8] = 0.0 # Clear unused compatibility status potency.
    row[9] = 0.0 # Clear unused compatibility status duration.
    var spell: SpellDefinition = SpellDefinition.new(&"fire_bolt", row) # Reuse the shared impact definition contract for compatibility delivery.
    _projectile = MagicProjectileWorld.PROJECTILE.instantiate() as SpellProjectile # Reuse actual finite-width collision and caster attribution.
    add_child(_projectile) # Retain disposable delivery under the compatibility caller's existing world parent.
    var magic: MagicCaster = source.get_node_or_null("MagicCaster") as MagicCaster # Resolve actual travel-space guards when the source has shared casting composition.
    var origin: Vector3 = source.global_position + Vector3.UP * 1.2 # Preserve the existing actor-height launch convention.
    _projectile.launch_spell(source, spell, origin, aim - origin, magic.get_space() if magic != null else source.get_world_3d()) # Route old test and scripted launch calls through the common collision path.

func _physics_process(_delta: float) -> void: # Retire the compatibility wrapper with its disposable delivery.
    if is_instance_valid(_projectile) and not _projectile._spent: return # Keep ownership only while the shared projectile is still active.
    if _projectile != null: queue_free() # Remove the empty wrapper after collision or expiry.

extends SceneTree # Verify aimed held casting against real stone collision and authoritative player mana.

const PLAYER: PackedScene = preload("res://actors/player/first_person_player.tscn") # Exercise the actual composed player, equipment and spell ownership.

class Player extends FirstPersonPlayer: # Keep real player resource and input composition without unrelated terrain movement.
    func _physics_process(_delta: float) -> void: pass # Keep fixture placement stable while preserving gameplay physics admission.

class Equipment extends PlayerEquipment: # Replace only unavailable headless cursor capture in actual primary input dispatch.
    func _can_use_equipment() -> bool: return _player._gameplay_input_enabled and _player.is_physics_processing() # Retain gameplay and travel admission checks.

class Caster extends MagicCaster: # Expose controlled actual-space changes without generating a full dungeon or city.
    var fixture_space: Node3D # Retain optional disposable room ownership for travel isolation checks.
    func get_space() -> Object: return fixture_space if fixture_space != null else super.get_space() # Keep ordinary world behavior until a fixture room is active.

var _player: FirstPersonPlayer # Retain the production player actor.
var _caster: Caster # Retain the real shared preparation and channel owner.
var _equipment: PlayerEquipment # Exercise actual attack and release dispatch.
var _scene: Node3D # Own independent native collision fixtures.

func _initialize() -> void: # Begin after production class and physics initialization.
    run.call_deferred() # Compose native fixtures after the scene tree is ready.

func box(point: Vector3, size: Vector3, layer: int = 1) -> StaticBody3D: # Supply a physical support, obstruction or actor-sized test volume.
    var body: StaticBody3D = StaticBody3D.new() # Compose an actual native blocker rather than mocked query results.
    body.collision_layer = layer # Match the intended physical domain.
    body.position = point # Position this fixture in the real shared space.
    var collider: CollisionShape3D = CollisionShape3D.new() # Own the native fixture volume.
    var shape: BoxShape3D = BoxShape3D.new() # Supply inexpensive primitive physical geometry.
    shape.size = size # Match the requested obstruction or floor extent.
    collider.shape = shape # Bind the actual physics shape.
    body.add_child(collider) # Compose physical ownership before tree registration.
    _scene.add_child(body) # Register the real queryable fixture.
    return body # Expose explicit blocker lifetime to each scenario.

func step(delta: float) -> void: # Advance exact casting time while native physics owns collision registration.
    _caster._physics_process(delta) # Exercise production preparation, growth and resource charging.
    _caster.set_physics_process(false) # Keep subsequent frame waits independent from uncontrolled timer advancement.

func aim(point: Vector3, target: Vector3) -> void: # Point the actual player camera toward the selected physical surface.
    var camera: Camera3D = _player.get_view_camera() # Resolve the production first-person view.
    camera.global_position = point # Place the view independently from unrelated look input.
    camera.look_at(target) # Use actual camera orientation for surface targeting.

func press() -> void: # Begin the selected ability through the actual shared attack input handler.
    var event: InputEventAction = InputEventAction.new() # Represent a real input-map primary attack press.
    event.action = PlayerEquipment.PRIMARY_ACTION # Reuse existing mouse and controller bindings.
    event.pressed = true # Admit the held attack's initial press.
    _equipment._unhandled_input(event) # Exercise production equipment-to-caster dispatch.
    _caster.set_physics_process(false) # Keep fixture windup progression explicit.

func release() -> void: # End held input through the handler that runs before GUI consumption.
    var event: InputEventAction = InputEventAction.new() # Represent the existing attack action release.
    event.action = PlayerEquipment.PRIMARY_ACTION # Reuse the same control that started casting.
    event.pressed = false # End held growth ownership.
    _equipment._input(event) # Exercise actual release dispatch independently from UI event handling.
    _caster.set_physics_process(false) # Keep exact recovery assertions independent from later frame timing.

func rock() -> SpellBoulder: # Resolve the actual successful physical spell result.
    var stones: Array[Node] = get_nodes_in_group("spell_boulder") # Read only admitted constructs in this actual scene.
    assert(stones.size() == 1) # Require one stone throughout the same held cast.
    return stones[0] as SpellBoulder # Return the real native collision owner.

func reset() -> void: # Start independent casting scenarios without changing authored spell rules.
    _caster.fixture_space = null # Return to the original actual world frame.
    var data: Dictionary = _caster.snapshot() # Retain canonical learned identities and the active attack slot.
    data["mana"] = 100.0 # Supply finite ordinary resources for the next independent scenario.
    data["cooldown"] = 0.0 # Clear prior accepted-cast recovery between scenarios.
    data["regen_delay"] = 0.0 # Clear unrelated prior mana regeneration timing.
    data["effects"] = {} # Remove the preceding scenario's hostile interruption.
    _caster.restore(data) # Restore through the actual validated persistence path.
    _caster.set_physics_process(false) # Keep subsequent assertions temporally controlled.
    for stone: Node in get_nodes_in_group("spell_boulder"): # Retire only the preceding scenario's disposable constructs.
        stone.remove_from_group("spell_boulder") # Release budget immediately while queued disposal completes.
        stone.queue_free() # Remove native geometry and collision together.
    for frame: int in range(2): await physics_frame # Synchronize actual physical teardown before the next aimed cast.
    aim(Vector3(0.0, 2.0, 5.0), Vector3.ZERO) # Aim at clear supported ground for ordinary scenarios.

func run() -> void: # Exercise successful growth, physical denial, control ownership and disposable-space lifetime.
    _scene = Node3D.new() # Own actual support and obstruction geometry.
    root.add_child(_scene) # Admit real collision fixtures to the shared physics world.
    box(Vector3(0.0, -0.1, 0.0), Vector3(80.0, 0.2, 80.0)) # Supply a broad upward-facing physical ground surface.
    _player = PLAYER.instantiate() as FirstPersonPlayer # Compose the production player scene and resource owners.
    _player.set_script(Player) # Isolate unrelated terrain movement without replacing health or view composition.
    _player.get_node("PlayerEquipment").set_script(Equipment) # Admit primary attack under a headless display.
    _player.get_node("MagicCaster").set_script(Caster) # Permit explicit actual-space transition checks.
    _player.position = Vector3(0.0, 0.0, 6.0) # Keep the caster's body clear of the selected construct footprint.
    _scene.add_child(_player) # Initialize the authored player and all actual composed services.
    _caster = _player.get_node("MagicCaster") as Caster # Resolve authoritative mana and channel ownership.
    _equipment = _player.get_node("PlayerEquipment") as PlayerEquipment # Resolve exclusive attack selection.
    assert(_caster.learn(&"raise_boulder") and _caster.select(&"raise_boulder")) # Equip the actual canonical learned spell.
    assert(SpellCatalogue.spell_from_tome(SpellCatalogue.tome_id(&"raise_boulder")) == &"raise_boulder") # Keep the new spell available through ordinary physical tome learning.
    await reset() # Register physical ground before the first actual targeting query.
    press() # Begin a held windup through ordinary equipment input.
    release() # Release before the initial stone has been delivered.
    step(0.5) # Advance beyond the cancelled preparation.
    assert(not _caster.is_casting() and get_nodes_in_group("spell_boulder").is_empty() and _caster.get_mana() == 100.0) # Spend no mana and create no stone for an unfinished released windup.
    press() # Begin a second actual held cast.
    step(0.31) # Complete the canonical initial preparation.
    var stone: SpellBoulder = rock() # Require an admitted solid initial boulder.
    assert(_caster.is_casting() and is_equal_approx(_caster.get_mana(), 90.0)) # Spend the initial cost once while preserving held channel ownership.
    var anchor: Vector3 = stone.global_position # Retain the selected fixed physical base.
    var width: Vector2 = Vector2(stone.get_node("Stone").scale.x, stone.get_node("Stone").scale.z) # Retain the visual horizontal footprint.
    for frame: int in range(2): await physics_frame # Register the new physical hull before expanding it.
    aim(Vector3(8.0, 2.0, 5.0), Vector3(8.0, 0.0, 0.0)) # Move the view while keeping the original attack held.
    step(0.5) # Charge one finite interval of actual accepted growth.
    assert(rock() == stone and is_equal_approx(stone.get_height(), 1.15) and is_equal_approx(_caster.get_mana(), 86.0)) # Grow one anchored rock proportionally to real channel time and mana.
    assert(stone.global_position.is_equal_approx(anchor) and Vector2(stone.get_node("Stone").scale.x, stone.get_node("Stone").scale.z) == width) # Preserve base, aim target and horizontal size throughout vertical growth.
    release() # Finish growth through ordinary primary release.
    var released_height: float = stone.get_height() # Retain the completed physical extent.
    step(0.2) # Advance the released caster's normal recovery.
    assert(not _caster.is_casting() and stone.get_height() == released_height and stone.collision_layer == 1) # Keep completed solid stone after release without additional growth.
    var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(anchor + Vector3.UP * 5.0, anchor - Vector3.UP) # Probe actual accepted stone collision from above.
    for frame: int in range(2): await physics_frame # Register the final accepted shape in the native physics space.
    assert(_player.get_world_3d().direct_space_state.intersect_ray(ray).get("collider") == stone) # Require real physical collision rather than a visual-only rock.
    await reset() # Retire prior stone before testing resource exhaustion.
    press() # Begin an independently aimed construct.
    step(0.31) # Pay only its accepted initial mana cost.
    stone = rock() # Retain this actual channel's solid result.
    _player.get_node("PlayerVitals").set_mana(1.0) # Leave a final finite mana fraction during active growth.
    _caster.set_physics_process(false) # Freeze the mana-change wakeup while the fixture synchronizes native collision.
    for frame: int in range(2): await physics_frame # Register collision before the last affordable growth interval.
    step(1.0) # Request more growth than the remaining resource pool can support.
    assert(not _caster.is_casting() and _caster.get_mana() == 0.0 and is_equal_approx(stone.get_height(), 0.5875)) # Grow only the affordable final fraction and stop without negative mana.
    await reset() # Prepare independent real obstruction coverage.
    press() # Admit a new construct on clear ground.
    step(0.31) # Complete its initial accepted placement.
    stone = rock() # Retain the actual obstruction-test stone.
    var ceiling: StaticBody3D = box(stone.global_position + Vector3.UP * 0.85, Vector3(3.0, 0.1, 3.0)) # Place a real ceiling above the already accepted low stone.
    for frame: int in range(2): await physics_frame # Register actual ceiling collision before asking for growth.
    var mana: float = _caster.get_mana() # Retain the paid initial resource pool.
    step(1.0) # Attempt growth whose complete next hull would cross the physical ceiling.
    assert(not _caster.is_casting() and stone.get_height() == SpellBoulder.INITIAL_HEIGHT and _caster.get_mana() == mana) # Reject obstructed growth without clipping or charging denied expansion.
    ceiling.free() # Remove only the independent obstruction fixture.
    await reset() # Prepare unsupported aim and initial overlap cases.
    aim(Vector3(0.0, 2.0, 5.0), Vector3(0.0, 4.0, 0.0)) # Point into open sky with no physical support.
    press() # Attempt the canonical surface spell through ordinary controls.
    step(0.31) # Complete windup before validating actual aimed placement.
    assert(not _caster.is_casting() and _caster.get_mana() == 100.0 and get_nodes_in_group("spell_boulder").is_empty()) # Create no unsupported floating stone and charge no failed placement.
    await reset() # Restore clear ground and mana before physical actor clearance checks.
    var blocker: StaticBody3D = box(Vector3(0.65, 0.5, 0.0), Vector3(0.4, 1.0, 0.4), 4) # Put a real actor-domain volume beside the target point outside the view ray.
    for frame: int in range(2): await physics_frame # Register the full initial-volume obstruction.
    press() # Attempt initial placement where the rock's footprint is not clear.
    step(0.31) # Validate the complete proposed initial convex stone.
    assert(_caster.get_mana() == 100.0 and get_nodes_in_group("spell_boulder").is_empty()) # Prevent a new stone from enclosing a nearby physical actor.
    blocker.free() # Remove only the actor-domain clearance fixture.
    await reset() # Prepare actual maximum growth and long-frame resource accounting.
    press() # Begin a new held rock on a clear upward-facing surface.
    step(0.31) # Complete accepted initial placement before sustained growth.
    stone = rock() # Retain the actual height-limit result.
    for frame: int in range(2): await physics_frame # Register the initial native hull.
    step(10.0) # Request a long interval that exceeds the bounded final height.
    assert(is_equal_approx(stone.get_height(), SpellBoulder.MAXIMUM_HEIGHT)) # Stop physical expansion at the supported height limit.
    assert(is_equal_approx(_caster.get_mana(), 90.0 - (SpellBoulder.MAXIMUM_HEIGHT - SpellBoulder.INITIAL_HEIGHT) / 1.5 * BoulderSpellChannel.MANA_PER_SECOND)) # Charge accepted growth only without regenerating mana during a long channel frame.
    step(0.1) # Let the channel recognize its completed capped construct.
    assert(not _caster.is_casting()) # Release casting ownership after reaching the height limit.
    await reset() # Prepare bounded scene-budget rejection against real retained constructs.
    for index: int in range(BoulderSpellChannel.MAXIMUM_BOULDERS): # Fill the actual shared physical construct budget.
        var retained: SpellBoulder = BoulderSpellChannel.SCENE.instantiate() as SpellBoulder # Compose a real retained stone rather than overriding budget checks.
        _scene.add_child(retained) # Admit ordinary native lifetime and collision ownership.
        assert(retained.initialize(Vector3(-12.0 + float(index % 4) * 3.0, 0.0, 12.0 + float(index / 4) * 3.0), 90.0)) # Place independent clear constructs on the actual fixture floor.
    press() # Attempt ordinary held casting while the retained budget is full.
    step(0.31) # Complete windup before the shared budget admission check.
    assert(not _caster.is_casting() and _caster.get_mana() == 100.0 and get_nodes_in_group("spell_boulder").size() == BoulderSpellChannel.MAXIMUM_BOULDERS) # Reject over-budget placement without mana loss or removing existing stone.
    await reset() # Clear retained constructs before floating-origin ownership coverage.
    press() # Begin one accepted original-space rock.
    step(0.31) # Complete its fixed aimed placement.
    stone = rock() # Retain the actual construct under the actor's coordinate-space parent.
    anchor = stone.global_position # Remember its original scene position.
    var shift: Vector3 = Vector3(320.0, 0.0, -480.0) # Supply a representative exterior origin rebase.
    _scene.position = shift # Rebase the shared actor and construct parent together.
    for frame: int in range(2): await physics_frame # Register rebased native collision.
    step(0.2) # Continue growing in the same authoritative space after rebasing.
    assert(_caster.is_casting() and stone.global_position.is_equal_approx(anchor + shift) and stone.get_height() > SpellBoulder.INITIAL_HEIGHT) # Preserve fixed world-relative placement and active collision growth across origin rebasing.
    _scene.position = Vector3.ZERO # Restore the fixture coordinate frame before independent interruption checks.
    await reset() # Prepare actual equipment switching while a stone is growing.
    press() # Begin the exclusively equipped held construct.
    step(0.31) # Complete actual initial stone delivery.
    stone = rock() # Retain completed stone after replacing the active attack choice.
    assert(_caster.select(&"fire_bolt") and not _caster.is_casting()) # Release held growth when ordinary spell equipment replaces it.
    assert(stone.get_height() == SpellBoulder.INITIAL_HEIGHT and _caster.select(&"raise_boulder")) # Retain accepted stone and restore the new ability for subsequent scenarios.
    await reset() # Prepare actual window-focus ownership loss.
    press() # Begin another held construct through the same primary input.
    step(0.31) # Deliver accepted stone before focus loss.
    _caster._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT) # Exercise the production lost-focus cancellation path.
    _caster.set_physics_process(false) # Freeze recovery after the explicit interruption.
    assert(not _caster.is_casting()) # Prevent held growth from continuing after a missed release event.
    await reset() # Prepare menu interruption with an actual successful channel.
    press() # Begin one more actual held construct.
    step(0.31) # Deliver the paid initial stone.
    stone = rock() # Retain its already accepted collision after interruption.
    _player._gameplay_input_enabled = false # Let a gameplay menu take input ownership.
    step(0.2) # Revalidate actual held channel availability.
    assert(not _caster.is_casting() and stone.get_height() == SpellBoulder.INITIAL_HEIGHT) # Stop growth when a menu owns gameplay input.
    _player._gameplay_input_enabled = true # Restore ordinary gameplay before testing other interruption causes.
    await reset() # Prepare hostile silence coverage independently.
    press() # Begin a new actual held construct.
    step(0.31) # Deliver accepted initial stone before hostile interruption.
    _caster.get_effects().apply(&"silence", 1.0, 2.0, _player) # Apply the existing authoritative anti-casting effect.
    step(0.1) # Revalidate the held channel against real active statuses.
    assert(not _caster.is_casting()) # End growth when hostile silence interrupts casting.
    await reset() # Clear interruption and prepare actual coordinate-space isolation.
    press() # Begin a final ordinary world-space construct.
    step(0.31) # Retain its accepted initial boulder in the original world.
    stone = rock() # Preserve the world-space result across a simulated room transition.
    var room: Node3D = Node3D.new() # Compose a new actual disposable casting space.
    _scene.add_child(room) # Admit the room's native lifetime.
    _caster.fixture_space = room # Transfer authoritative casting ownership to the separate space.
    step(0.2) # Attempt to continue the original channel after travel.
    assert(not _caster.is_casting() and stone.get_height() == SpellBoulder.INITIAL_HEIGHT) # Keep existing stone from growing across independent scene spaces.
    _caster.fixture_space = null # Restore exterior casting before disposing the temporary room.
    room.free() # Retire the independent space fixture.
    var saved: Dictionary = _caster.snapshot() # Freeze the actual learned and equipped new ability.
    assert(MagicSave.valid(saved) and saved.equipped == "raise_boulder") # Keep channelled ability selection compatible with existing magic persistence.
    _caster.restore(saved) # Restore through the production save contract.
    assert(not _caster.is_casting() and _equipment.get_equipped_spell_id() == &"raise_boulder") # Restore learned selection without replaying a live held channel.
    stone.get_node("Expiry").start(0.01) # Accelerate only the native lifetime timer for a bounded expiration test.
    for frame: int in range(10): await physics_frame # Let actual timer callbacks retire native geometry and collision.
    assert(not is_instance_valid(stone)) # Dispose expired constructs rather than retaining unlimited physical objects.
    _scene.free() # Retire actual actor, support and fixture lifetime together.
    print("PASS aimed boulder: held growth, fixed footprint, collision, release, mana, height/budget limits, clearance, rebasing, switching, focus, menus, silence, travel, saves and expiry") # Report complete native channel and construct coverage.
    quit() # Finish the focused physical spell regression.

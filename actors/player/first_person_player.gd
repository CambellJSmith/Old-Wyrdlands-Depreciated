extends CharacterBody3D
class_name FirstPersonPlayer

const PLAYER_HAPTICS: GDScript = preload("res://actors/player/player_haptics.gd")
const WALK_SPEED: float = 7.5
const SPRINT_SPEED: float = 12.0
const GROUND_ACCELERATION: float = 38.0
const AIR_ACCELERATION: float = 11.0
const JUMP_VELOCITY: float = 7.0
const JUMP_STAMINA_COST: float = 12.0
const CLIMB_SPEED: float = 4.2
const CLIMB_LATERAL_SPEED: float = 3.8
const CLIMB_CONTACT_SPEED: float = 1.6
const CLIMB_STAMINA_DRAIN_PER_SECOND: float = 24.0
const CLIMB_ATTACH_INPUT_DOT: float = 0.12
const SWIM_SPEED: float = 6.5
const SWIM_SPRINT_SPEED: float = 10.5
const SWIM_VERTICAL_SPEED: float = 6.0
const SWIM_ACCELERATION: float = 16.0
const SWIM_BODY_SAMPLE_HEIGHT: float = 0.9
const SWIM_SURFACE_ROOT_DEPTH: float = 1.48
const SWIM_BUOYANCY_RESPONSE: float = 0.65
const SPRINT_STAMINA_DRAIN_PER_SECOND: float = 18.0
const SWIM_STAMINA_DRAIN_PER_SECOND: float = 10.0
const FAST_SWIM_STAMINA_DRAIN_PER_SECOND: float = 18.0
const STAMINA_REGENERATION_PER_SECOND: float = 16.0
const STAMINA_REGENERATION_DELAY: float = 1.25
const FLY_SPEED: float = 35.0
const FLY_SPRINT_SPEED: float = 120.0
const FLY_ACCELERATION: float = 70.0
const MOUSE_LOOK_SENSITIVITY: float = 0.0025
const CONTROLLER_LOOK_SPEED: float = 2.6
const MINIMUM_PITCH: float = deg_to_rad(-89.0)
const MAXIMUM_PITCH: float = deg_to_rad(89.0)

@onready var _vitals: PlayerVitals = $PlayerVitals
@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D

@onready var stealth: PlayerStealth = get_node_or_null("Stealth") as PlayerStealth
@onready var sneaking: PlayerSneaking = get_node_or_null("Sneaking") as PlayerSneaking

func get_detection_multiplier() -> float:
    return (sneaking.detection_multiplier() if sneaking != null else 1.0) * (stealth.concealment if stealth != null and sneaking != null and sneaking.is_sneaking() else 1.0)

var _terrain: InfiniteTerrain
var _interior_water: Node3D
var water_transport: FerryCrossing
var _gravity: float = 0.0
var _pitch: float = 0.0
var _gameplay_input_enabled: bool = true
var _fly_mode_enabled: bool = false
var _swimming_enabled: bool = false
var _climbing_enabled: bool = false
var _current_water_level: float = 0.0
var _stamina_exertion_this_frame: bool = false
var _stamina_regeneration_delay_remaining: float = 0.0
var _initial_collision_layer: int = 0
var _initial_collision_mask: int = 0
var _initial_motion_mode: int = CharacterBody3D.MOTION_MODE_GROUNDED

func _ready() -> void:
    MenuSettings.load_preferences() # Loads shared look preferences once without adding editor-exposed variables.
    add_to_group("player")
    _gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
    _initial_collision_layer = collision_layer
    _initial_collision_mask = collision_mask
    _initial_motion_mode = motion_mode
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    var haptics: Node = PLAYER_HAPTICS.new() # Composes body vibration beside the other player services.
    haptics.name = "Haptics"
    add_child(haptics)

func initialize_environment(terrain: InfiniteTerrain) -> void:
    _terrain = terrain
    _interior_water = null

func initialize_interior_water(provider: Node3D) -> void:
    initialize_environment(null)
    _interior_water = provider

func get_water_sample_at(position: Vector3) -> Dictionary:
    if is_instance_valid(_interior_water): return _interior_water.get_water_sample_at(position)
    if _terrain == null: return {"present": false, "surface_height": 0.0}
    var world := _terrain.local_to_world_position(position)
    return _terrain.get_water_sample_at(Vector2(world.x, world.z))

func get_collision_shape() -> Shape3D:
    return _collision_shape.shape

func get_collision_local_transform() -> Transform3D:
    return _collision_shape.transform

func get_view_camera() -> Camera3D:
    return _camera

func is_fly_mode_enabled() -> bool:
    return _fly_mode_enabled

func is_swimming() -> bool:
    return _swimming_enabled

func is_climbing() -> bool:
    return _climbing_enabled

func set_gameplay_input_enabled(enabled: bool) -> void:
    _gameplay_input_enabled = enabled
    if not _gameplay_input_enabled:
        _climbing_enabled = false
        velocity.x = 0.0
        velocity.z = 0.0
        if _fly_mode_enabled or _swimming_enabled:
            velocity.y = 0.0
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        return
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_fly_mode_enabled(enabled: bool) -> void:
    if enabled == _fly_mode_enabled:
        return
    _fly_mode_enabled = enabled
    _climbing_enabled = false
    velocity = Vector3.ZERO
    if _fly_mode_enabled:
        _set_swimming_enabled(false)
        collision_layer = 0
        collision_mask = 0
        motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
        return
    collision_layer = _initial_collision_layer
    collision_mask = _initial_collision_mask
    motion_mode = _initial_motion_mode

func _unhandled_input(event: InputEvent) -> void:
    if not _gameplay_input_enabled or event.is_echo():
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        var mouse_motion: InputEventMouseMotion = event as InputEventMouseMotion
        _rotate_view(mouse_motion.relative * MOUSE_LOOK_SENSITIVITY)
        get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("Crouch") and sneaking != null and sneaking.available():
        sneaking.toggle()
        get_viewport().set_input_as_handled()
        return
    if event.is_action_pressed("Button_Start"):
        _toggle_mouse_capture()
        get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
    # Timing scopes are inactive until a console recording begins.
    if not RuntimeProfiler.recording:
        _profile__physics_process(delta)
        return
    var _profile_token = RuntimeProfiler.begin("player.physics")
    _profile__physics_process(delta)
    RuntimeProfiler.end(_profile_token)

func _profile__physics_process(delta: float) -> void:
    if stealth != null: stealth.tick(delta)
    _stamina_exertion_this_frame = false
    if _gameplay_input_enabled:
        _apply_controller_look(delta)
    if is_instance_valid(water_transport):
        if not water_transport.is_visible_in_tree() or not water_transport.terrain.is_visible_in_tree():
            water_transport.release(self,water_transport.side,false)
        else:
            velocity = Vector3.ZERO
            _update_stamina_regeneration(delta)
            return
    _update_water_state()
    if sneaking != null: sneaking.tick(delta)
    _update_climbing_state()

    if _fly_mode_enabled:
        _apply_fly_movement(delta)
    elif _swimming_enabled:
        _apply_swim_movement(delta)
    elif _climbing_enabled:
        if not _apply_climb_movement(delta):
            _climbing_enabled = false
            _apply_vertical_movement(delta)
            _apply_horizontal_movement(delta)
    else:
        _apply_vertical_movement(delta)
        _apply_horizontal_movement(delta)

    move_and_slide()
    _update_stamina_regeneration(delta)

func _update_water_state() -> void:
    if (_terrain == null and not is_instance_valid(_interior_water)) or _fly_mode_enabled:
        _set_swimming_enabled(false)
        return
    var player_world_position: Vector3 = global_position
    var water: Dictionary = get_water_sample_at(global_position)
    var water_exists: bool = bool(water.present) # Establishes actual water before testing body immersion.
    _current_water_level = float(water.surface_height) # Uses the actual occupied surface instead of a predicted shoreline elevation.
    var body_sample_height: float = player_world_position.y + SWIM_BODY_SAMPLE_HEIGHT
    _set_swimming_enabled(water_exists and body_sample_height < _current_water_level)

func _set_swimming_enabled(enabled: bool) -> void:
    if enabled == _swimming_enabled:
        return
    _swimming_enabled = enabled
    if _swimming_enabled:
        _climbing_enabled = false
    if _fly_mode_enabled:
        return
    motion_mode = CharacterBody3D.MOTION_MODE_FLOATING if _swimming_enabled else _initial_motion_mode
    if _swimming_enabled:
        velocity.y *= 0.35

func _update_climbing_state() -> void:
    if not _gameplay_input_enabled or _fly_mode_enabled or _swimming_enabled:
        _climbing_enabled = false
        return
    if (sneaking != null and sneaking.crouched) or not Input.is_action_pressed("Button_A") or not is_on_wall():
        _climbing_enabled = false
        return
    var wall_normal: Vector3 = get_wall_normal().normalized()
    if wall_normal.is_zero_approx():
        _climbing_enabled = false
        return
    if _climbing_enabled:
        return
    var movement_input: Vector2 = Input.get_vector("StickLeft_West", "StickLeft_East", "StickLeft_North", "StickLeft_South")
    if movement_input.is_zero_approx():
        return
    var local_direction: Vector3 = Vector3(movement_input.x, 0.0, movement_input.y)
    var world_direction: Vector3 = global_transform.basis * local_direction
    world_direction.y = 0.0
    if world_direction.is_zero_approx():
        return
    world_direction = world_direction.normalized()
    _climbing_enabled = world_direction.dot(-wall_normal) >= CLIMB_ATTACH_INPUT_DOT

func _apply_climb_movement(delta: float) -> bool:
    if not is_on_wall() or not Input.is_action_pressed("Button_A"):
        return false
    if not _consume_stamina(CLIMB_STAMINA_DRAIN_PER_SECOND, delta):
        return false

    var wall_normal: Vector3 = get_wall_normal().normalized()
    if wall_normal.is_zero_approx():
        return false
    var wall_up: Vector3 = Vector3.UP.slide(wall_normal)
    if wall_up.is_zero_approx():
        wall_up = Vector3.UP
    else:
        wall_up = wall_up.normalized()
    var wall_right: Vector3 = wall_up.cross(wall_normal).normalized()

    var movement_input: Vector2 = Input.get_vector("StickLeft_West", "StickLeft_East", "StickLeft_North", "StickLeft_South")
    var climb_velocity: Vector3 = wall_up * (-movement_input.y) * CLIMB_SPEED
    climb_velocity += wall_right * movement_input.x * CLIMB_LATERAL_SPEED
    climb_velocity += -wall_normal * CLIMB_CONTACT_SPEED
    velocity = climb_velocity
    return true

func _apply_controller_look(delta: float) -> void:
    var look_input: Vector2 = Input.get_vector("StickRight_West", "StickRight_East", "StickRight_North", "StickRight_South", MenuSettings.controller_deadzone)
    if look_input.is_zero_approx():
        return
    # A gentle response near centre makes precise aiming easier without slowing full turns.
    look_input *= look_input.length()
    _rotate_view(look_input * CONTROLLER_LOOK_SPEED * delta, MenuSettings.controller_sensitivity)

func _apply_vertical_movement(delta: float) -> void:
    if is_on_floor():
        if velocity.y < 0.0:
            velocity.y = 0.0
        if _gameplay_input_enabled and (sneaking == null or not sneaking.crouched) and Input.is_action_just_pressed("Button_A") and _consume_stamina_amount(JUMP_STAMINA_COST):
            velocity.y = JUMP_VELOCITY
            OddityHaptics.pulse(0.35, 0.2, 0.07)
            if stealth != null: stealth.emit_noise(10.0)
        return
    velocity.y -= _gravity * delta

func _apply_horizontal_movement(delta: float) -> void:
    var movement_input: Vector2 = Vector2.ZERO
    if _gameplay_input_enabled:
        movement_input = Input.get_vector("StickLeft_West", "StickLeft_East", "StickLeft_North", "StickLeft_South")
    var local_direction: Vector3 = Vector3(movement_input.x, 0.0, movement_input.y)
    var world_direction: Vector3 = global_transform.basis * local_direction
    world_direction.y = 0.0
    world_direction = world_direction.normalized() * movement_input.length()
    var movement_speed: float = WALK_SPEED
    var sprint_requested: bool = _gameplay_input_enabled and not movement_input.is_zero_approx() and Input.is_action_pressed("StickLeft_Click") and (sneaking == null or not sneaking.crouched)
    if sprint_requested and _consume_stamina(SPRINT_STAMINA_DRAIN_PER_SECOND, delta):
        movement_speed = SPRINT_SPEED
    var magic: MagicCaster = get_node_or_null("MagicCaster") as MagicCaster # Resolve actor-local movement effects without changing base movement constants.
    if magic != null: # Apply actor-local movement magic without suspending physics or gravity.
        movement_speed *= magic.get_effects().movement_multiplier() # Apply shared voluntary movement modifiers.
        if magic.get_effects().has_effect(&"root"): # Remove horizontal momentum immediately when rooted.
            velocity.x = 0.0 # Stop residual sideways motion while preserving vertical physics.
            velocity.z = 0.0 # Stop residual forward motion while preserving vertical physics.
    if sneaking != null and sneaking.crouched: movement_speed = minf(movement_speed, PlayerSneaking.SPEED)
    var target_velocity: Vector3 = world_direction * movement_speed
    var acceleration: float = GROUND_ACCELERATION if is_on_floor() else AIR_ACCELERATION
    velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
    velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

func _apply_swim_movement(delta: float) -> void:
    var movement_input: Vector2 = Vector2.ZERO
    var vertical_input: float = 0.0
    if _gameplay_input_enabled:
        movement_input = Input.get_vector("StickLeft_West", "StickLeft_East", "StickLeft_North", "StickLeft_South")
        if Input.is_action_pressed("Button_A"):
            vertical_input += 1.0
        if Input.is_action_pressed("Button_B"):
            vertical_input -= 1.0
    var player_directed_swimming: bool = not movement_input.is_zero_approx() or not is_zero_approx(vertical_input)
    var local_direction: Vector3 = Vector3(movement_input.x, 0.0, movement_input.y)
    var world_direction: Vector3 = global_transform.basis * local_direction
    world_direction.y = 0.0
    world_direction = world_direction.normalized() * movement_input.length()
    var movement_speed: float = SWIM_SPEED
    var fast_swim_requested: bool = player_directed_swimming and not movement_input.is_zero_approx() and Input.is_action_pressed("StickLeft_Click")
    var fast_swimming: bool = false
    if fast_swim_requested:
        fast_swimming = _consume_stamina(FAST_SWIM_STAMINA_DRAIN_PER_SECOND, delta)
    if fast_swimming:
        movement_speed = SWIM_SPRINT_SPEED
    elif player_directed_swimming:
        _consume_stamina(SWIM_STAMINA_DRAIN_PER_SECOND, delta)
    var magic: MagicCaster = get_node_or_null("MagicCaster") as MagicCaster # Resolve actor-local movement effects without changing base movement constants.
    if magic != null: # Apply actor-local movement magic without suspending physics or gravity.
        movement_speed *= magic.get_effects().movement_multiplier() # Apply shared voluntary movement modifiers.
        if magic.get_effects().has_effect(&"root"): # Remove horizontal momentum immediately when rooted.
            velocity.x = 0.0 # Stop residual sideways motion while preserving vertical physics.
            velocity.z = 0.0 # Stop residual forward motion while preserving vertical physics.
    var target_velocity: Vector3 = world_direction * movement_speed
    if is_zero_approx(vertical_input):
        var player_world_position: Vector3 = global_position
        var preferred_root_height: float = _current_water_level - SWIM_SURFACE_ROOT_DEPTH
        vertical_input = clampf((preferred_root_height - player_world_position.y) * SWIM_BUOYANCY_RESPONSE, -1.0, 1.0)
    target_velocity.y = vertical_input * SWIM_VERTICAL_SPEED
    velocity = velocity.move_toward(target_velocity, SWIM_ACCELERATION * delta)

func _consume_stamina(drain_per_second: float, delta: float) -> bool:
    if drain_per_second <= 0.0 or delta <= 0.0:
        return false
    _stamina_exertion_this_frame = true
    _stamina_regeneration_delay_remaining = STAMINA_REGENERATION_DELAY
    if _vitals == null or not _vitals.has_stamina():
        return false
    return _vitals.consume_stamina(drain_per_second * delta) > 0.0

func _consume_stamina_amount(amount: float) -> bool:
    if amount <= 0.0 or _vitals == null:
        return false
    if _vitals.get_stamina() + 0.0001 < amount:
        return false
    _stamina_exertion_this_frame = true
    _stamina_regeneration_delay_remaining = STAMINA_REGENERATION_DELAY
    return _vitals.consume_stamina(amount) >= amount - 0.0001

func _update_stamina_regeneration(delta: float) -> void:
    if _vitals == null or delta <= 0.0:
        return
    if _stamina_exertion_this_frame:
        return
    if _stamina_regeneration_delay_remaining > 0.0:
        _stamina_regeneration_delay_remaining = maxf(_stamina_regeneration_delay_remaining - delta, 0.0)
        return
    _vitals.restore_stamina(STAMINA_REGENERATION_PER_SECOND * delta)

func _apply_fly_movement(delta: float) -> void:
    var movement_input: Vector2 = Vector2.ZERO
    var vertical_input: float = 0.0
    if _gameplay_input_enabled:
        movement_input = Input.get_vector("StickLeft_West", "StickLeft_East", "StickLeft_North", "StickLeft_South")
        if Input.is_action_pressed("Button_A"):
            vertical_input += 1.0
        if Input.is_action_pressed("Button_B"):
            vertical_input -= 1.0
    var local_direction: Vector3 = Vector3(movement_input.x, 0.0, movement_input.y)
    var world_direction: Vector3 = global_transform.basis * local_direction
    world_direction.y = vertical_input
    world_direction = world_direction.limit_length(1.0)
    var movement_speed: float = FLY_SPEED
    if _gameplay_input_enabled and Input.is_action_pressed("StickLeft_Click"):
        movement_speed = FLY_SPRINT_SPEED
    var magic: MagicCaster = get_node_or_null("MagicCaster") as MagicCaster # Resolve actor-local movement effects without changing base movement constants.
    if magic != null: # Apply actor-local movement magic without suspending physics or gravity.
        movement_speed *= magic.get_effects().movement_multiplier() # Apply shared voluntary movement modifiers.
        if magic.get_effects().has_effect(&"root"): # Remove horizontal momentum immediately when rooted.
            velocity.x = 0.0 # Stop residual sideways motion while preserving vertical physics.
            velocity.z = 0.0 # Stop residual forward motion while preserving vertical physics.
    var target_velocity: Vector3 = world_direction * movement_speed
    velocity = velocity.move_toward(target_velocity, FLY_ACCELERATION * delta)

func _rotate_view(rotation_input: Vector2, sensitivity: float = -1.0) -> void:
    rotation_input *= MenuSettings.look_sensitivity if sensitivity < 0.0 else sensitivity # Scales both mouse and controller look through the same bounded preference.
    if MenuSettings.invert_look: rotation_input.y = -rotation_input.y # Applies the chosen vertical direction without changing horizontal look.
    rotate_y(-rotation_input.x)
    _pitch = clampf(_pitch - rotation_input.y, MINIMUM_PITCH, MAXIMUM_PITCH)
    _head.rotation.x = _pitch

func _toggle_mouse_capture() -> void:
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        return
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func get_health_state() -> HealthState: return _vitals.get_health_state()

func can_receive_radiant_encounter(terrain: InfiniteTerrain) -> bool: # Report suitable outdoor gameplay through a public player capability.
    return _terrain == terrain and _gameplay_input_enabled and is_physics_processing() and not get_health_state().is_dead() and is_on_floor() and not _swimming_enabled and not _fly_mode_enabled and not _climbing_enabled and not is_instance_valid(water_transport) # Avoid encounters during menus, loading, interiors and special movement modes.

func receive_equipment_hit(hit: EquipmentHit) -> void: # Route weapon and spell impacts through player vitals and actor-local protection.
    if hit == null: return
    var applied: float = _vitals.apply_damage(hit.damage) # Preserve shared health modifiers and ordinary regeneration delay.
    if applied > 0.0: NpcRelationships.damage_received(self,hit.source,applied)
    elif hit.damage > 0.0 and not get_health_state().is_dead() and not get_health_state().is_infinite_health_enabled(): OddityHaptics.pulse(0.7, 0.1, 0.07) # A ward soaked the blow.

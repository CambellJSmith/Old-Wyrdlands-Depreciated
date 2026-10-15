extends CanvasLayer # Displays reusable player resource bars through ordinary Godot interface nodes.
class_name PlayerStatusHud # Makes the status HUD available to typed gameplay systems without global state.

const HUD_LAYER: int = 90 # Places the player HUD above underwater effects but beneath inventory and developer console layers.
const MINIMUM_RESOURCE_MAXIMUM: float = 0.001 # Prevents invalid zero-range progress bars when future systems initialize values.

var _stealth_eye: StealthIndicator
var _awareness_timer: float = 0.0
var _sneak_label: Label
var _player: FirstPersonPlayer
var _rings: ResourceRings

var _vitals: PlayerVitals # Supplies authoritative current and maximum resource values owned by the player.
var _displayed_revision: int = -1 # Caches the last rendered vitals revision for bounded polling without signals.

func _ready() -> void: # Applies draw order and resolves the player-owned resource model from the authored game scene.
    layer = HUD_LAYER # Keeps the status bars visible above world-space and underwater rendering.
    _player = get_node_or_null("../DynamicEntities/Player") as FirstPersonPlayer
    _stealth_eye = StealthIndicator.new()
    _stealth_eye.set_anchors_preset(Control.PRESET_CENTER_TOP)
    _stealth_eye.position = Vector2(-125, 36)
    add_child(_stealth_eye)
    _sneak_label = Label.new()
    _sneak_label.position = Vector2(25, 200)
    _sneak_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_sneak_label)
    $StatusPanel.hide()
    _rings = ResourceRings.new()
    _rings.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    _rings.position = Vector2(-190.0, 20.0)
    _rings.custom_minimum_size = Vector2(170.0, 170.0)
    _rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_rings)
    var vitals_node: Node = get_node_or_null("../DynamicEntities/Player/PlayerVitals") # Finds the authoritative vitals node mounted inside the active player scene.
    if vitals_node is PlayerVitals: # Verifies the authored dependency has the expected strong type.
        initialize(vitals_node as PlayerVitals) # Connects the status bars to the same stamina maximum used by inventory capacity.

func initialize(vitals: PlayerVitals) -> void: # Connects the HUD to the player-owned resource model.
    _vitals = vitals # Stores the authoritative source shared with inventory weight capacity.
    _refresh_from_vitals() # Displays accurate values immediately after game composition initializes the HUD.

func _process(_delta: float) -> void: # Refreshes the bars only when authoritative resource values have changed.
    _awareness_timer -= _delta
    if _awareness_timer <= 0.0 and _player != null:
        _awareness_timer = 0.1
        _refresh_awareness()
    if _player != null and _player.sneaking != null:
        _sneak_label.visible = _player._gameplay_input_enabled and _player.sneaking.crouched
        _sneak_label.text = "SNEAKING · Harder to detect" if _player.sneaking.is_sneaking() else "CROUCHED · Concealment interrupted"
    if _vitals == null or _vitals.get_revision() == _displayed_revision: # Detects unavailable or unchanged player resources.
        return # Avoids redundant progress-bar assignments every frame.
    _refresh_from_vitals() # Applies the latest current and maximum health, stamina, mana, and visible XP progress.

func set_health(current_value: float, maximum_value: float) -> void: # Updates health using explicit current and maximum values for compatibility with direct callers.
    _rings.health = clampf(current_value / maxf(maximum_value, MINIMUM_RESOURCE_MAXIMUM), 0.0, 1.0)

func set_stamina(current_value: float, maximum_value: float) -> void: # Updates stamina using explicit current and maximum values for compatibility with direct callers.
    _rings.stamina = clampf(current_value / maxf(maximum_value, MINIMUM_RESOURCE_MAXIMUM), 0.0, 1.0)

func set_mana(current_value: float, maximum_value: float) -> void: # Updates mana using explicit current and maximum values for compatibility with direct callers.
    _rings.mana = clampf(current_value / maxf(maximum_value, MINIMUM_RESOURCE_MAXIMUM), 0.0, 1.0)
    _rings.queue_redraw()

func set_all_resources(health: float, health_maximum: float, stamina: float, stamina_maximum: float, mana: float, mana_maximum: float) -> void: # Updates every displayed player resource in one direct call.
    set_health(health, health_maximum) # Applies the supplied health state.
    set_stamina(stamina, stamina_maximum) # Applies the supplied stamina state.
    set_mana(mana, mana_maximum) # Applies the supplied mana state.

func _refresh_from_vitals() -> void: # Copies the complete player resource state into the authored resource rings.
    if _vitals == null: # Handles calls before game composition supplies the resource model.
        return # Leaves authored defaults visible until initialization completes.
    set_all_resources(_vitals.get_health(), _vitals.get_maximum_health(), _vitals.get_stamina(), _vitals.get_maximum_stamina(), _vitals.get_mana(), _vitals.get_maximum_mana()) # Keeps all displayed resources synchronized with player-owned values.
    _rings.experience = _vitals.get_experience_ratio() # Displays progress toward the current level while retaining surplus XP in the model.
    _rings.level_up_ready = _vitals.can_level_up() # Fill the XP indicator only when authoritative progression permits a level purchase.
    _rings.queue_redraw()
    _displayed_revision = _vitals.get_revision() # Records the rendered resource revision.

class ResourceRings extends Control:
    var health := 1.0
    var stamina := 1.0
    var mana := 1.0
    var experience: float = 0.0 # Retain normalized progress toward the next level.
    var level_up_ready: bool = false # Retain authoritative availability independently from normalized progress.
    func _draw() -> void:
        var centre := Vector2(85, 85)
        _ring(centre, 76, health, Color("d43b3b"))
        _ring(centre, 61, stamina, Color("39bd62"))
        _ring(centre, 46, mana, Color("4d8cff"))
        if level_up_ready: # Present an available level purchase as a solid indicator.
            draw_circle(centre, 34.5, Color.WHITE, true, -1.0, true) # Fill the XP footprint including the original ring outer edge.
        else: # Retain the progress ring until a level can be purchased.
            _ring(centre, 31, experience, Color("f2f2f2")) # Draw incomplete progress toward the next level.
    func _ring(centre: Vector2, radius: float, fraction: float, colour: Color) -> void:
        draw_arc(centre, radius, 0.0, TAU, 96, Color(0.06, 0.07, 0.09, 0.8), 7.0, true)
        if fraction > 0.001:
            draw_arc(centre, radius, -PI * 0.5, -PI * 0.5 + TAU * fraction, 96, colour, 7.0, true)

func _refresh_awareness() -> void:
    var level: float = 0.0
    var investigating: bool = false
    for body: Node3D in NearbyActorIndex.nearby(get_tree(), _player.global_position, 40.0):
        var combat: NpcCombat = body.get_node_or_null("Combat") as NpcCombat
        if combat == null or combat.health == null or combat.health.is_dead() or not body.is_visible_in_tree() or not body.can_process() or not combat.eligible(_player): continue
        if combat.target == _player and combat.active: level = 1.0
        elif combat.awareness.player == _player:
            level = maxf(level, combat.awareness.suspicion)
            investigating = investigating or combat.awareness.search_remaining > 0.0
    _stealth_eye.amount = level
    _stealth_eye.caption = "DETECTED" if level >= 0.99 else "SUSPICIOUS" if level > 0.05 else "SEARCHING" if investigating else "HIDDEN"
    _stealth_eye.detail = _player.stealth.concealment_label if _player.stealth != null else ""
    if _player.stealth != null and _player.stealth.ambush_notice > 0.0: _stealth_eye.detail = "SNEAK ATTACK ×2"
    _stealth_eye.visible = _player._gameplay_input_enabled and (level > 0.0 or investigating or (_player.sneaking != null and _player.sneaking.crouched))
    _stealth_eye.queue_redraw()

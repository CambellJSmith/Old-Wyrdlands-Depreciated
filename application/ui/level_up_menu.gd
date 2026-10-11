extends Control # Presents the spendable XP action and the three player stat upgrade choices inside the existing HUD layer.
class_name LevelUpMenu # Exposes the leveling interface as a reusable typed control scene.

@onready var _level_up_button: Button = $LevelUpButton # Resolves the button that becomes available when the XP bank can pay the current level cost.
@onready var _upgrade_panel: PanelContainer = $UpgradePanel # Resolves the modal stat-choice panel shown before XP is spent.
@onready var _health_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/HealthButton # Resolves the health upgrade choice.
@onready var _mana_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/ManaButton # Resolves the mana upgrade choice.
@onready var _stamina_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/StaminaButton # Resolves the stamina upgrade choice.
@onready var _cancel_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/CancelButton # Resolves the authored cancel control that remains hidden once a level-up batch is activated.

var _player: FirstPersonPlayer # Stores the player whose gameplay input is suspended while choosing upgrades.
var _vitals: PlayerLevelingVitals # Stores the authoritative banked XP and upgrade-capable resource model.
var _is_open: bool = false # Tracks whether the stat-choice panel currently owns interaction.
var _level_button_was_available: bool = false # Tracks level availability so visibility work only occurs when the state changes.

func _ready() -> void: # Resolves dependencies and connects the authored controls to leveling operations.
    process_mode = Node.PROCESS_MODE_ALWAYS # Keeps the choice controls responsive whenever gameplay input has been suspended.
    mouse_filter = Control.MOUSE_FILTER_IGNORE # Lets ordinary gameplay input pass through every empty part of the full-screen root control.
    _upgrade_panel.hide() # Starts with no modal choice until the player explicitly requests a level-up sequence.
    _level_up_button.hide() # Starts hidden until authoritative XP reports at least one affordable level.
    _cancel_button.hide() # Removes the old escape action because activating Level Up commits the player to every currently affordable level choice.
    _level_up_button.pressed.connect(_open_upgrade_panel) # Routes the spendable-XP button into the stat-choice sequence.
    _health_button.pressed.connect(_on_health_pressed) # Routes the health button into one typed upgrade transaction.
    _mana_button.pressed.connect(_on_mana_pressed) # Routes the mana button into one typed upgrade transaction.
    _stamina_button.pressed.connect(_on_stamina_pressed) # Routes the stamina button into one typed upgrade transaction.
    var player_node: Node = get_node_or_null("../../DynamicEntities/Player") # Resolves the active first-person player from the HUD's authored game composition.
    var vitals_node: Node = get_node_or_null("../../DynamicEntities/Player/PlayerVitals") # Resolves the player's upgrade-capable vitals model from the same composition.
    if player_node is FirstPersonPlayer: # Verifies the gameplay-input dependency before retaining it.
        _player = player_node as FirstPersonPlayer # Stores the typed player used to suspend movement and camera input.
    if vitals_node is PlayerLevelingVitals: # Verifies that the player scene has the leveling vitals extension installed.
        _vitals = vitals_node as PlayerLevelingVitals # Stores the typed source used for XP availability and stat mutations.
    _refresh_level_button() # Applies the correct initial visibility after runtime dependencies have been resolved.

func _process(_delta: float) -> void: # Keeps the level action synchronized with banked XP without adding per-resource signal plumbing.
    if _vitals == null: # Handles scenes where leveling vitals are unavailable or still being composed.
        return # Leaves the interface inert until a valid model exists.
    if _is_open: # Detects the modal choice sequence that must retain gameplay-input ownership.
        if _player != null: # Verifies the player reference remains valid while the menu is open.
            _player.set_gameplay_input_enabled(false) # Continually prevents movement or camera input beneath the stat-choice panel.
        return # Leaves the visible choices stable until the player selects the next required upgrade.
    var level_available: bool = _vitals.can_level_up() # Reads whether the banked XP pool can currently pay at least one level.
    if level_available != _level_button_was_available: # Detects only the transition between unavailable and available leveling states.
        _refresh_level_button() # Updates visibility without assigning the same state every frame.

func _unhandled_input(event: InputEvent) -> void: # Prevents cancel input from escaping a committed banked-level sequence.
    if not _is_open: # Ignores unrelated gameplay input while only the passive level button is displayed.
        return # Leaves ordinary player controls untouched until the choice panel is open.
    if event is InputEventKey and (event as InputEventKey).echo: # Rejects repeated keyboard echo events from held keys.
        return # Prevents repeated handling from one physical press.
    if event.is_action_pressed("ui_cancel") or event.is_action_pressed("Button_B"): # Detects attempts to back out after the player deliberately activated Level Up.
        get_viewport().set_input_as_handled() # Keeps the modal sequence active until all currently affordable levels have received a stat choice.

func _refresh_level_button() -> void: # Mirrors affordable-level availability into the explicit spend button.
    var level_available: bool = _vitals != null and _vitals.can_level_up() # Reads one authoritative availability state for this refresh.
    _level_button_was_available = level_available # Caches the represented state so polling remains bounded.
    _level_up_button.visible = level_available and not _is_open # Offers the action whenever at least one level is banked and no choice sequence is already open.

func _open_upgrade_panel() -> void: # Opens the committed stat-choice sequence without spending XP until a valid resource is chosen.
    if _is_open or _vitals == null or not _vitals.can_level_up(): # Rejects duplicate opens and stale button presses after no level remains affordable.
        return # Preserves existing interaction state when no level can currently be spent.
    _is_open = true # Records modal ownership before changing player input or visibility.
    _level_up_button.hide() # Removes the preliminary action while one or more banked levels are being processed.
    _upgrade_panel.show() # Displays the authored centered upgrade panel.
    if _player != null: # Verifies the gameplay actor exists before suspending its controls.
        _player.set_gameplay_input_enabled(false) # Stops movement and look input while the player makes each required upgrade choice.
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # Exposes the pointer for the authored UI buttons.
    _health_button.grab_focus() # Gives keyboard and controller UI navigation a deterministic starting choice.

func _on_health_pressed() -> void: # Attempts to spend one current level cost on compounded health growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.HEALTH) # Sends the typed health choice through the shared atomic upgrade path.

func _on_mana_pressed() -> void: # Attempts to spend one current level cost on compounded mana growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.MANA) # Sends the typed mana choice through the shared atomic upgrade path.

func _on_stamina_pressed() -> void: # Attempts to spend one current level cost on compounded stamina growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.STAMINA) # Sends the typed stamina choice through the shared atomic upgrade path.

func _apply_upgrade(stat: PlayerLevelingVitals.UpgradeStat) -> void: # Completes one level transaction and immediately continues if rollover XP can pay another level.
    if _vitals == null or not _vitals.try_level_up(stat): # Rejects stale or invalid transactions without closing the choice unexpectedly.
        return # Leaves the panel open when no XP was spent and no resource changed.
    if _vitals.can_level_up(): # Detects another complete scaled level still covered by the remaining banked XP.
        _health_button.grab_focus() # Starts the next required stat choice from the same deterministic focus position.
        return # Keeps gameplay suspended and the panel open until every affordable level in the activated batch has been processed.
    _finish_upgrade_sequence() # Returns to gameplay once the rollover pool can no longer pay the next scaled level cost.

func _finish_upgrade_sequence() -> void: # Releases the modal interface after every affordable banked level has received an upgrade choice.
    _is_open = false # Releases modal ownership before restoring ordinary gameplay controls.
    _upgrade_panel.hide() # Removes the stat choices from the HUD.
    if _player != null: # Verifies the gameplay actor still exists when interaction is returned.
        _player.set_gameplay_input_enabled(true) # Restores movement, camera input, and captured mouse behavior.
    _refresh_level_button() # Leaves the Level Up action hidden until enough new XP is banked to afford another level.

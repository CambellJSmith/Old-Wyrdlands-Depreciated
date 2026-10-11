extends Control # Presents the spendable XP action and the three player stat upgrade choices inside the existing HUD layer.
class_name LevelUpMenu # Exposes the leveling interface as a reusable typed control scene.

@onready var _level_up_button: Button = $LevelUpButton # Resolves the button that becomes available when the XP bar is full.
@onready var _upgrade_panel: PanelContainer = $UpgradePanel # Resolves the modal stat-choice panel shown before XP is spent.
@onready var _health_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/HealthButton # Resolves the health upgrade choice.
@onready var _mana_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/ManaButton # Resolves the mana upgrade choice.
@onready var _stamina_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/StaminaButton # Resolves the stamina upgrade choice.
@onready var _cancel_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/CancelButton # Resolves the non-spending close action.

var _player: FirstPersonPlayer # Stores the player whose gameplay input is suspended while choosing an upgrade.
var _vitals: PlayerLevelingVitals # Stores the authoritative XP and upgrade-capable resource model.
var _is_open: bool = false # Tracks whether the stat-choice panel currently owns interaction.
var _level_button_was_available: bool = false # Tracks XP availability so visibility work only occurs when the state changes.

func _ready() -> void: # Resolves dependencies and connects the authored controls to leveling operations.
    process_mode = Node.PROCESS_MODE_ALWAYS # Keeps the choice controls responsive whenever gameplay input has been suspended.
    mouse_filter = Control.MOUSE_FILTER_IGNORE # Lets ordinary gameplay input pass through every empty part of the full-screen root control.
    _upgrade_panel.hide() # Starts with no modal choice until the player explicitly requests a level.
    _level_up_button.hide() # Starts hidden until authoritative XP reports a complete bar.
    _level_up_button.pressed.connect(_open_upgrade_panel) # Routes the spendable-XP button into the stat-choice step.
    _health_button.pressed.connect(_on_health_pressed) # Routes the health button into one typed upgrade transaction.
    _mana_button.pressed.connect(_on_mana_pressed) # Routes the mana button into one typed upgrade transaction.
    _stamina_button.pressed.connect(_on_stamina_pressed) # Routes the stamina button into one typed upgrade transaction.
    _cancel_button.pressed.connect(_close_upgrade_panel) # Allows the player to defer spending a completed XP bar.
    var player_node: Node = get_node_or_null("../../DynamicEntities/Player") # Resolves the active first-person player from the HUD's authored game composition.
    var vitals_node: Node = get_node_or_null("../../DynamicEntities/Player/PlayerVitals") # Resolves the player's upgrade-capable vitals model from the same composition.
    if player_node is FirstPersonPlayer: # Verifies the gameplay-input dependency before retaining it.
        _player = player_node as FirstPersonPlayer # Stores the typed player used to suspend movement and camera input.
    if vitals_node is PlayerLevelingVitals: # Verifies that the player scene has the leveling vitals extension installed.
        _vitals = vitals_node as PlayerLevelingVitals # Stores the typed source used for XP availability and stat mutations.
    _refresh_level_button() # Applies the correct initial visibility after runtime dependencies have been resolved.

func _process(_delta: float) -> void: # Keeps the level action synchronized with XP without adding per-resource signal plumbing.
    if _vitals == null: # Handles scenes where leveling vitals are unavailable or still being composed.
        return # Leaves the interface inert until a valid model exists.
    if _is_open: # Detects the modal choice state that must retain gameplay-input ownership.
        if _player != null: # Verifies the player reference remains valid while the menu is open.
            _player.set_gameplay_input_enabled(false) # Continually prevents movement or camera input beneath the stat-choice panel.
        return # Leaves the visible choices stable until the player selects or cancels them.
    var level_available: bool = _vitals.can_level_up() # Reads whether the capped XP pool currently contains a spendable level.
    if level_available != _level_button_was_available: # Detects only the transition between incomplete and complete XP bars.
        _refresh_level_button() # Updates visibility without assigning the same state every frame.

func _unhandled_input(event: InputEvent) -> void: # Provides the standard cancel path while the level-up choice owns interaction.
    if not _is_open: # Ignores unrelated gameplay input while only the passive level button is displayed.
        return # Leaves ordinary player controls untouched until the choice panel is open.
    if event is InputEventKey and (event as InputEventKey).echo: # Rejects repeated keyboard echo events from held keys.
        return # Prevents repeated close requests from one physical press.
    if event.is_action_pressed("ui_cancel") or event.is_action_pressed("Button_B"): # Accepts standard UI cancel and the project's authored back-button action.
        _close_upgrade_panel() # Closes without consuming XP or changing any resource maximum.
        get_viewport().set_input_as_handled() # Prevents the same cancel action from reaching gameplay beneath the modal panel.

func _refresh_level_button() -> void: # Mirrors complete-XP availability into the explicit spend button.
    var level_available: bool = _vitals != null and _vitals.can_level_up() # Reads one authoritative availability state for this refresh.
    _level_button_was_available = level_available # Caches the represented state so polling remains bounded.
    _level_up_button.visible = level_available and not _is_open # Offers the action only while a full XP bar is waiting and no choice is already open.

func _open_upgrade_panel() -> void: # Opens the stat-choice step without spending XP until a valid resource is chosen.
    if _is_open or _vitals == null or not _vitals.can_level_up(): # Rejects duplicate opens and stale button presses after XP is no longer complete.
        return # Preserves existing interaction state when no level can currently be spent.
    _is_open = true # Records modal ownership before changing player input or visibility.
    _level_up_button.hide() # Removes the preliminary action while the three stat choices are being shown.
    _upgrade_panel.show() # Displays the authored centered upgrade panel.
    if _player != null: # Verifies the gameplay actor exists before suspending its controls.
        _player.set_gameplay_input_enabled(false) # Stops movement and look input while the player makes the upgrade choice.
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # Exposes the pointer for the authored UI buttons.
    _health_button.grab_focus() # Gives keyboard and controller UI navigation a deterministic starting choice.

func _close_upgrade_panel() -> void: # Leaves the stat-choice step without spending XP.
    if not _is_open: # Rejects redundant close requests while the panel is already hidden.
        return # Avoids unnecessary player-input and visibility mutations.
    _is_open = false # Releases modal ownership before restoring ordinary gameplay controls.
    _upgrade_panel.hide() # Removes the stat choices from the HUD.
    if _player != null: # Verifies the gameplay actor still exists when interaction is returned.
        _player.set_gameplay_input_enabled(true) # Restores movement, camera input, and captured mouse behavior.
    _refresh_level_button() # Reoffers the Level Up button when the full XP bar remains unspent after cancellation.

func _on_health_pressed() -> void: # Attempts to spend the completed XP bar on compounded health growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.HEALTH) # Sends the typed health choice through the shared atomic upgrade path.

func _on_mana_pressed() -> void: # Attempts to spend the completed XP bar on compounded mana growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.MANA) # Sends the typed mana choice through the shared atomic upgrade path.

func _on_stamina_pressed() -> void: # Attempts to spend the completed XP bar on compounded stamina growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.STAMINA) # Sends the typed stamina choice through the shared atomic upgrade path.

func _apply_upgrade(stat: PlayerLevelingVitals.UpgradeStat) -> void: # Completes one valid level transaction and returns control to gameplay.
    if _vitals == null or not _vitals.try_level_up(stat): # Rejects stale or invalid transactions without closing the choice unexpectedly.
        return # Leaves the panel open when no XP was spent and no resource changed.
    _is_open = false # Releases modal ownership after the authoritative upgrade succeeds.
    _upgrade_panel.hide() # Removes the choice panel immediately after one stat has been improved.
    if _player != null: # Verifies the gameplay actor still exists before returning input.
        _player.set_gameplay_input_enabled(true) # Restores ordinary gameplay controls after the completed level.
    _refresh_level_button() # Hides the Level Up action because the capped XP pool has now been consumed.

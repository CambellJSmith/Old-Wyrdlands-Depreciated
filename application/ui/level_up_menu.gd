extends Control # Presents keybind-activated stat upgrade choices inside the existing HUD layer.
class_name LevelUpMenu # Exposes the leveling interface as a reusable typed control scene.

const LEVEL_UP_ACTION: StringName = &"Button_LevelUp" # Resolve the authored keyboard and controller level purchase action.
@onready var _upgrade_panel: PanelContainer = $UpgradePanel # Resolves the modal stat-choice panel shown before XP is spent.
@onready var _health_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/HealthButton # Resolves the health upgrade choice.
@onready var _mana_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/ManaButton # Resolves the mana upgrade choice.
@onready var _stamina_button: Button = $UpgradePanel/ContentMargin/UpgradeStack/StaminaButton # Resolves the stamina upgrade choice.

var _player: FirstPersonPlayer # Stores the player whose gameplay input is suspended while choosing upgrades.
var _vitals: PlayerLevelingVitals # Stores the authoritative banked XP and upgrade-capable resource model.
var _skill_screen: SkillScreen
var _is_open: bool = false # Tracks whether the stat-choice panel currently owns interaction.

func _ready() -> void: # Resolves dependencies and connects the authored controls to leveling operations.
    process_mode = Node.PROCESS_MODE_ALWAYS # Keeps the choice controls responsive whenever gameplay input has been suspended.
    mouse_filter = Control.MOUSE_FILTER_IGNORE # Lets ordinary gameplay input pass through every empty part of the full-screen root control.
    _upgrade_panel.hide() # Starts with no modal choice until the player explicitly requests a level-up sequence.
    set_process(false) # Avoid idle level availability polling when no upgrade panel is open.
    _health_button.pressed.connect(_on_health_pressed) # Routes the health button into one typed upgrade transaction.
    _mana_button.pressed.connect(_on_mana_pressed) # Routes the mana button into one typed upgrade transaction.
    _stamina_button.pressed.connect(_on_stamina_pressed) # Routes the stamina button into one typed upgrade transaction.
    var player_node: Node = get_node_or_null("../../DynamicEntities/Player") # Resolves the active first-person player from the HUD's authored game composition.
    var vitals_node: Node = get_node_or_null("../../DynamicEntities/Player/PlayerVitals") # Resolves the player's upgrade-capable vitals model from the same composition.
    if player_node is FirstPersonPlayer: # Verifies the gameplay-input dependency before retaining it.
        _player = player_node as FirstPersonPlayer # Stores the typed player used to suspend movement and camera input.
    if vitals_node is PlayerLevelingVitals: # Verifies that the player scene has the leveling vitals extension installed.
        _vitals = vitals_node as PlayerLevelingVitals # Stores the typed source used for XP availability and stat mutations.
    _skill_screen = SkillScreen.new()
    add_child(_skill_screen)
    _skill_screen.completed.connect(_continue_upgrade_sequence)

func _process(_delta: float) -> void: # Retain gameplay input ownership only while the upgrade sequence is active.
    if _is_open and _player != null: # Keep closed leveling UI out of ordinary gameplay processing.
        _player.set_gameplay_input_enabled(false) # Prevent movement and camera input beneath stat choices.

func _unhandled_input(event: InputEvent) -> void: # Open upgrades through authored input and retain committed modal ownership.
    if event.is_echo(): return # Ignore held keyboard repeats for discrete menu activation.
    if _is_open: # Keep an activated banked-level sequence committed until its stat choices are complete.
        if event.is_action_pressed("ui_cancel") or event.is_action_pressed("Button_B") or event.is_action_pressed(LEVEL_UP_ACTION): # Ignore cancel and repeated activation while selecting upgrades.
            get_viewport().set_input_as_handled() # Prevent modal input from escaping into gameplay.
        return # Leave native focus and button activation to the authored controls.
    if event.is_action_pressed(LEVEL_UP_ACTION) and _can_open_upgrade_panel(): # Require an affordable level and actual gameplay interaction ownership.
        _open_upgrade_panel() # Show the stat choices without spending XP before a selection.
        get_viewport().set_input_as_handled() # Consume the level-up action after opening its modal interface.
    elif event.is_action_pressed(LEVEL_UP_ACTION) and _vitals != null and _player != null and _player._gameplay_input_enabled and _player.is_physics_processing():
        _is_open = true
        set_process(true)
        _player.set_gameplay_input_enabled(false)
        _skill_screen.present(_vitals)
        get_viewport().set_input_as_handled()

func _can_open_upgrade_panel() -> bool: # Share activation eligibility between authored input and direct callers.
    return not _is_open and _vitals != null and _vitals.can_level_up() and _player != null and _player._gameplay_input_enabled and _player.is_physics_processing() # Reject insufficient XP, other menus and suspended travel.

func _open_upgrade_panel() -> void: # Opens the committed stat-choice sequence without spending XP until a valid resource is chosen.
    if not _can_open_upgrade_panel(): # Require valid progression and exclusive gameplay ownership before opening.
        return # Preserves existing interaction state when no level can currently be spent.
    _is_open = true # Records modal ownership before changing player input or visibility.
    set_process(true) # Enforce input ownership only while stat choices are active.
    _refresh_upgrade_previews() # Show the actual permanent gain available before spending this level.
    _upgrade_panel.show() # Displays the authored centered upgrade panel.
    if _player != null: # Verifies the gameplay actor exists before suspending its controls.
        _player.set_gameplay_input_enabled(false) # Stops movement and look input while the player makes each required upgrade choice.
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # Exposes the pointer for the authored UI buttons.
    _health_button.grab_focus() # Gives keyboard and controller UI navigation a deterministic starting choice.

func _refresh_upgrade_previews() -> void: # Present the real compounded gain and permanent maximum for each available stat choice.
    _health_button.text = _upgrade_text("Health", PlayerLevelingVitals.UpgradeStat.HEALTH, _vitals.get_base_maximum_health() + _vitals.skill_tree.bonus("health")) # Show permanent health growth independently from temporary food bonuses.
    _mana_button.text = _upgrade_text("Mana", PlayerLevelingVitals.UpgradeStat.MANA, _vitals.get_base_maximum_mana() + _vitals.skill_tree.bonus("mana")) # Show the actual gain from the current permanent mana maximum.
    _stamina_button.text = _upgrade_text("Stamina", PlayerLevelingVitals.UpgradeStat.STAMINA, _vitals.get_base_maximum_stamina() + _vitals.skill_tree.bonus("stamina")) # Show the actual gain from the current permanent stamina maximum.

func _upgrade_text(title: String, stat: PlayerLevelingVitals.UpgradeStat, current_maximum: float) -> String: # Format an upgrade preview using authoritative leveling rules.
    var upgraded_maximum: float = _vitals.get_upgraded_maximum(stat) # Reuse the same compounded maximum that the level transaction applies.
    return "%s +%.2f (%.2f → %.2f)" % [title, upgraded_maximum - current_maximum, current_maximum, upgraded_maximum] # Display the gain and before-and-after permanent maxima using supported numeric formatting.

func _on_health_pressed() -> void: # Attempts to spend one current level cost on compounded health growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.HEALTH) # Sends the typed health choice through the shared atomic upgrade path.

func _on_mana_pressed() -> void: # Attempts to spend one current level cost on compounded mana growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.MANA) # Sends the typed mana choice through the shared atomic upgrade path.

func _on_stamina_pressed() -> void: # Attempts to spend one current level cost on compounded stamina growth.
    _apply_upgrade(PlayerLevelingVitals.UpgradeStat.STAMINA) # Sends the typed stamina choice through the shared atomic upgrade path.

func _apply_upgrade(stat: PlayerLevelingVitals.UpgradeStat) -> void: # Complete one stat choice, then hand the earned point to the constellation screen.
    if not _is_open or not _upgrade_panel.visible or _skill_screen.visible or _vitals == null or not _vitals.try_level_up(stat): # Rejects stale or invalid transactions without closing the choice unexpectedly.
        return # Leaves the panel open when no XP was spent and no resource changed.
    OddityHaptics.pattern([[0.3, 0.3, 0.1], [0.0, 0.0, 0.05], [0.6, 0.55, 0.12], [0.0, 0.0, 0.05], [0.8, 0.8, 0.25]], -1, true)
    _upgrade_panel.hide()
    _skill_screen.present(_vitals)

func _continue_upgrade_sequence() -> void:
    if _vitals.can_level_up(): # Detects another complete scaled level still covered by the remaining banked XP.
        _upgrade_panel.show()
        _refresh_upgrade_previews() # Recalculate gains from the newly upgraded permanent maxima for the next choice.
        _health_button.grab_focus() # Starts the next required stat choice from the same deterministic focus position.
        return # Keeps gameplay suspended and the panel open until every affordable level in the activated batch has been processed.
    _finish_upgrade_sequence() # Returns to gameplay once the rollover pool can no longer pay the next scaled level cost.

func _finish_upgrade_sequence() -> void: # Releases the modal interface after every affordable banked level has received an upgrade choice.
    _is_open = false # Releases modal ownership before restoring ordinary gameplay controls.
    set_process(false) # Retire modal ownership polling after the upgrade sequence completes.
    _skill_screen.hide()
    _upgrade_panel.hide() # Removes the stat choices from the HUD.
    if _player != null: # Verifies the gameplay actor still exists when interaction is returned.
        _player.set_gameplay_input_enabled(true) # Restores movement, camera input, and captured mouse behavior.

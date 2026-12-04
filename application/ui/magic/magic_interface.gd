extends CanvasLayer # Present native spell selection, learning and compact casting feedback.
class_name MagicInterface # Keep spellbook UI separate from actor magic and inventory ownership.
var _is_open: bool = false # Track exclusive spellbook input ownership.
var _elapsed: float = 0.0 # Bound compact HUD text refresh work.
var _inventory_revision: int = -1 # Rebuild rows only when owned tomes change.
var _equipment_revision: int = -1 # Track exclusive attack changes made through the separate inventory menu.
var _magic_revision: int = -1 # Rebuild rows only when learned or selected spells change.
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player" # Resolve the composed player input owner.
@onready var _caster: MagicCaster = $"../DynamicEntities/Player/MagicCaster" # Resolve authoritative casting and learned ability state.
@onready var _equipment: PlayerEquipment = $"../DynamicEntities/Player/PlayerEquipment" # Read active spell ownership from the shared attack slot.
@onready var _inventory: PlayerInventory = $"../DynamicEntities/Player/PlayerInventory" # Resolve actual physical spell tome ownership.
@onready var _shade: Control = $Shade # Resolve the scene-authored modal background.
@onready var _list: Tree = $Shade/Margin/Panel/Content/Spells # Resolve the scene-authored native spell table.
@onready var _description: Label = $Shade/Margin/Panel/Content/Description # Resolve readable selected spell details.
@onready var _learn: Button = $Shade/Margin/Panel/Content/Actions/Learn # Resolve the native owned-tome learning action.
@onready var _assign: Button = $Shade/Margin/Panel/Content/Actions/Assign # Resolve native learned-spell equipment selection.
@onready var _hud: Label = $Hud/Status # Resolve compact selected spell and status feedback.

func _ready() -> void: # Configure the authored controls and native interactions once.
    add_to_group(OddityManifest.PROMPT_GROUP) # Refreshes visible prompts when the prompt choice changes.
    refresh_prompts() # Shows the selected prompt family before first use.
    _shade.hide() # Start with ordinary gameplay and compact spell feedback.
    _list.columns = 4 # Present spell identity, delivery, cost and learned or tome status.
    for index: int in range(4): _list.set_column_title(index, ["Spell", "Type", "Mana", "Knowledge"][index]) # Label native table columns clearly.
    _list.set_column_expand(0, true) # Give spell names flexible width.
    for index: int in range(1, 4): _list.set_column_custom_minimum_width(index, 120) # Retain readable compact rule columns.
    _list.item_selected.connect(_selection_changed) # Update actual selected spell details and available actions.
    _list.item_activated.connect(_activate_selection) # Support keyboard and pointer activation through native Tree behavior.
    _learn.pressed.connect(_learn_selected) # Consume only an actual owned tome for newly acquired ability knowledge.
    _assign.pressed.connect(_assign_selected) # Replace the active attack choice with the learned ability.
    $Shade/Margin/Panel/Content/Header/Close.pressed.connect(set_open.bind(false)) # Restore gameplay through a native close button.
    _refresh() # Build the initial shared catalogue and owned tome state.
    _refresh_hud() # Show actual innate spell selection immediately.

func is_open() -> bool: # Expose actual modal state without exposing control internals.
    return _is_open # Keep modal mutation inside its controller.

func set_open(enabled: bool) -> void: # Apply native spellbook visibility and gameplay ownership together.
    if enabled == _is_open: return # Avoid repeated visibility and input changes.
    var saves: SaveSystem = get_node("../SaveSystem") as SaveSystem # Respect the existing loading and transition guard.
    if enabled and (not saves.ready_to_save or not _player.is_physics_processing()): return # Reject incomplete startup and active travel.
    _is_open = enabled # Retain explicit interface ownership.
    _shade.visible = enabled # Apply actual modal visibility.
    _player.set_gameplay_input_enabled(not enabled) # Suspend player gameplay while learning or selecting abilities.
    if enabled: # Initialize a freshly opened native spellbook.
        _caster.cancel_cast() # Discard unfinished preparation without charging mana while a menu takes ownership.
        _refresh() # Show current knowledge and actual owned books.
        _list.grab_focus() # Offer native keyboard and controller focus immediately.

func _unhandled_input(event: InputEvent) -> void: # Route dedicated spellbook input without colliding with inventory or map actions.
    if event is InputEventKey and (event as InputEventKey).echo: return # Reject repeated held-key toggles.
    if event.is_action_pressed("Button_Dpad_North") and (_is_open or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED): # Open only when gameplay or this interface owns interaction.
        set_open(not _is_open) # Toggle the native spellbook through explicit ownership.
        get_viewport().set_input_as_handled() # Keep the same action away from other gameplay handlers.
    elif _is_open and (event.is_action_pressed("Button_B") or event.is_action_pressed("Button_Start") or event.is_action_pressed("ui_cancel")): # Support existing controller and keyboard close conventions.
        set_open(false) # Restore actual gameplay controls.
        get_viewport().set_input_as_handled() # Prevent the close action from affecting lower interfaces.

func _process(delta: float) -> void: # Keep compact feedback and open table content synchronized at bounded cadence.
    _elapsed += delta # Retain elapsed interface refresh time.
    if _is_open: _player.set_gameplay_input_enabled(false) # Keep learning and selection interactions exclusive.
    if _elapsed < 0.15: return # Avoid per-frame status string and table work.
    _elapsed = 0.0 # Restart the bounded display refresh interval.
    _refresh_hud() # Show actual selected abilities, casting result and active status durations.
    if _is_open and (_inventory.get_revision() != _inventory_revision or _caster.get_revision() != _magic_revision or _equipment.get_revision() != _equipment_revision): _refresh() # Rebuild native rows only when displayed knowledge changes.

func _refresh_hud() -> void: # Present actual selected spells and active effects in a compact native label.
    var spell: SpellDefinition = SpellCatalogue.get_spell(_equipment.get_equipped_spell_id()) # Resolve the actual exclusively equipped ability.
    var status: String = _caster.get_effects().summary() # Format only currently active actor-local statuses.
    _hud.text = "%s%s: Spellbook\n%s%s" % ["%s: %s   " % [OddityManifest.prompt("RT", "Left Click"), spell.get_title()] if spell != null else "", OddityManifest.prompt("D-Pad Up", "G"), _caster.get_message(), " · " + status if not status.is_empty() else ""] # Show the shared primary attack control only while magic is equipped.
    _hud.visible = not _is_open and _player._gameplay_input_enabled # Avoid overlapping other menus that own player input.

func _tome_count(id: StringName) -> int: # Read actual physical tome ownership without creating inventory copies.
    var item: StringName = SpellCatalogue.tome_id(id) # Resolve the supported spell's inventory identity.
    for index: int in range(_inventory.get_stack_count()): # Visit authoritative owned stacks.
        var stack: InventoryStack = _inventory.get_stack_at(index) # Read one actual inventory entry.
        if stack.get_item_id() == item: return stack.get_quantity() # Report only real owned copies.
    return 0 # Report no learning stock without fabricating a book.

func _refresh() -> void: # Rebuild the native authored spell table after ownership or selection changes.
    var selected: StringName = _selected_id() # Preserve the actual selected ability across a row refresh.
    _list.clear() # Release the preceding native row presentation.
    var root: TreeItem = _list.create_item() # Create the hidden root required by the native Tree.
    for id: StringName in SpellCatalogue.get_ids(): # Present each supported spell in canonical ordering.
        var spell: SpellDefinition = SpellCatalogue.get_spell(id) # Resolve shared authored costs and descriptions.
        var row: TreeItem = _list.create_item(root) # Create one native spell entry.
        row.set_metadata(0, String(id)) # Retain canonical ability identity for activation and learning.
        row.set_text(0, spell.get_title()) # Show the actual readable spell name.
        row.set_text(1, "Channel" if spell.is_channelled() else "Projectile" if spell.get_delivery() == SpellDefinition.Delivery.PROJECTILE else "Self") # Describe held growth without creating separate active attack slots.
        row.set_text(2, "%.0f + %.0f/s" % [spell.get_cost(), BoulderSpellChannel.MANA_PER_SECOND] if spell.is_channelled() else "%d" % roundi(spell.get_cost())) # Show both initial and sustained mana costs for the held spell.
        var owned: int = _tome_count(id) # Read actual learning stock for this spell.
        row.set_text(3, "Equipped" if id == _equipment.get_equipped_spell_id() else "Known" if _caster.knows(id) else "Tome Owned" if owned > 0 else "Find A Tome") # Distinguish learned abilities from physical book ownership.
        row.set_tooltip_text(0, spell.get_description()) # Explain actual effect behaviour using canonical spell rules.
        if not _caster.knows(id) and owned == 0: row.set_custom_color(0, Color(0.55, 0.58, 0.62)) # Visually distinguish unsupported learning attempts from available abilities.
        if id == selected: row.select(0) # Preserve native selection when its displayed row is rebuilt.
    if _list.get_selected() == null and root.get_first_child() != null: root.get_first_child().select(0) # Offer a valid first native choice on opening.
    _inventory_revision = _inventory.get_revision() # Remember the actual owned-tome state represented by these rows.
    _equipment_revision = _equipment.get_revision() # Remember the exclusive attack choice represented by these rows.
    _magic_revision = _caster.get_revision() # Remember the actual learned and selected spell state represented by these rows.
    _selection_changed() # Update native actions for the selected real row.

func _selected_id() -> StringName: # Resolve native selection without accepting informational rows.
    var row: TreeItem = _list.get_selected() # Read the actual focused spell entry.
    return StringName(str(row.get_metadata(0))) if row != null and row.get_metadata(0) != null else &"" # Return only stable authored spell identities.

func _selection_changed() -> void: # Show concrete rules and enable only supported owned actions.
    var id: StringName = _selected_id() # Resolve the actual native table selection.
    var spell: SpellDefinition = SpellCatalogue.get_spell(id) # Require a supported authored ability.
    if spell == null: return # Keep unsupported empty selection inert.
    _description.text = "%s\nMana: %.0f · Preparation: %.2fs · Recovery: %.2fs" % [spell.get_description(), spell.get_cost(), spell.get_cast_time(), spell.get_cooldown()] # Show actual casting rules and selected effect behaviour.
    _learn.disabled = _caster.knows(id) or _tome_count(id) == 0 # Require an unlearned spell and a real owned tome.
    _assign.disabled = not _caster.knows(id) # Require actual learned ability ownership for assignment.
    _assign.text = "Equipped" if id == _equipment.get_equipped_spell_id() else "Equip Spell" # Make replacing the active weapon or spell explicit.

func _learn_selected() -> void: # Learn through actual physical book ownership.
    if not _is_open: return # Keep hidden native controls from mutating gameplay.
    SpellLearning.learn_tome(_caster, _inventory, SpellCatalogue.tome_id(_selected_id())) # Consume one real supported book only for newly acquired knowledge.
    _refresh() # Reflect actual remaining book stock and learned ability state immediately.

func _assign_selected() -> void: # Equip a learned spell through shared actor validation.
    if not _is_open: return # Reject hidden control activation.
    _caster.select(_selected_id()) # Require canonical knowledge and exclusive active attack ownership in the actor component.
    _refresh() # Show the actual exclusively equipped spell immediately.

func _activate_selection() -> void: # Give pointer and native keyboard activation a useful consistent result.
    if _caster.knows(_selected_id()): _assign_selected() # Assign an actually learned selected ability.
    else: _learn_selected() # Attempt learning only through real physical tome stock.

func _input(event: InputEvent) -> void:
    if _is_open and event.is_action_pressed("Button_A") and get_viewport().gui_get_focus_owner() == _list:
        _activate_selection()
        get_viewport().set_input_as_handled()

func refresh_prompts() -> void: # Rewrites the spellbook footer and compact feedback in the selected prompt family.
    $Shade/Margin/Panel/Content/Actions/Help.text = OddityManifest.prompt("RT: Cast Equipped Spell · D-Pad Up / B: Close", "Left Click: Cast Equipped Spell · G / Esc: Close")
    _refresh_hud()

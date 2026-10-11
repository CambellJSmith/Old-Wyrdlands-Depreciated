extends SceneTree # Verify one active attack choice across physical equipment, all spells and persistence.
const PLAYER: PackedScene = preload("res://actors/player/first_person_player.tscn") # Exercise authored player composition independently from world generation.

class HeadlessEquipment extends PlayerEquipment: # Keep production dispatch testable when a headless display cannot capture its mouse.
    func _can_use_equipment() -> bool: # Substitute only the headless display's unavailable cursor capture.
        return _player._gameplay_input_enabled and _player.is_physics_processing() # Retain actual modal and travel input ownership.

func _initialize() -> void: # Begin checks after the scene tree is initialized.
    run.call_deferred() # Permit composed player services to execute their ready callbacks.

func run() -> void: # Exercise real equipment and casting ownership rather than duplicating switching rules.
    var player: FirstPersonPlayer = PLAYER.instantiate() as FirstPersonPlayer # Instantiate the authored player and its composed services.
    if DisplayServer.get_name() == "headless": player.get_node("PlayerEquipment").set_script(HeadlessEquipment) # Adapt cursor capture before composed ready callbacks run.
    root.add_child(player) # Initialize inventory, equipment, arms, health and magic together.
    var equipment: PlayerEquipment = player.get_node("PlayerEquipment") as PlayerEquipment # Resolve the single active attack owner.
    var caster: MagicCaster = player.get_node("MagicCaster") as MagicCaster # Resolve actual learned ability and preparation ownership.
    var inventory: PlayerInventory = player.get_node("PlayerInventory") as PlayerInventory # Resolve actual physical item ownership.
    assert(equipment.get_equipped_spell_id().is_empty()) # Learning innate abilities must not silently equip magic.
    for definition: EquipmentDefinition in EquipmentCatalog.get_all_definitions(): # Verify every existing physical weapon can replace a prepared spell.
        assert(inventory.try_add_item(definition.item_id, definition.display_name, 0.0, 1, InventoryCategory.Type.WEAPONS_TOOLS)) # Supply owned test equipment without exceeding carrying capacity.
        assert(caster.select(&"fire_bolt") and caster.request_cast(&"fire_bolt")) # Begin actual preparation before changing to a physical item.
        var mana: float = caster.get_mana() # Preserve the actual unspent resource pool.
        assert(equipment.equip_item(definition.item_id)) # Replace magic through the production physical equipment path.
        assert(not caster.is_casting() and caster.get_mana() == mana) # Switching must interrupt without spending mana on an undelivered cast.
        assert(equipment.get_equipped_spell_id().is_empty() and equipment.get_equipped_item_id() == definition.item_id) # Retain exactly the selected physical attack choice.
        assert(not caster.request_cast(&"fire_bolt") and not caster.request_cast(&"mend")) # Prevent direct travelling and personal casts while a weapon is held.
    var attack: InputEventAction = InputEventAction.new() # Exercise the actual shared primary attack handler.
    attack.action = PlayerEquipment.PRIMARY_ACTION # Use the project's mouse and controller attack mapping.
    attack.pressed = true # Represent one discrete attack press.
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED # Give ordinary gameplay ownership of attack input.
    for id: StringName in SpellCatalogue.get_ids(): # Verify every authored travelling and personal ability occupies the same attack slot.
        if not caster.knows(id): assert(caster.learn(id)) # Grant actual canonical learned ownership without physical spell inventory entries.
        assert(caster.select(id)) # Equip through the same operation invoked by the separate Spellbook.
        assert(equipment.get_equipped_item_id().is_empty() and equipment.get_equipped_spell_id() == id) # Remove the held weapon before selecting this ability.
        assert(not caster.is_casting()) # Switching abilities must not carry the previous preparation forward.
        equipment._unhandled_input(attack) # Route the shared attack press through production equipment dispatch.
        assert(caster.is_casting()) # Require primary attack to prepare the currently equipped ability.
        assert(not equipment.equip_spell(&"invalid_spell") and equipment.get_equipped_spell_id() == id and caster.is_casting()) # Invalid selection must preserve the current attack and its preparation.
        caster.cancel_cast() # Keep this ownership regression independent from projectile impact timing.
    var saved: Dictionary = caster.snapshot() # Freeze active spell ownership through the actual primitive save format.
    assert(MagicSave.valid(saved) and not saved.equipped.is_empty()) # Require a valid persisted learned active ability.
    assert(equipment.equip_item(&"iron_sword")) # Establish a physical attack before restoring saved magic.
    caster.restore(saved) # Restore learned ownership and the exclusive active attack through production restoration.
    assert(equipment.get_equipped_item_id().is_empty() and String(equipment.get_equipped_spell_id()) == saved.equipped) # Restoring magic must replace a physical weapon model.
    saved["equipped"] = "invalid_spell" # Simulate malformed active spell data without changing learned knowledge.
    assert(not MagicSave.valid(saved)) # Reject unknown or unlearned active abilities before restoring them.
    saved.erase("equipped") # Simulate the previous compatible spell save format.
    assert(MagicSave.valid(saved)) # Preserve compatibility with older saves that had independent remembered spell slots.
    assert(equipment.equip_item(&"iron_sword")) # Restore the physical equipment choice of an older save.
    caster.restore(saved) # Load legacy spell knowledge without activating independent spell buttons.
    assert(equipment.get_equipped_item_id() == &"iron_sword" and equipment.get_equipped_spell_id().is_empty()) # Preserve saved physical equipment when old magic has no active attack identity.
    assert(caster.select(&"mend")) # Select a personal spell for gameplay input ownership checks.
    player._gameplay_input_enabled = false # Simulate a modal menu taking gameplay ownership.
    equipment._unhandled_input(attack) # Attempt the shared attack while gameplay input is suspended.
    assert(not caster.is_casting()) # Neither attack type may bypass menu ownership.
    player._gameplay_input_enabled = true # Restore ordinary gameplay ownership.
    var old_button: InputEventAction = InputEventAction.new() # Probe the previous independent travelling spell shortcut.
    old_button.action = &"Button_R1" # Retain the old shared controller action for other systems.
    old_button.pressed = true # Represent an obsolete independent casting press.
    Input.parse_input_event(old_button) # Route through the actual scene input callbacks.
    await process_frame # Permit native input dispatch to complete.
    assert(not caster.is_casting()) # Old spell buttons must not cast a second independently selected ability.
    equipment.unequip() # Release held instances and cancel any preparation before cleanup.
    player.free() # Retire composed actor services together.
    print("PASS exclusive attacks: all physical equipment, all spells, primary input, interrupted switches, invalid selection, save compatibility and menu ownership") # Report completed production ownership checks.
    quit() # Finish successfully after every assertion passes.

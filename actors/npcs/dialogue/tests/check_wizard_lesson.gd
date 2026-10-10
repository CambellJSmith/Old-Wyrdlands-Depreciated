extends SceneTree # Verify wizard spell lessons use real coins, native dialogue controls and permanent canonical learned-spell state.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Require the complete dialogue, inventory and magic composition to compile together.
var _folder: String = "user://wizard-lesson-test-" + str(Time.get_ticks_usec()) # Isolate save ownership from ordinary player data.

func _initialize() -> void: # Start after autoload initialization.
    run.call_deferred() # Exercise the integrated player and wizard composition in a live tree.

func run() -> void: # Verify stable offers, safe payment failure, permanent learning, duplicate protection and actual menu flow.
    var game: Node3D = GAME.instantiate() # Instantiate the production game so player inventory and magic use their real ownership.
    (game.get_node("SaveSystem") as SaveSystem).folder = _folder # Keep any persistence activity inside a disposable test slot.
    root.add_child(game) # Execute normal game startup and composed player readiness.
    while not (game.get_node("SaveSystem") as SaveSystem).ready_to_save: await physics_frame # Wait for actual player placement and persistent services.
    var player: FirstPersonPlayer = game.get_node("DynamicEntities/Player") as FirstPersonPlayer # Resolve the production player actor.
    var caster: MagicCaster = player.get_node("MagicCaster") as MagicCaster # Reuse authoritative learned-spell ownership.
    var inventory: PlayerInventory = player.get_node("PlayerInventory") as PlayerInventory # Reuse authoritative physical coin ownership.
    var space: Node3D = Node3D.new() # Hold controlled wizard fixtures away from streamed world geometry.
    space.name = "WizardLessonFixture" # Give the fixture a stable diagnostic identity.
    space.position = Vector3(12000, 100, 0) # Keep controlled actors outside ordinary nearby gameplay collision.
    game.add_child(space) # Retain the fixtures under the real game lifecycle.
    var wizard: Villager = _wizard(space, 480731) # Compose the first real wizard teacher.
    assert(DialogueContext.dialogue_class_for_model(wizard.model_index) == "wizard") # Require the visible wizard model to own the teaching action.
    assert(DialogueContext.base_dialogue_species_for_model(wizard.model_index) == "human") # Keep ordinary wizard chatter on the established human base.
    assert(WizardLessonService.can_offer(wizard, caster)) # Offer teaching while this wizard knows at least one canonical spell the player lacks.

    var quote: Dictionary = WizardLessonService.prepare(wizard, caster) # Prepare one stable persistent lesson for this teacher.
    assert(not quote.is_empty()) # Require a concrete teachable spell and price.
    var repeated: Dictionary = WizardLessonService.prepare(wizard, caster) # Reopen the same conversation before purchasing.
    assert(repeated == quote) # Keep exact spell and price stable across retries from the same wizard.
    var spell_id: StringName = StringName(quote.spell_id) # Resolve the canonical offered ability.
    var spell: SpellDefinition = SpellCatalogue.get_spell(spell_id) # Read its actual authored title and rules.
    assert(spell != null and wizard.magic.knows(spell_id) and not caster.knows(spell_id)) # Never advertise unsupported, teacher-unknown or player-known magic.
    var price: int = int(quote.price) # Preserve the exact advertised cost for settlement checks.
    assert(price == WizardLessonService.price_for(spell) and price >= WizardLessonService.MINIMUM_PRICE) # Require deterministic economy pricing.
    var rendered: Dictionary = WizardLessonService.render(quote) # Expand the actual conversation text shown to the player.
    assert(str(rendered.opening).contains(spell.get_title()) and str(rendered.opening).contains("%d Coins" % price)) # Show the exact spell and cost before consent.
    assert(str(rendered.accept).contains(spell.get_title()) and str(rendered.accept).contains("%d Coins" % price)) # Make the acceptance button itself unambiguous.

    var failed: Dictionary = WizardLessonService.accept(wizard, caster, inventory) # Attempt the lesson with the locket-only starting inventory.
    assert(not failed.success and str(failed.message).contains("%d Coins" % price)) # Explain insufficient payment without vague failure text.
    assert(not caster.knows(spell_id) and WizardLessonService.prepare(wizard, caster) == quote) # Keep both player knowledge and the pending quote unchanged after failure.

    assert(inventory.try_add_item(&"coins", "Coins", 0.01, price + 17, InventoryCategory.Type.MISC)) # Supply real currency through the production inventory API.
    var before_coins: int = _count(inventory, &"coins") # Snapshot actual player money before accepting.
    var before_affection: float = wizard.get_affection() # Snapshot ordinary social state before a paid peaceful interaction.
    var outcome: Dictionary = WizardLessonService.accept(wizard, caster, inventory) # Settle the exact stored lesson atomically.
    assert(outcome.success and StringName(outcome.spell_id) == spell_id and int(outcome.price) == price) # Confirm the advertised spell and price are the completed terms.
    assert(caster.knows(spell_id)) # Grant permanent canonical knowledge through the shared caster rather than a fake inventory reward.
    assert(_count(inventory, &"coins") == before_coins - price) # Remove exactly the quoted payment and no more.
    assert(wizard.get_social_record().get("wizard_lesson_completed", false)) # Persist this individual teacher's completed lesson state.
    assert(not wizard.get_social_record().has("wizard_lesson_offer")) # Release consumed quote terms after successful teaching.
    assert(is_equal_approx(wizard.get_affection(), before_affection + 3.0)) # Reflect the successful peaceful exchange through existing social state.
    assert(not WizardLessonService.can_offer(wizard, caster)) # Prevent one wizard from becoming an unlimited spell vending machine.

    var paid_balance: int = _count(inventory, &"coins") # Preserve money after the completed lesson.
    var duplicate: Dictionary = WizardLessonService.accept(wizard, caster, inventory) # Reproduce a stale repeated acceptance attempt.
    assert(not duplicate.success and _count(inventory, &"coins") == paid_balance) # Never charge twice or re-grant the same lesson.

    var second_wizard: Villager = _wizard(space, 480732) # Compose another independent wizard with its own persistent teaching identity.
    assert(WizardLessonService.can_offer(second_wizard, caster)) # Let another wizard teach while teacher-owned unknown spells remain.
    var second_quote: Dictionary = WizardLessonService.prepare(second_wizard, caster) # Resolve its independent specialty.
    var second_id: StringName = StringName(second_quote.get("spell_id", "")) # Resolve the second teacher's actual offered knowledge.
    assert(not second_quote.is_empty() and second_wizard.magic.knows(second_id) and not caster.knows(second_id)) # Keep every offer constrained to real teacher knowledge the player lacks.

    var stale_id: StringName = second_id # Preserve the advertised spell before learning it elsewhere.
    assert(caster.learn(stale_id)) # Simulate acquiring the promised spell through a tome or another authored source before payment.
    var stale_balance: int = _count(inventory, &"coins") # Snapshot money before stale-offer handling.
    var refreshed: Dictionary = WizardLessonService.accept(second_wizard, caster, inventory) # Attempt the now-obsolete stored quote.
    assert(not refreshed.success and refreshed.get("refresh", false)) # Tell the dialogue controller to replace the stale lesson rather than complete it.
    assert(_count(inventory, &"coins") == stale_balance) # Never charge for knowledge the player already owns.
    var replacement: Dictionary = WizardLessonService.prepare(second_wizard, caster) # Prepare a fresh lesson immediately for the same wizard.
    var replacement_id: StringName = StringName(replacement.get("spell_id", "")) # Resolve the replacement teaching identity explicitly.
    assert(not replacement.is_empty() and replacement_id != stale_id and second_wizard.magic.knows(replacement_id) and not caster.knows(replacement_id)) # Replace stale terms with genuinely teacher-owned new knowledge.

    var ui_wizard: Villager = _wizard(space, 480733) # Compose a third teacher solely for the production dialogue-control path.
    player.global_position = ui_wizard.global_position # Keep both participants inside the controller's ordinary live conversation distance.
    var interaction: DialogueInteraction = game.get_node("Dialogue Interaction") as DialogueInteraction # Resolve the actual scene-authored conversation controller.
    var terrain: InfiniteTerrain = game.get_node("World/Terrain") as InfiniteTerrain # Supply the controller's actual geography dependency to context building.
    interaction._speaker = ui_wizard # Install the controlled eligible speaker without depending on dummy-display mouse capture.
    interaction._context = DialogueContext.build(ui_wizard, terrain, null) # Provide the same production-shaped factual snapshot used by open_dialogue.
    var root_choices: Dictionary = interaction._choices_for() # Compose actual ordinary topics plus speaker-specific actions.
    assert(root_choices.get(WizardLessonService.TOPIC_ID, "") == WizardLessonService.TOPIC_LABEL) # Expose teaching only through the wizard's root conversation choices.
    interaction._open_wizard_lesson() # Enter the production teaching submenu through the real controller.
    var menu: DialogueMenu = interaction.get_node("Menu") as DialogueMenu # Inspect the native authored decision controls.
    assert(not interaction._wizard_lesson_definition.is_empty() and menu._encounter.visible and not menu._topics.visible) # Replace casual controls with an explicit spell-and-price consent screen.
    assert(menu._accept.text.contains("Coins") and menu._accept.text.contains("Learn")) # Show concrete paid learning terms on the actual native accept button.
    menu._decline.pressed.emit() # Refuse through the production scene-authored control signal.
    assert(interaction._wizard_lesson_definition.is_empty() and menu._topics.visible and not menu._encounter.visible) # Return to ordinary wizard conversation instead of closing it.
    assert(menu._choices.has(WizardLessonService.TOPIC_ID)) # Keep the same uncompleted stable lesson available after a peaceful decline.
    interaction._speaker = null # Release the controlled test-only speaker reference without disturbing its actor state.
    interaction._context.clear() # Return the controller to its closed-state context contract.
    menu.dismiss() # Hide the test-opened menu before game teardown.

    game.free() # Release actual scene, inventory and actor references together.
    print("PASS wizard lessons: stable teacher-owned offers, exact coin pricing, safe insufficient funds, permanent learning, one lesson per wizard, duplicate protection, stale-offer refresh and native decline-to-conversation flow") # Report the concrete transaction guarantees.
    quit() # Complete the bounded integration regression.

func _wizard(space: Node3D, seed_value: int) -> Villager: # Compose one real wizard using existing actor persistence and magic setup.
    var wizard: Villager = Villager.new() # Instantiate the production villager root.
    var route: Array[Vector2] = [Vector2.ZERO, Vector2(0, 3)] # Supply the minimal valid interior patrol route required by actor configuration.
    wizard.configure_space(space, {"model": 7, "role": "wizard", "seed": seed_value, "route": route}) # Reuse the actual wizard model and persistent social record creation.
    space.add_child(wizard) # Execute production health, inventory, dialogue and magic composition.
    wizard.set_physics_process(false) # Keep unrelated patrol work outside deterministic transaction checks.
    wizard.set_process(false) # Keep rig animation outside this content/economy regression.
    return wizard # Supply the fully composed teacher.

func _count(inventory: PlayerInventory, id: StringName) -> int: # Read actual physical item quantity without allocating placeholder stacks.
    var stack: InventoryStack = RadiantOfferService.find_item(inventory, id) # Reuse the existing shared inventory lookup contract.
    return stack.get_quantity() if stack != null else 0 # Report zero when the player owns no matching stack.

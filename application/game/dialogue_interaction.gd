extends CanvasLayer # Coordinate talking with existing game interaction ownership.
class_name DialogueInteraction # Resolve NPC targets and drive a separate editor-authored conversation menu.

signal encounter_resolved(npc: Villager, accepted: bool) # Notify the director after the player resolves a spontaneous encounter.

const TALK_DISTANCE: float = 3.0 # Keep conversations within ordinary interaction reach.
const TARGET_INTERVAL: float = 0.12 # Bound prompt raycasts independently of rendering speed.
const DAILY_QUESTION_AFFECTION: int = 25
const ADVENTURE_TOPIC_ID: String = "adventure_with_me" # Identify the root recruitment action independently from authored casual dialogue.
const ADVENTURE_TOPIC_LABEL: String = "Adventure With Me" # Present the player-party invitation with readable UI capitalization.
const LEAVE_PARTY_TOPIC_ID: String = "leave_my_party" # Identify dismissal independently from authored casual dialogue.
const LEAVE_PARTY_TOPIC_LABEL: String = "Leave My Party" # Present an explicit way to return a recruited NPC to their own route.
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player" # Resolve the existing gameplay input owner.
@onready var _terrain: InfiniteTerrain = $"../World/Terrain" # Resolve the actual procedural geography.
@onready var _menu: DialogueMenu = $Menu # Resolve the composed menu scene.
@onready var _prompt: Label = $Prompt # Resolve the authored interaction prompt.
var _encounter_accepted: bool = false # Preserve a completed friendly exchange until the player dismisses its confirmation.
var _encounter_definition: Dictionary = {} # Retain the current unsolicited event decision until resolution.
var _housing_quote: Dictionary = {}
var _shopping: bool = false
var _shop_quote: Dictionary = {}
var _wizard_lesson_definition: Dictionary = {} # Retain a wizard-only paid teaching decision independently from radiant event state.
var _adventure_definition: Dictionary = {} # Retain a player-party invitation independently from radiant and teaching decisions.
var _bounty_definition: Dictionary = {} # Retain hunt acceptance and original-source reward decisions independently from other transactions.
var _speaker: Villager # Retain the current live conversation target.
var _target: Villager # Cache the prompt target between bounded raycasts.
var _elapsed: float = 0.0 # Track the next prompt refresh.
var _context: Dictionary = {} # Retain one factual world snapshot per conversation.
const SPEAKER_CACHE_LIMIT: int = 128 # Bound retained variation state during unbounded world travel.
var _reply_pickers: Dictionary[String, DialogueReplyPicker] = {} # Preserve each recent speaker's shuffled choices across conversation openings.
var _picker: DialogueReplyPicker # Own the active speaker's random reply pools.
var _path: Array[String] = [] # Retain the current authored casual conversation branch.
var _path_responses: Array[String] = [] # Restore previously read replies when navigating backward.
var _opening_line: String = "" # Restore the opening reply when returning to root subjects.
var _cycle: DayNightCycle # Read the clock without repeatedly searching groups.

func _ready() -> void: # Connect presentation to conversation state once.
    add_to_group(OddityManifest.PROMPT_GROUP) # Refreshes visible prompts when the prompt choice changes.
    refresh_prompts() # Shows the selected prompt family before first use.
    _cycle = get_tree().get_first_node_in_group(DayNightCycle.GROUP_NAME) as DayNightCycle # Resolve the optional world clock.
    _menu.topic_selected.connect(_speak) # Handle player-authored topic choices.
    _menu.branch_back_requested.connect(_back_subject) # Restore a previous casual subject without closing dialogue.
    _menu.encounter_selected.connect(_resolve_encounter) # Reuse the native explicit decision controls for encounters, teaching and recruitment.
    _menu.close_requested.connect(close_dialogue) # Centralize conversation cleanup.
    _prompt.hide() # Hide interaction hints until a valid target is found.

func _process(delta: float) -> void: # Monitor live conversations and throttle closed-menu targeting.
    if not _context.is_empty(): # Validate the active actor even while the menu owns input.
        _prompt.hide() # Avoid overlapping hints during conversation.
        if not _speaker_valid(): # Handle death, fighting, unloads and moving out of reach.
            close_dialogue() # Restore gameplay and release the NPC immediately.
        return # Avoid geography queries and target raycasts while conversing.
    if not _gameplay_active(): # Respect inventory, loading and other modal interfaces.
        _prompt.hide() # Remove stale conversation hints.
        _target = null # Avoid retaining an outdated target.
        return # Leave current input ownership untouched.
    _elapsed += delta # Accumulate time for bounded target refresh.
    if _elapsed < TARGET_INTERVAL: # Skip repeated physics queries between refreshes.
        return # Preserve the current hint until its next refresh.
    _elapsed = 0.0 # Restart the bounded target interval.
    _target = _ray_target() # Read the closest unobstructed interaction target.
    _prompt.visible = is_instance_valid(_target) # Show the hint only for an eligible actor.

func _unhandled_input(event: InputEvent) -> void: # Open dialogue only when earlier gameplay handlers did not consume interaction.
    if event is InputEventKey and event.echo: # Ignore held-key repetition.
        return # Require a new interaction press.
    if event.is_action_pressed("Interact") and _gameplay_active(): # Reuse the game's mapped keyboard and controller interaction.
        var npc: Villager = _ray_target() # Revalidate immediately rather than trusting the prompt cache.
        if npc != null and open_dialogue(npc): # Reserve the eligible speaker before opening the menu.
            get_viewport().set_input_as_handled() # Prevent talking and another interaction from sharing a press.

func _input(event: InputEvent) -> void: # Handle conversation-only controls before gameplay input dispatch.
    if _context.is_empty() or (event is InputEventKey and event.echo): # Ignore input outside an active conversation or from repetition.
        return # Leave ordinary gameplay input routing unchanged.
    if event.is_action_pressed("ui_cancel") or event.is_action_pressed("Button_B") or event.is_action_pressed("Button_Start") or event.is_action_pressed("Interact") or event.is_action_pressed("Inventory"): # Support the mapped conversation exit controls.
        if (event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel")) and not _housing_quote.is_empty():
            _leave_housing()
        elif (event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel")) and _shopping:
            if not _shop_quote.is_empty(): _show_shop()
            else: _leave_shop()
        elif (event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel")) and not _bounty_definition.is_empty(): # Let bounty refusal return to the surrounding ordinary conversation.
            _leave_bounty() # Preserve quoted terms without accepting work or claiming a reward.
        elif (event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel")) and not _adventure_definition.is_empty(): # Let a declined recruitment decision return to ordinary conversation.
            _leave_adventure_invitation() # Keep the speaker reserved and restore root topics without changing party state.
        elif (event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel")) and not _wizard_lesson_definition.is_empty(): # Let a declined teaching decision return to ordinary wizard conversation.
            _leave_wizard_lesson() # Keep the speaker reserved and restore root topics without changing event scheduling.
        elif (event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel")) and not _path.is_empty() and _encounter_definition.is_empty(): # Let back controls navigate casual branches before leaving the conversation.
            _back_subject() # Restore the preceding subject without releasing the speaker.
        else: # Keep explicit interaction, inventory and radiant cancellation as ordinary exits.
            close_dialogue() # Release input and speaker ownership together.
        get_viewport().set_input_as_handled() # Prevent the closing press from reopening another menu.
    elif event.is_action_pressed("Button_A"): # Support the project's controller confirmation action.
        var focus: Control = get_viewport().gui_get_focus_owner() # Resolve the currently highlighted topic.
        if focus is Button and _menu.is_ancestor_of(focus): # Restrict confirmation to this conversation's controls.
            (focus as Button).pressed.emit() # Activate the focused authored option.
            get_viewport().set_input_as_handled() # Prevent the same press from triggering a jump.
    elif event.is_action_pressed("StickLeft_North") or event.is_action_pressed("StickLeft_South"): # Support the project's mapped controller navigation.
        var focus: Control = get_viewport().gui_get_focus_owner() # Resolve the current conversation control.
        if focus != null and _menu.is_ancestor_of(focus): # Keep focus movement inside the active menu.
            var next: Control = focus.find_prev_valid_focus() if event.is_action_pressed("StickLeft_North") else focus.find_next_valid_focus() # Follow authored control order.
            if next != null: # Require an available focusable control.
                next.grab_focus() # Move the highlighted conversation choice.
            get_viewport().set_input_as_handled() # Keep navigation from reaching player movement.

func open_dialogue(npc: Villager) -> bool: # Open a conversation only during active gameplay and within reach.
    if not _context.is_empty() or not _gameplay_active() or not is_instance_valid(npc) or _player.global_position.distance_to(npc.global_position) > TALK_DISTANCE + 1.0: # Reject occupied menus and invalid remote actors.
        return false # Leave input ownership unchanged.
    if not npc.begin_dialogue(self): # Require the actor to accept exclusive conversation ownership.
        return false # Respect dead, hostile and otherwise unavailable speakers.
    _speaker = npc # Retain the accepted speaker for lifecycle checks.
    _context = DialogueContext.build(npc, _terrain, _cycle) # Resolve factual substitutions once rather than per frame.
    var story: LocketStory = _locket_story()
    if story != null: story.begin_conversation(npc) # Count only successfully opened conversations, before composing this speaker's choices.
    var identity: String = str(npc.get_social_record().get("npc_id", npc.get_instance_id())) # Separate each generated speaker's recent conversation history.
    if not _reply_pickers.has(identity): # Allocate variation only when meeting an uncached speaker.
        CacheEviction.make_room(_reply_pickers, SPEAKER_CACHE_LIMIT) # Bound retained speaker history without per-frame maintenance.
        _reply_pickers[identity] = DialogueReplyPicker.new() # Start an independent shuffled reply sequence.
    _picker = _reply_pickers[identity] # Resume unused replies for returning speakers.
    _path.clear() # Begin at the authored root subjects.
    _path_responses.clear() # Release previous conversation navigation text.
    _opening_line = npc.get_dialogue_opening()
    if _opening_line.is_empty(): _opening_line = _line("greeting") # Ordinary actors retain their contextual shuffled greeting.
    _player.set_gameplay_input_enabled(false) # Give the conversation exclusive player input.
    _menu.present(npc.get_dialogue_title(), _opening_line) # Present the actual speaker and contextual opening line.
    _menu.present_choices(_choices_for(), false) # Add any speaker-specific root actions such as recruitment or paid wizard teaching after ordinary topics are prepared.
    _prompt.hide() # Remove the interaction hint immediately.
    return true # Confirm successful menu ownership.

func close_dialogue() -> void: # Restore gameplay after every conversation exit path.
    if _speaker == null and _context.is_empty(): # Avoid claiming input when this menu was never open.
        return # Preserve another interface's ownership.
    var event_speaker: Villager = _speaker if is_instance_valid(_speaker) else null # Preserve a valid actor for the event completion signal.
    var was_encounter: bool = not _encounter_definition.is_empty() # Treat only radiant definitions as event ownership; normal conversation decisions remain separate.
    var event_accepted: bool = _encounter_accepted # Preserve completed friendly consent when its confirmation closes.
    _encounter_accepted = false # Reset completion state before callbacks can open another conversation.
    _encounter_definition.clear() # Prevent duplicate radiant consent resolution or reentrant callbacks.
    _housing_quote.clear()
    _shopping = false
    _shop_quote.clear()
    _wizard_lesson_definition.clear() # Release any pending teaching display without altering the wizard's persistent quote.
    _adventure_definition.clear() # Release any pending recruitment display without changing party membership.
    _bounty_definition.clear() # Release displayed terms without changing accepted bounty ownership.
    if is_instance_valid(_speaker): # Release a surviving actor's conversation reservation.
        _speaker.end_dialogue(self) # Resume ordinary wandering without resetting its route.
    _speaker = null # Drop the actor reference after release.
    _context.clear() # Release the conversation's factual snapshot.
    _path.clear() # Release the closed conversation branch.
    _path_responses.clear() # Release previously displayed branch replies.
    _opening_line = "" # Release the closed conversation's greeting.
    _picker = null # Retain recent variation only in the bounded speaker cache.
    _menu.dismiss() # Hide the menu and its focus controls.
    if is_instance_valid(_player): # Restore controls only while the player still exists.
        _player.set_gameplay_input_enabled(true) # Return mouse capture and gameplay input.
    if was_encounter: # Notify event ownership after ordinary conversation cleanup completes.
        encounter_resolved.emit(event_speaker, event_accepted) # Distinguish a pending refusal from an already completed friendly exchange.

func show_story_response(npc: Villager, response: String) -> bool:
    if npc != _speaker or not _speaker_valid(): return false
    _path.clear()
    _path_responses.clear()
    _opening_line = response
    _menu.show_response(response)
    _menu.present_choices(_choices_for(), false)
    return true

func get_speaker() -> Villager:
    return _speaker if is_instance_valid(_speaker) else null

func is_dialogue_open() -> bool:
    return not _context.is_empty()

func _speak(topic: String) -> void: # Respond to a selected authored player phrase or speaker-specific root action.
    if not _speaker_valid(): # Revalidate after an actor dies or unloads between frames.
        close_dialogue() # Release ownership instead of displaying a stale response.
        return # Stop the invalid conversation.
    if not _housing_quote.is_empty(): return
    if _shopping:
        if not _shop_quote.is_empty(): return
        if topic == ShopService.BACK: _leave_shop()
        elif topic.begins_with(ShopService.ITEM_PREFIX) and ShopService.choices(_speaker).has(topic):
            _shop_quote = ShopService.quote(_speaker, StringName(topic.trim_prefix(ShopService.ITEM_PREFIX)))
            if not _shop_quote.is_empty(): _menu.present_encounter(_shop_quote)
        return
    if topic == ShopService.TOPIC:
        if _path.is_empty() and _choices_for().has(topic): _show_shop()
        return
    if not _encounter_definition.is_empty() or not _wizard_lesson_definition.is_empty() or not _adventure_definition.is_empty() or not _bounty_definition.is_empty(): # Keep explicit decisions isolated from stale casual controls.
        return # Preserve the pending transaction until it is resolved or declined.
    if topic == CityHousing.TOPIC:
        if _path.is_empty() and _choices_for().has(topic): _open_housing()
        return
    var current: String = _path.back() if not _path.is_empty() else "" # Resolve the actual current authored branch.
    if topic == LocketStory.TOPIC_ID:
        var story: LocketStory = _locket_story()
        if current.is_empty() and story != null:
            var response: String = story.ask(_speaker, _player.get_node("PlayerInventory") as PlayerInventory)
            if not response.is_empty():
                _reward_question()
                _menu.show_response(response)
                _menu.present_choices(_choices_for(), false) # Retire the consumed story action and preserve ordinary conversation.
        return
    if topic == BountyDirector.TOPIC: # Route shared bounty conversation outside ordinary casual branches.
        if current.is_empty() and _choices_for().has(topic): _open_bounty() # Require this original speaker's available bounty action.
        return # Keep hunt acceptance and reward payment separate from casual subjects.
    if topic == ADVENTURE_TOPIC_ID: # Route recruitment outside the ordinary casual conversation graph.
        if current.is_empty() and _choices_for().has(topic): _open_adventure_invitation() # Require current eligibility immediately before showing consent controls.
        return # Never treat party recruitment as an authored casual subject.
    if topic == LEAVE_PARTY_TOPIC_ID: # Route dismissal outside the ordinary casual conversation graph.
        if current.is_empty() and _choices_for().has(topic): _leave_player_party() # Require current membership before changing persistent party state.
        return # Never treat party dismissal as an authored casual subject.
    if topic == WizardLessonService.TOPIC_ID: # Route the wizard-only teaching action outside the ordinary casual graph.
        if current.is_empty() and _choices_for().has(topic): _open_wizard_lesson() # Require a live eligible wizard and currently available lesson before opening terms.
        return # Never treat a transactional action as a casual dialogue path.
    if not _choices_for(current).has(topic): # Accept only an option reachable from the current conversation path.
        return # Reject stale page or unrelated follow-up requests.
    _reward_question()
    if topic == "city" and _context.has("city_position"): # Add a truthful city destination only when the player asks for directions.
        var map: ExplorationTracker = get_node_or_null("../ExplorationMap") # Resolve the optional composed exploration service.
        var destination: Vector3 = _context.city_position # Use the conversation snapshot rather than regenerating geography.
        if map != null: map.add_marker("city_hint:%s" % destination, _context.city_name, Vector2(destination.x, destination.z), "city") # Supply an icon without revealing any terrain.
    var response: String = _line(topic) # Choose one unused authored reply for this speaker and contextual topic.
    if current == topic: # Continue the current subject without growing navigation history.
        _path_responses[_path_responses.size() - 1] = response # Remember the most recently displayed reply at this depth.
    else: # Enter an explicitly selected follow-up branch.
        _path.append(topic) # Retain the selected subject in the conversation path.
        _path_responses.append(response) # Preserve its displayed reply for back navigation.
    _menu.show_response(response) # Display the prewritten contextual reply.
    _menu.present_choices(_choices_for(topic), true, str(DialoguePaths.LABELS.get(topic, DialoguePhrases.TOPICS.get(topic, "Conversation")))) # Present related follow-up questions through native reusable buttons.

func _reward_question() -> void:
    # Combine the saved elapsed time with the clock's starting offset to reset at midnight.
    var elapsed: float = _cycle.get_elapsed_world_hours() if is_instance_valid(_cycle) else 0.0
    var hour: float = _cycle.get_time_of_day_hours() if is_instance_valid(_cycle) else 8.0
    var day: int = floori((elapsed + fposmod(hour - elapsed, 24.0)) / 24.0)
    var record: Dictionary = _speaker.get_social_record()
    if int(record.get("question_affection_day", -1)) != day:
        record["question_affection_day"] = day
        record["question_affection_count"] = 0
    var count: int = int(record.get("question_affection_count", 0))
    if count >= DAILY_QUESTION_AFFECTION: return
    record["question_affection_count"] = count + 1
    _speaker.change_affection(1.0)

func _back_subject() -> void: # Restore a previously selected casual subject without rerolling its reply.
    if not _housing_quote.is_empty(): return
    if _shopping:
        _leave_shop()
        return
    if _path.is_empty() or not _encounter_definition.is_empty() or not _wizard_lesson_definition.is_empty() or not _adventure_definition.is_empty() or not _bounty_definition.is_empty(): # Keep branch navigation outside transactional decisions.
        return # Keep explicit consent and closed conversations unchanged.
    if not _speaker_valid(): # Respect death, combat, distance and streaming during navigation.
        close_dialogue() # Release unavailable participant ownership.
        return # Avoid displaying stale actor context.
    _path.pop_back() # Return to the preceding authored subject.
    _path_responses.pop_back() # Release the departed branch's displayed reply.
    var topic: String = _path.back() if not _path.is_empty() else "" # Resolve the preceding subject or root page.
    _menu.show_response(_path_responses.back() if not _path_responses.is_empty() else _opening_line) # Restore the actual previously displayed reply.
    _menu.present_choices(_choices_for(topic), not _path.is_empty(), str(DialoguePaths.LABELS.get(topic, DialoguePhrases.TOPICS.get(topic, "Conversation Topics")))) # Restore parent choices and any eligible root-only speaker actions without querying world geography again.

func _line(topic: String) -> String: # Choose a shuffled prewritten reply from the active speaker's bounded pools.
    return _picker.response(topic, _context) # Expand only the existing factual conversation snapshot.

func _choices_for(topic: String = "") -> Dictionary: # Compose ordinary authored choices with bounded speaker-specific actions.
    var choices: Dictionary = DialoguePaths.choices(topic) # Copy the existing casual graph without mutating shared definitions.
    if topic.is_empty() and is_instance_valid(_speaker): # Restrict party and teaching actions to the conversation root.
        var bounties: BountyDirector = _bounties() # Resolve the optional shared contract service.
        var label: String = bounties.topic_for(_speaker) if bounties != null else "" # Describe only this original source NPC's saved contract progress.
        if not label.is_empty(): # Keep bounty access visible on the first native topic page.
            var prioritized: Dictionary = {BountyDirector.TOPIC: label} # Prepend the hunt or earned reward action before ordinary casual subjects.
            prioritized.merge(choices) # Preserve every existing authored casual choice.
            choices = prioritized # Reuse native controls without adding another interface.
        if _speaker.is_adventuring_with_player(): # Replace recruitment with an explicit dismissal action after membership succeeds.
            choices[LEAVE_PARTY_TOPIC_ID] = LEAVE_PARTY_TOPIC_LABEL # Keep party control visible whenever this NPC is currently recruited.
        elif _speaker.can_adventure_with_player(_player): # Offer recruitment only while strict affection and actor eligibility remain valid.
            choices[ADVENTURE_TOPIC_ID] = ADVENTURE_TOPIC_LABEL # Append the party invitation after ordinary authored subjects.
        if WizardLessonService.can_offer(_speaker, _player_caster()): # Preserve independent wizard teaching eligibility beside party actions.
            choices[WizardLessonService.TOPIC_ID] = WizardLessonService.TOPIC_LABEL # Append the transaction action after ordinary human conversation choices.
        if ShopService.can_offer(_speaker):
            var shop_choices: Dictionary = {ShopService.TOPIC:"Browse Wares"}
            shop_choices.merge(choices)
            choices = shop_choices
        if CityHousing.eligible(_speaker, _housing_city()):
            var housing_choices: Dictionary = {CityHousing.TOPIC:"May I Buy A House In The City?"}
            housing_choices.merge(choices)
            choices = housing_choices
        var story: LocketStory = _locket_story()
        var story_label: String = story.topic_for(_speaker, _player.get_node("PlayerInventory") as PlayerInventory) if story != null else ""
        if not story_label.is_empty():
            var story_choices: Dictionary = {LocketStory.TOPIC_ID: story_label}
            story_choices.merge(choices)
            choices = story_choices # Keep the third resident's new option visible on the first page.
    return choices # Keep non-eligible and branched conversations exactly on the existing graph.

func _locket_story() -> LocketStory:
    return get_node_or_null("../LocketStory") as LocketStory

func _player_caster() -> MagicCaster: # Resolve the player's existing persistent magic ownership without duplicating learned state.
    return _player.get_node_or_null("MagicCaster") as MagicCaster if is_instance_valid(_player) else null # Reuse the canonical player caster composed by the game scene.

func _speaker_valid() -> bool: # Guard every live actor access against streaming and death.
    return is_instance_valid(_speaker) and _speaker.can_talk() and _player.is_physics_processing() and not _player.get_health_state().is_dead() and _player.global_position.distance_to(_speaker.global_position) <= 4.5 # Close when either participant becomes unavailable.

func _gameplay_active() -> bool: # Respect existing input ownership and loading state.
    return is_instance_valid(_player) and _player.is_physics_processing() and not _player.get_health_state().is_dead() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED # Allow targeting only during live gameplay.

func _ray_target() -> Villager: # Use the first collision hit so walls and other interactables occlude speakers.
    var camera: Camera3D = _player.get_view_camera() # Resolve the player's actual view.
    var start: Vector3 = camera.global_position # Start the interaction ray at the camera.
    var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, start - camera.global_basis.z * TALK_DISTANCE) # Limit conversation targeting to ordinary reach.
    query.collide_with_areas = true # Respect bedrolls, doors and other interaction areas as occluders.
    query.exclude = [_player.get_rid()] # Ignore the player's own body.
    var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query) # Read one bounded physics query.
    if hit.is_empty(): # Reject empty view directions.
        return null # Leave the prompt hidden.
    var node: Node = hit.collider as Node # Resolve the closest hit's composed actor owner.
    while node != null: # Support nested model colliders without scene-name assumptions.
        if node is Villager: # Identify an actual NPC root.
            var npc: Villager = node as Villager # Access the actor's public dialogue eligibility.
            return npc if npc.can_talk() else null # Reject corpses, hostile actors and non-human species.
        node = node.get_parent() # Follow composition to the actor root.
    return null # Reject scenery and other interactables.

func _exit_tree() -> void: # Release speaker ownership when the scene or interface is removed.
    if is_instance_valid(_speaker): # Avoid accessing an already unloaded NPC.
        _speaker.end_dialogue(self) # Prevent a surviving actor from remaining in conversation idle.
    if not _context.is_empty() and is_instance_valid(_player) and _player.is_inside_tree(): # Restore controls if only the dialogue interface is removed.
        _player.set_gameplay_input_enabled(true) # Release this interface's input ownership during teardown.

func can_start_encounter() -> bool: # Expose modal readiness without revealing controller internals to the director.
    return _context.is_empty() and _gameplay_active() # Wait for live gameplay and exclusive conversation availability.

func open_encounter(npc: Villager, kind: String) -> bool: # Start an unsolicited conversation only after the actor arrives.
    if not is_instance_valid(npc) or not can_start_encounter(): # Respect actor lifetime and current input ownership before preparing goods.
        return false # Avoid changing stock while another menu owns gameplay.
    var quote: Dictionary = RadiantOfferService.prepare(npc, kind) # Retain one stock-backed quote for the actor's lifetime.
    if quote.is_empty() or not open_dialogue(npc): # Reuse ordinary reach, health, species and input ownership checks.
        return false # Leave the current gameplay or menu undisturbed.
    _encounter_definition = RadiantOfferService.render(quote, _context) # Expand exact item terms and real world facts once per conversation.
    _encounter_accepted = false # Start with an explicitly pending player decision.
    _menu.present_encounter(_encounter_definition) # Offer authored event-specific acceptance and refusal controls.
    return true # Confirm that the actor has started its radiant conversation.

func _open_adventure_invitation() -> void: # Present explicit recruitment consent while retaining ordinary conversation ownership.
    if not is_instance_valid(_speaker) or not _speaker.can_adventure_with_player(_player): # Revalidate strict affection and actor availability immediately before presenting terms.
        _menu.show_response("I Cannot Adventure With You Right Now.") # Explain a final eligibility change without mutating party state.
        _menu.present_choices(_choices_for(), false) # Restore the currently valid root actions.
        return # Leave recruitment state empty.
    _adventure_definition = {"opening":"You Want Me At Your Side? I Can Travel And Fight With You.","accept":"Join My Party","decline":"Not Yet"} # Describe the actual persistent party behaviour before consent.
    _menu.present_encounter(_adventure_definition) # Reuse the editor-authored native decision controls.

func _leave_adventure_invitation() -> void: # Decline recruitment without ending the surrounding conversation.
    _adventure_definition.clear() # Release only temporary consent state without changing membership or affection.
    _menu.show_response("Another Time, Then.") # Acknowledge refusal without side effects.
    _menu.present_choices(_choices_for(), false) # Restore the still-current root choices.

func _resolve_adventure_invitation(accepted: bool) -> void: # Apply recruitment exactly once through the NPC's public party API.
    if _adventure_definition.is_empty(): # Reject stale accept or decline signals after the recruitment submenu closes.
        return # Preserve current party state.
    if not _speaker_valid(): # Revalidate health, range, combat and streaming at the exact moment of consent.
        close_dialogue() # Release an unavailable speaker without changing party state.
        return # Stop before persistence mutation.
    if not accepted: # Keep a refusal inside the current normal conversation.
        _leave_adventure_invitation() # Restore ordinary topics without changing affection or membership.
        return # Avoid recruitment mutation.
    if not _speaker.start_adventuring_with_player(_player): # Revalidate strict affection and membership atomically in the actor component.
        _adventure_definition.clear() # Release stale displayed consent terms after eligibility changed.
        _menu.show_response("I Cannot Adventure With You Right Now.") # Report the failed final transition clearly.
        _menu.present_choices(_choices_for(), false) # Restore whatever actions are now valid.
        return # Leave persistent membership unchanged.
    _adventure_definition.clear() # Prevent duplicate acceptance after the membership flag has been saved.
    _menu.show_response("Then I Am With You. Lead On.") # Confirm the successful party transition without forcing the conversation to close.
    _menu.present_choices(_choices_for(), false) # Replace recruitment with the active companion dismissal action immediately.

func _leave_player_party() -> void: # Dismiss this speaker from the active party while preserving the surrounding conversation.
    if not is_instance_valid(_speaker) or not _speaker.is_adventuring_with_player(): # Reject stale dismissal choices.
        _menu.present_choices(_choices_for(), false) # Refresh root actions without mutating NPC state.
        return # Preserve ordinary route state.
    _speaker.stop_adventuring_with_player() # Persist dismissal and release follow/protection behaviour through the actor API.
    _menu.show_response("All Right. I Will Return To My Own Road.") # Confirm that the NPC has left the player's party.
    _menu.present_choices(_choices_for(), false) # Restore recruitment later only if the strict affection requirement is still satisfied.

func _bounties() -> BountyDirector: # Resolve the composed quest owner without duplicating contract state in dialogue.
    return get_node_or_null("../Bounties") as BountyDirector # Keep integration optional in isolated conversation fixtures.

func _open_bounty() -> void: # Show exact hunt or reward terms while retaining the original speaker reservation.
    var director: BountyDirector = _bounties() # Resolve saved contract ownership.
    var definition: Dictionary = director.prepare(_speaker) if director != null else {} # Recover stable terms from the original NPC.
    if definition.is_empty(): # Handle unavailable safe geography or completed source work without accepting anything.
        _menu.show_response("I Have No Reliable New Monster Report Right Now.") # Explain why there is no concrete new hunt.
        _menu.present_choices(_choices_for(), false) # Preserve normal conversation and other source actions.
        return # Leave transaction ownership empty.
    _bounty_definition = definition # Retain only temporary rendered consent terms.
    _menu.present_encounter(definition) # Reuse the authored native accept and decline controls.

func _leave_bounty() -> void: # Decline without changing saved quotes or accepted progress.
    _bounty_definition.clear() # Release only temporary menu ownership.
    _menu.show_response("Ask Me Again Whenever You Are Ready.") # Preserve deliberate player participation.
    _menu.present_choices(_choices_for(), false) # Restore the original speaker's ordinary conversation root.

func _resolve_bounty(accepted: bool) -> void: # Accept or collect against the actual current original speaker once.
    if _bounty_definition.is_empty(): return # Reject stale decision signals after completion or refusal.
    if not _speaker_valid(): # Revalidate source death, combat, streaming and proximity before mutating value.
        close_dialogue() # Release unavailable ownership without paying or accepting.
        return # Leave quest and inventory state unchanged.
    if not accepted: # Keep peaceful refusal inside ordinary conversation.
        _leave_bounty() # Restore topics without changing hints, monsters or rewards.
        return # Preserve the same quote for another deliberate request.
    var director: BountyDirector = _bounties() # Resolve the current authoritative contract service.
    if director == null: return # Tolerate independent service teardown without stale mutation.
    var outcome: Dictionary = director.accept(_speaker, _player.get_node("PlayerInventory") as PlayerInventory) # Settle only this real original source's accepted work or earned reward.
    if not outcome.success: # Keep failed inventory receipt and exhausted encounter budgets retryable.
        _menu.show_response(str(outcome.message)) # Explain the unchanged outcome while retaining refusal controls.
        return # Pay no unsafe or duplicate reward.
    _bounty_definition.clear() # Consume temporary consent ownership after a successful action.
    _deal_rumble()
    _menu.present_encounter_result(str(outcome.message)) # Confirm the marked hunt or exact reward before goodbye.

func _open_wizard_lesson() -> void: # Present one stable paid lesson while retaining ordinary conversation ownership.
    var quote: Dictionary = WizardLessonService.prepare(_speaker, _player_caster()) # Prepare or recover this wizard's exact canonical spell terms.
    var rendered: Dictionary = WizardLessonService.render(quote) # Expand canonical title, description and exact coin price for the decision UI.
    if rendered.is_empty(): # Handle a final availability change without leaving stale root controls active.
        _menu.show_response("I Have No New Spell To Teach You Right Now.") # Explain that no valid lesson remains.
        _menu.present_choices(_choices_for(), false) # Return immediately to ordinary wizard conversation.
        return # Leave transactional state empty.
    _wizard_lesson_definition = rendered # Retain the displayed terms independently from the wizard's authoritative persistent quote.
    _menu.present_encounter(rendered) # Reuse the native accept/decline controls for explicit paid consent.

func _leave_wizard_lesson() -> void: # Decline a lesson without ending the surrounding wizard conversation.
    _wizard_lesson_definition.clear() # Release only the temporary rendered transaction terms; keep the wizard's stable quote for later.
    _menu.show_response("Another time, perhaps. Magic is best learned willingly.") # Acknowledge refusal without affection or inventory changes.
    _menu.present_choices(_choices_for(), false) # Restore all normal root topics plus the still-available lesson action.

func _resolve_wizard_lesson(accepted: bool) -> void: # Settle wizard teaching separately from radiant event completion.
    if _wizard_lesson_definition.is_empty(): return # Reject stale accept/decline signals after the teaching submenu has closed.
    if not _speaker_valid(): # Revalidate the same actor constraints used by ordinary dialogue.
        close_dialogue() # Release conversation ownership without charging an unavailable player or teacher.
        return # Stop before touching inventory or learned state.
    if not accepted: # Keep refusal inside the current conversation.
        _leave_wizard_lesson() # Preserve the stored offer for a later decision from the same wizard.
        return # Avoid any payment or ability mutation.
    var inventory: PlayerInventory = _player.get_node("PlayerInventory") as PlayerInventory # Resolve authoritative physical coin ownership.
    var outcome: Dictionary = WizardLessonService.accept(_speaker, _player_caster(), inventory) # Charge and learn atomically through the dedicated teaching service.
    if not outcome.success: # Keep unsuccessful purchases non-destructive and readable.
        if outcome.get("refresh", false): # Replace a spell the player learned elsewhere between quote and consent.
            _wizard_lesson_definition.clear() # Release stale displayed terms before preparing a fresh unlearned lesson.
            _open_wizard_lesson() # Show the replacement spell and its exact price without charging for duplicate knowledge.
        else:
            _menu.show_response(str(outcome.message)) # Explain insufficient money or another safe settlement failure while preserving the same quote.
        return # Keep the player in control of the pending decision.
    var success_text: String = str(_wizard_lesson_definition.get("success", outcome.message)) # Preserve the authored teaching completion line before clearing temporary state.
    _wizard_lesson_definition.clear() # Make stale acceptance impossible after irreversible learning succeeds.
    OddityHaptics.pattern([[0.2, 0.0, 0.1], [0.35, 0.1, 0.1], [0.55, 0.2, 0.12], [0.8, 0.45, 0.22]], -1, true) # A lesson takes.
    _menu.present_encounter_result(success_text) # Confirm permanent learning before the player dismisses the conversation.

func _housing_city() -> CitySpace:
    var travel: CityTravel = get_node_or_null("../CityTravel") as CityTravel
    return travel.active if travel != null else null

func _open_housing() -> void:
    var offer: Dictionary = CityHousing.prepare(_speaker, _housing_city())
    if offer.has("message"):
        _menu.show_response(String(offer.message))
        _menu.present_choices(_choices_for(), false)
    elif not offer.is_empty():
        _housing_quote = offer
        _menu.present_encounter(offer)

func _leave_housing() -> void:
    _housing_quote.clear()
    _menu.show_response("Return When You Are Ready.")
    _menu.present_choices(_choices_for(), false)

func _resolve_housing(accepted: bool) -> void:
    if not _speaker_valid():
        close_dialogue()
        return
    if not accepted:
        _leave_housing()
        return
    var result: Dictionary = CityHousing.buy(_speaker, _housing_city(), _player.get_node("PlayerInventory") as PlayerInventory, _housing_quote)
    if not result.success:
        _menu.show_response(String(result.message))
        return
    _housing_quote.clear()
    OddityHaptics.pattern([[0.4, 0.5, 0.12], [0.0, 0.0, 0.06], [0.5, 0.6, 0.12], [0.0, 0.0, 0.06], [0.8, 0.9, 0.3]], -1, true) # A home changes hands.
    _menu.present_encounter_result(String(result.message))

func _show_shop(message: String = "Choose Something From My Wares.") -> void:
    _shopping = true
    _shop_quote.clear()
    _menu.show_response(message)
    _menu.present_choices(ShopService.choices(_speaker), true, SettlementBusinesses.title(ShopService.kind(_speaker)))

func _leave_shop() -> void:
    _shopping = false
    _shop_quote.clear()
    _menu.show_response(_opening_line)
    _menu.present_choices(_choices_for(), false)

func _resolve_shop(accepted: bool) -> void:
    if _shop_quote.is_empty(): return
    if not _speaker_valid():
        close_dialogue()
        return
    if not accepted:
        _show_shop()
        return
    var outcome: Dictionary = ShopService.buy(_speaker, _player.get_node("PlayerInventory") as PlayerInventory, _shop_quote)
    if outcome.success:
        _deal_rumble()
        _show_shop(String(outcome.message))
    else: _menu.show_response(String(outcome.message))

func _deal_rumble() -> void: # Coins and goods landing in the pack.
    OddityHaptics.pattern([[0.6, 0.0, 0.04], [0.0, 0.0, 0.04], [0.45, 0.0, 0.04], [0.0, 0.0, 0.04], [0.55, 0.3, 0.09]], -1, true)

func _resolve_encounter(accepted: bool) -> void: # Apply explicit consent exactly once before releasing or continuing the conversation.
    if not _housing_quote.is_empty():
        _resolve_housing(accepted)
        return
    if _shopping:
        _resolve_shop(accepted)
        return
    if not _bounty_definition.is_empty(): # Keep local hunts and rewards independent from radiant inventory exchanges.
        _resolve_bounty(accepted) # Route the shared native controls to this original speaker's contract.
        return # Emit no unrelated radiant event completion for a bounty action.
    if not _adventure_definition.is_empty(): # Keep player-party recruitment outside radiant inventory and event settlement.
        _resolve_adventure_invitation(accepted) # Route shared decision controls to the pending party invitation.
        return # Never emit radiant event completion for ordinary recruitment.
    if not _wizard_lesson_definition.is_empty(): # Keep wizard teaching outside radiant inventory/event settlement.
        _resolve_wizard_lesson(accepted) # Route the shared native decision buttons to the active normal-conversation transaction.
        return # Never emit radiant event completion for a wizard lesson.
    if _encounter_definition.is_empty() or _encounter_accepted: # Reject stale buttons after a friendly exchange has completed.
        return # Avoid duplicate gifts, purchases, payments or hostility.
    if not _speaker_valid(): # Revalidate combat, death, range and streaming at the moment of selection.
        close_dialogue() # Treat an invalid pending conversation as cancellation.
        return # Do not mutate unavailable actors or player inventory.
    if not accepted: # Preserve all goods and affection when the player refuses.
        close_dialogue() # Route refusal through ordinary conversation cleanup and event scheduling.
        return # Leave the stored quote unused while the actor departs.
    var npc: Villager = _speaker # Preserve the accepted actor across menu cleanup.
    var inventory: PlayerInventory = _player.get_node("PlayerInventory") as PlayerInventory # Resolve the authoritative player-owned inventory.
    var outcome: Dictionary = RadiantOfferService.accept(npc, inventory) # Settle the stored quote with full stock, payment and weight validation.
    if not outcome.success: # Keep a failed exchange pending without charging or granting anything.
        _menu.show_response(outcome.message) # Explain missing payment, stock or carrying capacity in the actual menu.
        return # Allow a peaceful refusal or a later valid retry.
    if outcome.get("hostile", false): # Resume accepted battle challenges immediately.
        OddityHaptics.pulse(0.5, 0.8, 0.3, -1, true)
        _encounter_definition.clear() # Suppress the ordinary-close refusal callback during explicit battle resolution.
        close_dialogue() # Restore gameplay before the hostile actor's next combat update.
        encounter_resolved.emit(npc, true) # Report the accepted battle once to the director.
        return # Avoid holding an already hostile actor behind a confirmation screen.
    _encounter_accepted = true # Keep a successful friendly transaction immune to repeated button presses.
    _deal_rumble()
    _menu.present_encounter_result(str(_encounter_definition.get("success", outcome.message))) # Show the authored result or factual local information before goodbye.

func refresh_prompts() -> void: # Rewrites the talk hint in the selected prompt family.
    _prompt.text = OddityManifest.interact_prompt("Talk")

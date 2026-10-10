extends CanvasLayer # Present the authored conversation through editor-defined controls.
class_name DialogueMenu # Keep presentation separate from world targeting and conversation state.

signal topic_selected(topic: String) # Report the player's authored response selection.
signal encounter_selected(accepted: bool) # Report explicit consent for a spontaneous event or transactional conversation choice.
signal close_requested # Report an explicit goodbye request.
signal branch_back_requested # Return to the preceding casual conversation subject.

@onready var _shade: Control = $Shade # Own the modal backdrop and conversation panel.
@onready var _panel: PanelContainer = $Shade/Margins/Center/Panel # Resize the editor-authored panel with the viewport.
@onready var _title: Label = $Shade/Margins/Center/Panel/Scroll/Content/Title # Display the speaker's identity.
@onready var _response: Label = $Shade/Margins/Center/Panel/Scroll/Content/Response # Display plain text without interpreting world names as markup.
@onready var _topics: VBoxContainer = $Shade/Margins/Center/Panel/Scroll/Content/Topics # Retain authored keyboard and controller focus targets.
@onready var _encounter: VBoxContainer = $Shade/Margins/Center/Panel/Scroll/Content/Encounter # Own the authored explicit decision choices.
@onready var _accept: Button = $Shade/Margins/Center/Panel/Scroll/Content/Encounter/Accept # Display the decision consent choice.
@onready var _decline: Button = $Shade/Margins/Center/Panel/Scroll/Content/Encounter/Decline # Display the peaceful refusal choice.
@onready var _goodbye: Button = $Shade/Margins/Center/Panel/Scroll/Content/Goodbye # Provide an explicit conversation exit.

@onready var _navigation: HBoxContainer = $Shade/Margins/Center/Panel/Scroll/Content/Navigation # Retain scene-authored page and path controls.
@onready var _previous: Button = $Shade/Margins/Center/Panel/Scroll/Content/Navigation/Previous # Navigate to an earlier topic page.
@onready var _next: Button = $Shade/Margins/Center/Panel/Scroll/Content/Navigation/Next # Navigate to further casual subjects.
@onready var _back: Button = $Shade/Margins/Center/Panel/Scroll/Content/Navigation/Back # Return through the conversation path.
@onready var _path_label: Label = $Shade/Margins/Center/Panel/Scroll/Content/Path # Show the current question and page position.
var _choices: Dictionary = {} # Retain only the current authored choice set.
var _visible_topics: Array[String] = [] # Map reusable scene-authored buttons to this page's identifiers.
var _page: int = 0 # Retain the active page without allocating additional UI nodes.
var _can_go_back: bool = false # Expose path navigation only inside a casual branch.
var _heading: String = "Conversation Topics" # Name the current choice group.

func _ready() -> void: # Connect scene-authored buttons once.
    for index: int in range(_topics.get_child_count()): # Wire the fixed editor-authored choice slots once.
        var button: Button = _topics.get_child(index) as Button # Resolve the reusable native focus target.
        button.pressed.connect(_choose.bind(index)) # Bind a stable slot rather than capturing changing topic values.
    _previous.pressed.connect(_change_page.bind(-1)) # Navigate backward without changing the NPC reply.
    _next.pressed.connect(_change_page.bind(1)) # Expose more subjects without constructing new controls.
    _back.pressed.connect(func() -> void: branch_back_requested.emit()) # Delegate conversation history to the controller.
    _accept.pressed.connect(func() -> void: encounter_selected.emit(true)) # Require an explicit acceptance button press.
    _decline.pressed.connect(func() -> void: encounter_selected.emit(false)) # Route refusal through the active decision owner.
    _goodbye.pressed.connect(func() -> void: close_requested.emit()) # Route the exit through conversation cleanup.
    get_viewport().size_changed.connect(_resize) # Adapt the panel only when viewport dimensions change.
    _resize() # Apply the initial viewport constraints.
    _shade.hide() # Start with ordinary gameplay visible.

func present(title: String, response: String) -> void: # Open the menu with the resolved speaker and initial line.
    _topics.show() # Restore ordinary conversation topics after a transactional decision.
    _encounter.hide() # Hide decision-only consent choices for normal conversations.
    _goodbye.text = "Goodbye" # Restore the ordinary exit label after transaction confirmation.
    _goodbye.show() # Restore the ordinary conversation exit.
    _title.text = title # Show the actual species and occupation.
    _response.text = response # Present the first authored NPC response.
    _shade.show() # Reveal the modal controls.
    present_choices(DialoguePaths.choices(), false) # Start with the first page of all authored casual subjects.

func show_response(response: String) -> void: # Replace the NPC's line while keeping the chosen button focused.
    _response.text = response # Present the newly expanded phrase.

func dismiss() -> void: # Release the visible conversation interface.
    _shade.hide() # Restore an unobstructed game view.

func _resize() -> void: # Fit the panel within the current viewport margins.
    _panel.custom_minimum_size.x = minf(640.0, maxf(0.0, get_viewport().get_visible_rect().size.x - 32.0)) # Keep the menu readable on smaller windows.
    _panel.custom_minimum_size.y = minf(460.0, maxf(0.0, get_viewport().get_visible_rect().size.y - 32.0)) # Allow scrolling instead of overflowing short windows.

func present_encounter(definition: Dictionary) -> void: # Replace ordinary topics with an explicit transaction or event decision.
    if definition.has("title"): # Use a supplied natural speaker role when present.
        _title.text = definition.title # Display an authored transaction identity.
    _response.text = definition.opening # Show the authored invitation or offer.
    _accept.text = definition.accept # Explain the exact effect the player is agreeing to.
    _decline.text = definition.decline # Keep a peaceful refusal clearly available.
    _topics.hide() # Avoid mixing normal topics with an unresolved decision.
    _navigation.hide() # Keep casual path controls outside the consent flow.
    _path_label.hide() # Hide ordinary topic breadcrumbs during the decision.
    _goodbye.hide() # Use the explicit refusal button while a decision is pending.
    _encounter.show() # Reveal the editor-authored consent controls.
    _decline.grab_focus() # Require a deliberate selection before agreeing.

func present_encounter_result(message: String) -> void: # Confirm a completed friendly transaction before releasing the speaker.
    _response.text = message # Display the completed outcome before goodbye.
    _encounter.hide() # Remove acceptance controls once state has already changed.
    _navigation.hide() # Keep ordinary path controls out of the completion screen.
    _path_label.hide() # Keep the completion state visually separate from casual topics.
    _topics.hide() # Prevent stale topic activation after an irreversible transaction.
    _goodbye.text = "Thank You. Goodbye" # Give the player a clear acknowledgement and exit.
    _goodbye.show() # Reveal the authored exit button for completion.
    _goodbye.grab_focus() # Support immediate keyboard and controller acknowledgement.

func present_choices(choices: Dictionary, can_go_back: bool, heading: String = "Conversation Topics") -> void: # Render a bounded native button page for a casual conversation path.
    _choices = choices.duplicate() # Retain an isolated current option set.
    _page = 0 # Begin each newly selected path at its first choice.
    _can_go_back = can_go_back # Retain the controller's path availability.
    _heading = heading # Describe the subject the player is currently exploring.
    _encounter.hide() # Leave a declined or cancelled transactional submenu before restoring normal conversation.
    _goodbye.text = "Goodbye" # Restore the standard exit after returning from a non-final transaction.
    _goodbye.show() # Keep an ordinary conversation exit available beside restored topics.
    _topics.show() # Restore ordinary choices when moving between casual branches.
    _path_label.show() # Restore the topic and pagination label.
    _render_choices() # Reuse the existing editor-authored controls.

func _render_choices() -> void: # Update only the reusable buttons when choices or pages change.
    _visible_topics.clear() # Release the preceding page's slot identifiers.
    var identifiers: Array = _choices.keys() # Preserve authored question order.
    var slots: int = _topics.get_child_count() # Use the actual editor-authored page capacity.
    var pages: int = maxi(1, ceili(float(identifiers.size()) / float(slots))) # Resolve the available page count.
    _page = clampi(_page, 0, pages - 1) # Keep navigation inside the current choice set.
    for index: int in range(slots): # Update each existing native button.
        var button: Button = _topics.get_child(index) as Button # Resolve the stable focus and signal owner.
        var choice: int = _page * slots + index # Resolve this slot's current option index.
        button.visible = choice < identifiers.size() # Hide unused slots on short pages and branches.
        if button.visible: # Label only an available authored choice.
            var topic: String = str(identifiers[choice]) # Retain the stable conversation identifier.
            _visible_topics.append(topic) # Map a button press to this page's actual question.
            button.text = str(_choices[topic]) # Display the authored player phrase with readable words.
    _previous.visible = _page > 0 # Offer earlier pages only when one exists.
    _next.visible = _page < pages - 1 # Offer further pages only when subjects remain.
    _back.visible = _can_go_back # Offer parent navigation only inside an active path.
    _navigation.visible = _previous.visible or _next.visible or _back.visible # Hide empty navigation rows.
    _path_label.text = "%s · %d / %d" % [_heading, _page + 1, pages] # Orient the player inside a large topic catalogue.
    if not _visible_topics.is_empty(): # Focus a visible native choice after changing paths or pages.
        (_topics.get_child(0) as Button).grab_focus() # Keep keyboard and controller selection immediately available.

func _choose(index: int) -> void: # Resolve the current identifier of a reusable button slot.
    if _topics.is_visible_in_tree() and index >= 0 and index < _visible_topics.size(): # Ignore stale or hidden choice signals during transactional decisions.
        topic_selected.emit(_visible_topics[index]) # Report the actual currently displayed authored question.

func _change_page(direction: int) -> void: # Navigate casual subjects without advancing dialogue content.
    if not _topics.is_visible_in_tree(): # Keep explicit consent independent of casual pagination.
        return # Ignore stale navigation signals outside ordinary dialogue.
    _page += direction # Move within the current authored choice set.
    _render_choices() # Clamp the requested page and update existing focus targets.

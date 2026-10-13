extends Control # Presents save summaries through editor-authored native controls.
class_name MenuSaveBrowser # Separates browser interaction from scene transitions.

signal load_requested(entry: Dictionary) # Transfers one selected identity to the owning menu.
signal closed # Returns focus to the owning menu.
signal refresh_requested # Refreshes verified summaries after deletion.

@onready var _profiles: OptionButton = $Layout/Profiles # Filters saved points by playthrough.
@onready var _list: ItemList = $Layout/Body/Saves # Owns scrollable keyboard and controller selection.
@onready var _details: Label = $Layout/Body/Preview/Details # Displays actual saved gameplay facts.
@onready var _image: TextureRect = $Layout/Body/Preview/Image # Displays an available manual-save preview.
@onready var _load: Button = $Layout/Actions/Load # Confirms the chosen saved point.
@onready var _delete: Button = $Layout/Actions/Delete # Requests deliberate selected-save deletion.
@onready var _confirm: ConfirmationDialog = $DeleteConfirmation # Owns deletion consent and cancellation.
var _entries: Array[Dictionary] = [] # Retains immutable summaries from the joined catalogue job.
var _filtered: Array[Dictionary] = [] # Maps visible rows to exact verified file identities.
var _pending_delete: Dictionary = {} # Retains only the identity explicitly shown in the dialog.

func _ready() -> void: # Connects the editor-authored browser actions once.
    _profiles.item_selected.connect(_filter) # Applies a newly selected playthrough filter.
    _list.item_selected.connect(_select) # Updates the preview and available commands.
    _list.item_activated.connect(_activate) # Allows double-click or native list confirmation to load.
    _load.pressed.connect(_request_load) # Routes button activation through the same guard.
    _delete.pressed.connect(_request_delete) # Opens a named deletion confirmation.
    $Layout/Actions/Back.pressed.connect(closed.emit) # Returns without touching save data.
    _confirm.confirmed.connect(_delete_confirmed) # Deletes only after deliberate consent.
    _confirm.canceled.connect(_restore_focus) # Returns keyboard and controller focus after refusal.

func present(entries: Array[Dictionary]) -> void: # Rebuilds the view only after catalogue results are safe to read.
    _entries = entries # Retains the lightweight verified summaries.
    _profiles.clear() # Removes stale profile filters.
    _profiles.add_item("All Playthroughs") # Offers a single combined newest-first view.
    _profiles.set_item_metadata(0, "") # Stores a sentinel for the combined view.
    var seen: Dictionary = {} # Keeps playthrough names distinct by directory identity.
    for entry: Dictionary in _entries: # Builds one filter per saved playthrough.
        if seen.has(entry.folder): continue # Avoids duplicate filters for several saved points.
        seen[entry.folder] = true # Records the actual playthrough identity.
        _profiles.add_item(str(entry.name)) # Presents the saved readable profile name.
        _profiles.set_item_metadata(_profiles.item_count - 1, entry.folder) # Retains the exact filter destination.
    _filter(0) # Opens the complete save list without stale selection.
    _list.grab_focus() # Gives keyboard and controller users immediate list navigation.

func _filter(index: int) -> void: # Rebuilds rows for the selected playthrough.
    _filtered.clear() # Clears stale row identities.
    _list.clear() # Clears the authored native list.
    var folder: String = str(_profiles.get_item_metadata(index)) # Resolves the selected profile filter.
    for entry: Dictionary in _entries: # Visits the joined catalogue in newest-first order.
        if not folder.is_empty() and entry.folder != folder: continue # Keeps unrelated profiles outside this view.
        _filtered.append(entry) # Retains one exact identity per visible row.
        var stamp: String = Time.get_datetime_string_from_unix_time(int(entry.modified)).replace("T", " ") # Shows the saved file timestamp in a consistent form.
        _list.add_item("%s  —  %s  —  %s" % [entry.name, "Current" if entry.slot == "current" else "Quick" if entry.slot == "quick" else "Manual", stamp]) # Keeps file paths out of ordinary row labels.
        if not entry.valid: _list.set_item_custom_fg_color(_list.item_count - 1, Color(0.6, 0.4, 0.4)) # Marks unusable files while keeping deletion available.
    _load.disabled = true # Prevents stale activation before a row is selected.
    _delete.disabled = true # Requires an explicit selected identity.
    _details.text = "No Saved Games" if _filtered.is_empty() else "Select A Saved Game" # Explains empty or unselected state.
    _image.texture = null # Clears the previous preview before selection.
    if not _filtered.is_empty(): # Provides predictable initial selection for nonempty views.
        _list.select(0) # Selects the newest visible saved point.
        _select(0) # Presents its actual availability and details.

func _selected() -> Dictionary: # Resolves the native selection without trusting stale indices.
    var rows: PackedInt32Array = _list.get_selected_items() # Reads the currently highlighted native row.
    if rows.is_empty() or rows[0] >= _filtered.size(): return {} # Rejects empty or stale list selections.
    return _filtered[rows[0]] # Returns the exact catalogue-owned identity.

func _select(_index: int) -> void: # Presents one save without loading the world.
    var entry: Dictionary = _selected() # Resolves the current safe selection.
    if entry.is_empty(): return # Leaves empty views unavailable.
    _details.text = "%s\n\n%s" % [entry.name, entry.details] # Displays profile identity and verified saved facts.
    _load.disabled = not bool(entry.valid) # Keeps invalid files out of gameplay transitions.
    _delete.disabled = false # Allows deliberate cleanup of unusable saves.
    _image.texture = null # Removes any stale thumbnail from the preceding row.
    var path: String = str(entry.folder).path_join(str(entry.slot) + ".png") # Resolves the optional matching preview.
    if FileAccess.file_exists(path): # Tolerates legacy saves without screenshots.
        var image: Image = Image.load_from_file(path) # Decodes only the selected image rather than the entire catalogue.
        if image != null and not image.is_empty(): _image.texture = ImageTexture.create_from_image(image) # Uses native aspect-preserving preview rendering.

func _activate(_index: int) -> void: # Routes native list activation through the selected-save guard.
    _request_load() # Shares keyboard, double-click, and button behavior.

func _request_load() -> void: # Emits only a usable selected saved point.
    var entry: Dictionary = _selected() # Resolves the exact selected identity.
    if not entry.is_empty() and bool(entry.valid): load_requested.emit(entry) # Leaves invalid files untouched.

func _request_delete() -> void: # Makes the exact selected deletion reviewable.
    _pending_delete = _selected().duplicate() # Retains the displayed identity independently from later focus changes.
    if _pending_delete.is_empty(): return # Requires deliberate selection before confirmation.
    _confirm.dialog_text = "Delete This Save From %s?\nIts Recovery Backup Will Also Be Deleted.\nOther Saves Will Be Kept." % _pending_delete.name # Describes the bounded deletion clearly.
    _confirm.popup_centered() # Uses native modal focus and controller navigation.

func _delete_confirmed() -> void: # Applies only the explicitly displayed save deletion.
    var result: Error = MenuSaveCatalogue.remove_entry(_pending_delete) # Uses constrained file identities and recovery cleanup.
    _pending_delete.clear() # Makes repeated confirmation harmless.
    if result != OK: _details.text = "Could Not Delete Every Selected Save File" # Reports partial disk failures honestly.
    refresh_requested.emit() # Rebuilds availability from actual remaining files.

func _restore_focus() -> void: # Returns navigation ownership after declining a modal action.
    _pending_delete.clear() # Releases unused deletion identity.
    _list.grab_focus() # Restores native list navigation.

func navigate(event: InputEvent) -> bool: # Handles the project's controller actions without replacing native keyboard navigation.
    if _confirm.visible: return false # Leaves native modal confirmation in charge.
    if event.is_action_pressed("Button_B") or event.is_action_pressed("ui_cancel"): # Provides a consistent return route.
        closed.emit() # Restores the owning menu without loading anything.
        return true # Claims the cancel event.
    if event.is_action_pressed("Button_A"): # Activates whichever native control owns controller focus.
        var focus: Control = get_viewport().gui_get_focus_owner() # Reads current browser navigation ownership.
        if focus is Button: (focus as Button).pressed.emit() # Activates the focused action rather than always loading.
        elif focus == _list: _request_load() # Loads only when the save list owns selection.
        elif focus == _profiles: _profiles.show_popup() # Allows controller access to playthrough filtering.
        return true # Keeps confirmation out of lower gameplay handlers.
    return false # Leaves remaining navigation to native controls.

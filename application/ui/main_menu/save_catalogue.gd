extends RefCounted # Scans detached save files without starting the world.
class_name MenuSaveCatalogue # Owns bounded file inspection and safe playthrough destinations.

const ROOT: String = "user://saves" # Retains compatibility with existing save locations.
var entries: Array[Dictionary] = [] # Publishes summaries after the worker is joined.
var _root: String = ROOT # Retains the scan destination independently from deletion constraints.

func _init(scan_root: String = ROOT) -> void: # Supports isolated catalogue fixtures without changing production destinations.
    _root = scan_root # Keeps each job bound to its explicitly supplied scan root.

func run() -> void: # Performs catalogue validation outside the menu frame loop.
    entries.clear() # Starts a fresh privately owned scan.
    _scan_folder(_root, "Original Playthrough") # Includes saves created before title-menu support.
    var sessions: DirAccess = DirAccess.open(_root.path_join("playthroughs")) # Opens the separate playthrough collection.
    if sessions != null: # Tolerates a first launch without any sessions.
        for directory: String in sessions.get_directories(): # Enumerates only direct playthrough directories.
            if directory.is_valid_identifier(): # Rejects ambiguous or unsafe directory identities.
                _scan_folder(_root.path_join("playthroughs").path_join(directory), directory) # Inspects each isolated playthrough.
    entries.sort_custom(_newest_first) # Makes Continue and the browser share newest-first ordering.

func _scan_folder(folder: String, fallback_name: String) -> void: # Builds summaries from verified saves and their recovery copies.
    var directory: DirAccess = DirAccess.open(folder) # Resolves one isolated save directory.
    if directory == null: return # Treats missing directories as an empty catalogue.
    var title: String = fallback_name # Uses a stable legacy name when no profile exists.
    var profile: ConfigFile = ConfigFile.new() # Reads lightweight user-authored playthrough identity.
    if profile.load(folder.path_join("profile.cfg")) == OK: # Loads optional names without deserializing resources.
        title = str(profile.get_value("profile", "name", fallback_name)).left(64) # Bounds the displayed playthrough label.
    var slots: Dictionary = {} # Deduplicates primary and backup files into one browser entry.
    for filename: String in directory.get_files(): # Visits only immediate files in this playthrough.
        var primary: String = filename.trim_suffix(".bak") # Associates recovery files with their primary slot.
        if primary.ends_with(".json") and is_safe_slot(primary.get_basename()): # Rejects temporary and unrelated files.
            slots[primary.get_basename()] = true # Keeps one identity per supported slot.
    for key: Variant in slots: # Validates each independent saved point.
        var slot: String = str(key) # Resolves the safe basename into a typed identity.
        var path: String = folder.path_join(slot + ".json") # Resolves the verified primary file.
        var state: Dictionary = SaveFileJob.read_file(path) # Reuses production semantic validation.
        var recovered: bool = state.is_empty() # Records whether the primary was unavailable.
        if recovered: state = SaveFileJob.read_file(path + ".bak") # Tries existing backup recovery without modifying files.
        if state.is_empty(): # Keeps broken saves visible but unavailable for loading.
            entries.append({"folder":folder,"slot":slot,"name":title,"valid":false,"modified":FileAccess.get_modified_time(path),"details":"Damaged Or Incompatible Save"}) # Preserves user-owned files for deliberate management.
            continue # Stops before inspecting invalid gameplay fields.
        var valid_path: String = path + ".bak" if recovered else path # Uses the file that actually supplied valid state.
        var place: String = "Cave" if state.active_pair != null else "City" if not state.get("city", {}).is_empty() else "Overworld" # Describes the real saved gameplay context.
        var label: String = "Current Save" if slot == "current" else "Quick Save" if slot == "quick" else "Manual Save" # Keeps file identities out of ordinary UI labels.
        var details: String = "%s\n%s\nHealth %.0f / %.0f\nStamina %.0f / %.0f\nMana %.0f / %.0f\nWorld Time %02d:%02d" % [label, place, state.vitals[0], state.vitals[1], state.vitals[2], state.vitals[3], state.vitals[4], state.vitals[5], int(state.time), int(fposmod(float(state.time), 1.0) * 60.0)] # Formats actual saved facts without inventing a character level.
        if recovered: details += "\nRecovered From Backup" # Explains recovery before the player confirms loading.
        entries.append({"folder":folder,"slot":slot,"name":title,"valid":true,"modified":FileAccess.get_modified_time(valid_path),"order":int(state.get("saved_unix_ms", 0)) if int(state.get("saved_unix_ms", 0)) > 0 else FileAccess.get_modified_time(valid_path) * 1000,"details":details}) # Retains only lightweight metadata after validation.

func _newest_first(a: Dictionary, b: Dictionary) -> bool: # Provides deterministic ordering across equal timestamps.
    var first: int = int(a.get("order", int(a.modified) * 1000)) # Uses precise timestamps when available and legacy file time otherwise.
    var second: int = int(b.get("order", int(b.modified) * 1000)) # Resolves the second entry using the same compatibility rule.
    if first == second: return str(a.folder).path_join(str(a.slot)) < str(b.folder).path_join(str(b.slot)) # Uses stable identities to resolve exact ties.
    return first > second # Orders newest saved points first even within one filesystem timestamp interval.

static func is_safe_slot(slot: String) -> bool: # Prevents arbitrary paths from entering load or write APIs.
    return SaveFormat.is_safe_slot(slot) # Reuses scene-independent supported slot constraints.

static func new_playthrough(title: String) -> String: # Creates a separate destination without replacing previous progress.
    var identity: String = "session_%d_%d" % [Time.get_unix_time_from_system() * 1000.0, Time.get_ticks_usec()] # Avoids collisions between rapid new-game requests.
    var folder: String = ROOT.path_join("playthroughs").path_join(identity) # Keeps all session directories beneath the established save root.
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK: return "" # Reports disk failure before changing gameplay state.
    var profile: ConfigFile = ConfigFile.new() # Stores presentation metadata independently from the validated save envelope.
    profile.set_value("profile", "name", title.strip_edges().left(64) if not title.strip_edges().is_empty() else "New Playthrough") # Keeps the user-visible identity bounded and readable.
    if profile.save(folder.path_join("profile.cfg")) != OK: return "" # Rejects incomplete setup while retaining existing saves.
    return folder # Supplies the new destination only after setup succeeds.

static func remove_entry(entry: Dictionary) -> Error: # Removes one exact selected save and its backup after UI confirmation.
    var folder: String = str(entry.get("folder", "")) # Reads only catalogue-supplied identity.
    var slot: String = str(entry.get("slot", "")) # Resolves the selected save basename.
    if not is_safe_slot(slot) or not (folder == ROOT or (folder.get_base_dir() == ROOT.path_join("playthroughs") and folder.get_file().begins_with("session_") and folder.get_file().is_valid_identifier())) or ".." in folder: return ERR_INVALID_PARAMETER # Blocks traversal and unrelated destinations.
    for suffix: String in [".json", ".json.bak", ".png"]: # Deletes recovery and preview alongside the selected save only.
        var path: String = folder.path_join(slot + suffix) # Forms one constrained file destination.
        if FileAccess.file_exists(path): # Skips missing optional files.
            var result: Error = DirAccess.remove_absolute(path) # Applies the explicitly confirmed deletion.
            if result != OK: return result # Reports partial failure without pretending the operation succeeded.
    return OK # Confirms all present selected files were removed.

extends RefCounted # Keep file work independent of the active scene tree.
class_name SaveFileJob # Own one detached snapshot and its serialized file transaction.

var _folder: String # Capture the destination before the worker starts.
var _slot: String # Capture the slot before the worker starts.
var _data: Dictionary # Own encoded primitives with no live gameplay objects.
var error: String = "" # Publish the result only after the task is joined.
var duration_us: int = 0 # Measure worker time separately from frame time.

func _init(destination: String, slot: String, data: Dictionary) -> void: # Transfer exclusive snapshot ownership to this job.
    _folder = destination # Retain the resolved writable destination.
    _slot = slot # Retain the requested file identity.
    _data = data # Retain the already detached state.

func run() -> void: # Serialize and verify private data away from gameplay callbacks.
    var started: int = Time.get_ticks_usec() # Begin the worker timing scope.
    error = write_file(_folder, _slot, _data) # Perform the complete recoverable file transaction.
    duration_us = Time.get_ticks_usec() - started # Publish elapsed worker time after completion.

static func write_file(folder: String, slot: String, data: Dictionary) -> String: # Return an error or an empty successful result.
    var path: String = folder.path_join(slot+".json") # Select the target and temporary file names.
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK: return ("Cannot create save folder.") # Ensure the destination exists before opening a file.
    var file: FileAccess = FileAccess.open(path+".tmp",FileAccess.WRITE) # Create the temporary file without truncating the current slot.
    if file == null: return ("Cannot write save file.") # Preserve the installed slot when opening fails.
    file.store_string(JSON.stringify(data)) # Serialize only the worker-owned primitive snapshot.
    file.flush() # Flush buffered data before verifying the temporary file.
    var write_error: Error = file.get_error() # Capture the write result before closing the handle.
    file.close() # Close the writer before opening the verification reader.
    if write_error != OK: return ("Save write failed; previous save retained.") # Retain the previous save after a disk write failure.
    if not read_file(path+".tmp").is_empty(): # Verify the completed temporary file before installing it.
        # Only rotate a verified previous save, retaining recovery when the main file is damaged.
        if not read_file(path).is_empty(): # Rotate only a verified previous primary into recovery storage.
            if FileAccess.file_exists(path+".bak"): DirAccess.remove_absolute(path+".bak") # Remove the previous backup only when a valid replacement exists.
            if DirAccess.rename_absolute(path,path+".bak") != OK: return ("Cannot back up previous save.") # Retain the primary when recovery rotation fails.
        if DirAccess.rename_absolute(path+".tmp",path) != OK: return ("Cannot install save; backup retained.") # Install the verified snapshot through a same-directory rename.
        return "" # Report successful atomic installation to the scene owner.
    return "Save verification failed; previous save retained." # Preserve the last usable slot on verification failure.

static func read_file(path: String) -> Dictionary: # Read and validate save files independently of gameplay nodes.
    var file: FileAccess = FileAccess.open(path,FileAccess.READ) # Open a separate reader for each private validation pass.
    if file == null or file.get_length() > SaveFormat.MAX_FILE_BYTES: return {} # Reject unavailable or oversized files before parsing.
    var parser: JSON = JSON.new() # Keep the parser private to this validation call.
    if parser.parse(file.get_as_text()) != OK: return {} # Reject invalid JSON without altering the destination.
    var parsed: Variant = parser.data # Read the validated parser result.
    if not parsed is Dictionary or parsed.get("version") != SaveFormat.VERSION or parsed.get("world_seed") != WorldGenerationIdentity.SEED or not SaveCodec.valid(parsed.get("state")): return {} # Require the supported envelope and bounded codec payload.
    var generation: Variant = parsed.get("generation_version", 1) # Supports legacy envelopes while checking world-generation compatibility.
    if not (generation is int or generation is float) or generation < 1 or generation > WorldGenerationIdentity.REVISION or float(generation) != floorf(float(generation)): return {} # Rejects malformed or newer generation revisions without modifying saves.
    var state: Variant = SaveCodec.decode(parsed.state) # Create private decoded state for semantic validation.
    if not valid_state(state): return {} # Reject structurally valid payloads with invalid gameplay state.
    state["generation_version"] = int(parsed.get("generation_version", 1)) # Marks old terrain saves for safe exterior relocation without discarding progress.
    var stamp: Variant = parsed.get("saved_unix_ms", 0) # Supports precise ordering while retaining legacy save compatibility.
    state["saved_unix_ms"] = int(stamp) if (stamp is int or stamp is float) and is_finite(float(stamp)) and stamp >= 0 and stamp < 9007199254740991 else 0 # Rejects malformed timing metadata without changing validated gameplay.
    return state # Return only a fully verified decoded snapshot.


static func valid_state(s: Variant) -> bool: # Validate a private decoded snapshot without scene access.
    if not s is Dictionary: return false # Reject incompatible or malformed saved state.
    for key in ["position","yaw","pitch","inventory","equipment","vitals","time","time_speed","loot","shrines","starting_pair","active_pair"]: # Validate every persisted entry before accepting the snapshot.
        if not s.has(key): return false # Reject incompatible or malformed saved state.
    if s.has("crouched") and not s.crouched is bool: return false
    var cave_version: Variant = s.get("cave_layout_version", 1)
    if not (cave_version is int or cave_version is float) or (float(cave_version) != 1.0 and float(cave_version) != 2.0): return false
    var vitals_size: int = s.vitals.size() if s.vitals is Array else -1 # Captures the persisted vitals shape once for compatibility checks.
    if not s.position is Vector3 or not s.inventory is Array or not s.equipment is String or not s.vitals is Array or (vitals_size != 6 and vitals_size != 7 and vitals_size != 8) or not s.loot is Dictionary or not s.shrines is Dictionary: return false # Accept legacy vitals arrays plus the current XP-threshold format.
    for n in [s.yaw,s.pitch,s.time,s.time_speed]+s.vitals: # Validate every persisted entry before accepting the snapshot.
        if not (n is int or n is float) or not is_finite(n): return false # Reject incompatible or malformed saved state.
    var world_hours: Variant = s.get("world_hours", 0.0)
    if not (world_hours is int or world_hours is float) or not is_finite(float(world_hours)) or float(world_hours) < 0.0: return false
    if s.time < 0 or s.time >= 24 or s.time_speed < 0 or s.time_speed > DayNightCycle.MAXIMUM_SPEED_MULTIPLIER: return false # Reject incompatible or malformed saved state.
    for i in [0,2,4]: # Validate every persisted entry before accepting the snapshot.
        if s.vitals[i+1] <= 0 or s.vitals[i] < 0 or s.vitals[i] > s.vitals[i+1]: return false # Reject incompatible or malformed saved state.
    if vitals_size >= 7 and s.vitals[6] < 0: return false # Requires non-negative banked XP while allowing valid rollover to exceed the current visible bar cost.
    if vitals_size >= 8 and s.vitals[7] <= 0: return false # Requires a positive persisted XP threshold for current-format saves.
    if not CambellAwakeningState.valid_snapshot(s.get("cambell_awakening", {})): return false
    if not TempleBeacons.valid_snapshot(s.get("temple_beacons", {})): return false
    if s.has("city"): # Validate the optional persisted gameplay field.
        if not s.city is Dictionary: return false # Reject incompatible or malformed saved state.
        if not s.city.is_empty(): # Validate the optional persisted gameplay field.
            for key in ["cell","position","yaw","return_position","return_yaw"]: # Validate every persisted entry before accepting the snapshot.
                if not s.city.has(key): return false # Reject incompatible or malformed saved state.
            if not s.city.cell is Vector2i or not s.city.position is Vector3 or not s.city.return_position is Vector3: return false # Reject incompatible or malformed saved state.
            if not s.city.position.is_finite() or not s.city.return_position.is_finite(): return false # Reject incompatible or malformed saved state.
            if not (s.city.yaw is float or s.city.yaw is int) or not (s.city.return_yaw is float or s.city.return_yaw is int): return false # Reject incompatible or malformed saved state.
            var room = s.city.get("room",{}) # Read the persisted field for semantic validation.
            if not room is Dictionary: return false # Reject incompatible or malformed saved state.
            if not room.is_empty(): # Validate the optional persisted gameplay field.
                if not room.get("house") is String or not (room.house.begins_with("CityHouse_") or room.house == "CityCastle") or "/" in room.house: return false # Reject incompatible or malformed saved state.
                if not room.get("position") is Vector3 or not room.position.is_finite(): return false # Reject incompatible or malformed saved state.
    if s.has("base_vitals"): # Validates permanent maxima independently from temporary effects.
        if not s.base_vitals is Array or s.base_vitals.size() != 3: return false # Requires one permanent maximum per resource.
        for maximum: Variant in s.base_vitals: # Checks each permanent maximum.
            if not (maximum is int or maximum is float) or not is_finite(maximum) or maximum <= 0.0: return false # Rejects malformed maxima.
    if s.has("ingredient_effects"): # Validates optional timed ingredient state for older saves.
        if not s.ingredient_effects is Dictionary: return false # Requires a bounded mapping of known item identities.
        var ingredient_count: int = FantasyFoodCatalogue.ROWS.size() # Start the active-effect bound with separately authored food.
        for family_index: int in range(IngredientCatalogue.get_family_count()): # Count non-food ingredients through the canonical catalogue without allocating combined rows.
            ingredient_count += IngredientCatalogue.get_family_rows(family_index).size() # Include each authored family in the active-effect bound.
        if s.ingredient_effects.size() > ingredient_count: return false # Reject active sets exceeding the complete consumable catalogue.
        for item_id: Variant in s.ingredient_effects: # Checks each saved timer and identity.
            var duration: Variant = s.ingredient_effects[item_id] # Reads the remaining duration.
            if not item_id is String or IngredientStatBoosts.get_effect(StringName(item_id)).is_empty(): return false # Rejects unknown ingredients.
            if not (duration is int or duration is float) or not is_finite(duration) or duration <= 0.0 or duration > float(IngredientStatBoosts.get_effect(StringName(item_id))["duration"]): return false # Rejects invalid timers.
    if not SkillProgression.valid_snapshot(s.get("skills", {})): return false
    if not MagicSave.valid(s.get("magic", {})): return false # Validate optional player magic while accepting legacy saves.
    if not ExplorationRecord.valid_snapshot(s.get("exploration", {})): return false # Validate optional map knowledge while accepting legacy saves.
    if not BountySave.valid_snapshot(s.get("bounties", {})): return false # Validate accepted hunt, return and paid states while accepting older saves.
    if not LocketStoryState.valid_snapshot(s.get("locket_story", {})): return false # Reject malformed story progress before replacing any live records.
    var awakening: Dictionary = s.get("cambell_awakening", {})
    if not awakening.is_empty():
        var locket: LocketStoryState = LocketStoryState.new()
        locket.restore(s.get("locket_story", {}))
        if locket.royal.stage != RoyalPermissionState.Stage.PERMITTED: return false
        for identity: String in awakening.temples:
            if not s.get("temple_beacons", {}).has(identity): return false
        if awakening.first_point != s.temple_beacons[awakening.temples[0]]: return false
    for stack in s.inventory: # Validate every persisted entry before accepting the snapshot.
        if not stack is InventoryStack: return false # Reject incompatible or malformed saved state.
    for record in s.loot.values(): # Validate every persisted entry before accepting the snapshot.
        if not record is Dictionary or not record.get("inventory") is LootStorage or not record.get("health") is HealthState: return false # Reject incompatible or malformed saved state.
        if not MagicSave.valid(record.get("magic", {})): return false # Validate persisted NPC mana, learned spells and active statuses.
        if record.has(NpcAdventureCompanion.ROYAL_ASSIGNMENT_KEY) and not record[NpcAdventureCompanion.ROYAL_ASSIGNMENT_KEY] is bool: return false
        if record.has("affection") and not record.affection is AffectionState: return false # Reject incompatible or malformed saved state.
        for field: String in ["question_affection_day", "question_affection_count"]:
            if not record.has(field): continue # Older saves have no conversation rewards yet.
            var value = record[field]
            if not (value is int or value is float) or not is_finite(float(value)) or value < 0 or value != floor(value): return false
            if field == "question_affection_count" and value > DialogueInteraction.DAILY_QUESTION_AFFECTION: return false
        if record.has("npc_id") and not record.npc_id is String: return false # Reject incompatible or malformed saved state.
        if record.has("npc_aggressors"): # Validate the optional persisted gameplay field.
            if not record.npc_aggressors is Dictionary: return false # Reject incompatible or malformed saved state.
            for target in record.npc_aggressors: # Validate every persisted entry before accepting the snapshot.
                if not target is String or not record.npc_aggressors[target] is bool: return false # Reject incompatible or malformed saved state.
        if record.has("npc_affection"): # Validate the optional persisted gameplay field.
            if not record.npc_affection is Dictionary: return false # Reject incompatible or malformed saved state.
            for target in record.npc_affection: # Validate every persisted entry before accepting the snapshot.
                if not target is String or not record.npc_affection[target] is AffectionState: return false # Reject incompatible or malformed saved state.
        if record.has("position") and not record.position is Vector3: return false # Reject incompatible or malformed saved state.
    for key in s.shrines: # Validate every persisted entry before accepting the snapshot.
        var shrine = s.shrines[key] # Read the persisted field for semantic validation.
        if not key is Vector2i or not shrine is Dictionary or shrine.get("id") != key or not shrine.get("position") is Vector3 or not shrine.get("landing") is Vector3 or not shrine.get("title") is String or not (shrine.get("yaw") is float or shrine.get("yaw") is int): return false # Reject incompatible or malformed saved state.
    return (s.starting_pair == null or s.starting_pair is DungeonPairDefinition) and (s.active_pair == null or s.active_pair is DungeonPairDefinition) # Require valid optional dungeon identities.

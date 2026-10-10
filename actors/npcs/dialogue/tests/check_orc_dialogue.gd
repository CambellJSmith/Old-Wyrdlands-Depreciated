extends SceneTree # Verify orc-specific chatter remains strictly additive to shared peasant dialogue.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Require the integrated game composition to compile with the additive catalogue.

func _initialize() -> void: # Wait for normal autoload initialization before exercising dialogue helpers.
    run.call_deferred() # Perform the bounded content regression in the live tree.

func run() -> void: # Verify shared retention, orc additions, contextual variants and shuffled selection.
    assert(GAME != null) # Require all production dialogue classes and game dependencies to compile.
    assert(DialogueOrc.LINES.size() == 50) # Keep complete casual coverage plus all five occupation-specific work variants.
    var extra_total: int = 0 # Count only newly authored orc additions.
    for key: String in DialogueOrc.LINES: # Validate every additive source pool independently.
        var alternatives: Array = DialogueOrc.LINES[key] # Read the immutable authored additions.
        assert(alternatives.size() == 3) # Keep three new orc alternatives in every supported pool.
        extra_total += alternatives.size() # Count concrete authored strings rather than derived combinations.
        var unique: Dictionary[String, bool] = {} # Reject duplicate strings inside an additive pool.
        for text: String in alternatives: # Inspect each authored orc line.
            assert(not text.strip_edges().is_empty() and not unique.has(text)) # Require distinct nonempty alternatives.
            unique[text] = true # Record this addition for duplicate detection.
    assert(extra_total == 150) # Require the complete authored orc expansion to remain present.

    var orc_model_index: int = Villager.MODEL_PATHS.find("res://actors/npcs/villagers/models/orc.glb") # Resolve the real orc model without hard-coding its numeric position.
    assert(orc_model_index >= 0 and Villager.SPECIES[orc_model_index] == "orc") # Preserve the established orc relationship species.
    assert(DialogueContext.dialogue_species_for_model(orc_model_index) == "orc") # Require dialogue identity to remain orc as well.

    var reachable: Dictionary[String, bool] = {} # Track every selectable and follow-up conversation node.
    var pending: Array[String] = [] # Retain a bounded graph traversal queue.
    pending.assign(DialoguePhrases.TOPICS.keys()) # Begin at every root question.
    while not pending.is_empty(): # Traverse all authored follow-up paths.
        var topic: String = pending.pop_back() # Resolve the next question identifier.
        if reachable.has(topic): # Avoid revisiting shared nodes.
            continue # Keep traversal finite.
        reachable[topic] = true # Record this reachable topic.
        for child: String in DialoguePaths.choices(topic): # Follow production conversation edges.
            if child != topic: # Ignore the intentional repeat-this-subject edge.
                pending.append(child) # Visit each actual follow-up.
    assert(reachable.size() == 41) # Match the complete production conversation graph.

    var orc_context: Dictionary = {"species": "orc", "dialogue_species": "orc", "role": "traveller", "affection": 100.0, "clock_time": "19:20", "time_of_day": "evening", "city_name": "Stonewatch", "city_direction": "north", "city_distance": "900 metres"} # Supply complete contextual facts for normal orc chatter.
    var human_context: Dictionary = {"species": "human", "dialogue_species": "human", "role": "traveller", "affection": 100.0, "clock_time": "19:20", "time_of_day": "evening", "city_name": "Stonewatch", "city_direction": "north", "city_distance": "900 metres"} # Mirror the same facts for a peasant/shared speaker.
    for topic: String in reachable: # Verify every normal conversation path uses an additive pool for orcs.
        var orc_key: String = DialoguePhrases.reply_key(topic, orc_context) # Resolve production contextual selection for an orc.
        assert(orc_key.begins_with(DialoguePhrases.ORC_ADDITIVE_PREFIX)) # Reject any orc path that replaces or skips the shared pool.
        var shared_key: String = orc_key.trim_prefix(DialoguePhrases.ORC_ADDITIVE_PREFIX) # Recover the exact shared contextual pool.
        var shared_lines: Array = DialoguePhrases.lines(shared_key) # Read the unchanged peasant/general alternatives.
        var extra_lines: Array = DialogueOrc.LINES.get("orc_" + shared_key, []) # Read the matching orc additions.
        var combined_lines: Array = DialoguePhrases.lines(orc_key) # Materialize the production mixed pool.
        assert(not shared_lines.is_empty() and not extra_lines.is_empty()) # Require both halves of the additive contract.
        assert(combined_lines.size() == shared_lines.size() + extra_lines.size()) # Reject replacement, omission or accidental duplication.
        for text: String in shared_lines: # Check every pre-existing peasant/general response.
            assert(combined_lines.has(text)) # Require the shared line to remain available to orcs.
        for text: String in extra_lines: # Check every new orc-specific response.
            assert(combined_lines.has(text)) # Require each addition to join the same shuffle pool.
        var human_key: String = DialoguePhrases.reply_key(topic, human_context) # Resolve the equivalent peasant/general key.
        assert(not human_key.begins_with(DialoguePhrases.ORC_ADDITIVE_PREFIX)) # Ensure orc additions never leak into non-orc selection.
        assert(DialoguePhrases.lines(human_key) == shared_lines) # Keep the peasant/general pool unchanged by the orc expansion.

    var reserved_orc: Dictionary = orc_context.duplicate() # Exercise low-affection greeting composition.
    reserved_orc["affection"] = 40.0 # Select the existing reserved shared pool.
    _assert_additive_key("greeting", reserved_orc, "reserved") # Require reserved peasant lines plus reserved orc additions.
    var friendly_orc: Dictionary = orc_context.duplicate() # Exercise high-affection greeting composition.
    friendly_orc["affection"] = 150.0 # Select the existing friendly shared pool.
    _assert_additive_key("greeting", friendly_orc, "friendly") # Require friendly peasant lines plus friendly orc additions.
    var unknown_orc: Dictionary = {"species": "orc", "dialogue_species": "orc", "role": "traveller", "affection": 100.0, "time_of_day": "night"} # Omit optional city and clock facts deliberately.
    _assert_additive_key("city", unknown_orc, "unknown_city") # Preserve the shared honest geography fallback and add orc alternatives.
    _assert_additive_key("time", unknown_orc, "unknown_time") # Preserve the shared missing-clock fallback and add orc alternatives.
    var current_city_orc: Dictionary = orc_context.duplicate() # Exercise authoritative current-city selection.
    current_city_orc["in_city"] = true # Mark the speaker as already inside the referenced city.
    _assert_additive_key("city", current_city_orc, "current_city") # Mix current-city shared and orc alternatives.

    var work_roles: Dictionary[String, String] = {"camper": "camper", "traveller": "traveller", "city_knight": "guard", "resident": "resident", "homesteader": "resident", "smith": "work"} # Cover every production occupation branch available to orcs.
    for role: String in work_roles: # Exercise occupation-specific contextual pools independently.
        var role_context: Dictionary = orc_context.duplicate() # Retain identical facts aside from occupation.
        role_context["role"] = role # Select the requested production occupation branch.
        _assert_additive_key("work", role_context, work_roles[role]) # Require shared occupation chatter plus matching orc additions.

    var picker: DialogueReplyPicker = DialogueReplyPicker.new() # Exercise the production shuffled bag over a combined pool.
    picker._rng.seed = 9274 # Keep the regression deterministic.
    var mixed_key: String = DialoguePhrases.reply_key("food", orc_context) # Select one representative additive casual pool.
    var mixed_lines: Array = DialoguePhrases.lines(mixed_key) # Read its complete shared-plus-orc alternatives.
    var seen: Dictionary[String, bool] = {} # Track one complete shuffle cycle.
    for index: int in range(mixed_lines.size()): # Consume every alternative once.
        var reply: String = picker.response("food", orc_context) # Select through production reply logic.
        assert(not seen.has(reply)) # Require no repetition until the complete mixed pool is exhausted.
        seen[reply] = true # Record this shared or orc-specific line.
    assert(seen.size() == mixed_lines.size()) # Require the shuffle bag to cover both source catalogues in one cycle.

    print("PASS additive orc dialogue: ", extra_total, " new replies across ", DialogueOrc.LINES.size(), " pools, all shared peasant dialogue retained") # Report the concrete additive coverage.
    quit() # Complete the bounded regression.

func _assert_additive_key(topic: String, context: Dictionary, expected_shared_key: String) -> void: # Verify one contextual branch preserves shared chatter and appends orc flavour.
    var key: String = DialoguePhrases.reply_key(topic, context) # Resolve the production composite identifier.
    assert(key == DialoguePhrases.ORC_ADDITIVE_PREFIX + expected_shared_key) # Require the expected existing contextual branch beneath the additive wrapper.
    var shared_lines: Array = DialoguePhrases.lines(expected_shared_key) # Read the original shared alternatives.
    var extra_lines: Array = DialogueOrc.LINES.get("orc_" + expected_shared_key, []) # Read the authored additions for that branch.
    var combined_lines: Array = DialoguePhrases.lines(key) # Resolve the production mixed pool.
    assert(combined_lines.size() == shared_lines.size() + extra_lines.size()) # Reject replacement or loss of either source pool.

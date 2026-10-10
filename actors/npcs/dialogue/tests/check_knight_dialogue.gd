extends SceneTree # Verify knight-specific chatter remains strictly additive to the shared human dialogue layer.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Require the integrated game composition to compile with the knight catalogue.

func _initialize() -> void: # Wait for normal autoload initialization before exercising dialogue helpers.
    run.call_deferred() # Perform the bounded content regression in the live tree.

func run() -> void: # Verify authored coverage, human retention, contextual variants and shuffled mixed selection.
    assert(GAME != null) # Require all production dialogue classes and game dependencies to compile.
    assert(DialogueKnight.LINES.size() == 50) # Keep complete casual coverage plus all contextual work variants.
    var extra_total: int = 0 # Count only newly authored knight additions.
    for key: String in DialogueKnight.LINES: # Validate every knight source pool independently.
        var alternatives: Array = DialogueKnight.LINES[key] # Read the immutable authored additions.
        assert(alternatives.size() == 3) # Keep three knight alternatives in every supported pool.
        extra_total += alternatives.size() # Count concrete authored strings rather than derived mixed pools.
        var unique: Dictionary[String, bool] = {} # Reject copy-pasted duplicates inside one source pool.
        for text: String in alternatives: # Inspect every authored knight line.
            assert(not text.strip_edges().is_empty() and not unique.has(text)) # Require distinct nonempty alternatives.
            unique[text] = true # Record the addition for duplicate detection.
    assert(extra_total == 150) # Require the complete knight expansion to remain present.

    var knight_model_index: int = Villager.MODEL_PATHS.find("res://actors/npcs/villagers/models/knight.glb") # Resolve the production knight model without hard-coding its index.
    assert(knight_model_index >= 0 and Villager.SPECIES[knight_model_index] == "knight") # Preserve the existing visible class identity.
    assert(DialogueContext.dialogue_class_for_model(knight_model_index) == "knight") # Require the model to select knight flavour.
    assert(DialogueContext.base_dialogue_species_for_model(knight_model_index) == "human") # Keep knights on the shared human dialogue base.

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

    var knight_context: Dictionary = {"species": "human", "relationship_species": "human", "dialogue_class": "knight", "dialogue_species": "knight", "role": "city_knight", "affection": 100.0, "clock_time": "18:40", "time_of_day": "evening", "city_name": "Stonewatch", "city_direction": "north", "city_distance": "700 metres"} # Supply complete factual context for normal knight chatter.
    var human_context: Dictionary = knight_context.duplicate() # Mirror identical facts for a plain human comparison speaker.
    human_context["dialogue_class"] = "human" # Remove knight flavour only.
    human_context["dialogue_species"] = "human" # Preserve compatibility identity for the comparison.
    for topic: String in reachable: # Verify every reachable path combines human and knight content.
        var knight_key: String = DialoguePhrases.reply_key(topic, knight_context) # Resolve production class composition.
        assert(knight_key.begins_with(DialoguePhrases.KNIGHT_ADDITIVE_PREFIX)) # Reject replacement or accidental fallback to human-only chatter.
        var shared_key: String = knight_key.trim_prefix(DialoguePhrases.KNIGHT_ADDITIVE_PREFIX) # Recover the underlying factual human branch.
        var shared_lines: Array = DialoguePhrases.lines(shared_key) # Read every ordinary human alternative.
        var knight_lines: Array = DialogueKnight.LINES.get("knight_" + shared_key, []) # Read matching knight additions.
        var combined_lines: Array = DialoguePhrases.lines(knight_key) # Materialize the production mixed pool.
        assert(not shared_lines.is_empty() and not knight_lines.is_empty()) # Require both layers for every reachable path.
        assert(combined_lines.size() == shared_lines.size() + knight_lines.size()) # Reject omission, replacement or accidental duplication.
        for text: String in shared_lines: # Inspect every human response.
            assert(combined_lines.has(text)) # Require complete shared-line retention for knights.
        for text: String in knight_lines: # Inspect every knight response.
            assert(combined_lines.has(text)) # Require every knight line to join the same mixed pool.
        assert(DialoguePhrases.lines(DialoguePhrases.reply_key(topic, human_context)) == shared_lines) # Keep plain human/peasant dialogue unchanged.

    var reserved: Dictionary = knight_context.duplicate() # Exercise low-affection greeting composition.
    reserved["affection"] = 40.0 # Select the established reserved human branch.
    _assert_additive_key("greeting", reserved, "reserved") # Require reserved human lines plus knight additions.
    var friendly: Dictionary = knight_context.duplicate() # Exercise high-affection greeting composition.
    friendly["affection"] = 150.0 # Select the established friendly human branch.
    _assert_additive_key("greeting", friendly, "friendly") # Require friendly human lines plus knight additions.
    var unknown: Dictionary = {"species": "human", "relationship_species": "human", "dialogue_class": "knight", "dialogue_species": "knight", "role": "city_knight", "affection": 100.0, "time_of_day": "night"} # Deliberately omit optional geography and clock facts.
    _assert_additive_key("city", unknown, "unknown_city") # Preserve the honest human geography fallback plus knight flavour.
    _assert_additive_key("time", unknown, "unknown_time") # Preserve the human missing-clock fallback plus knight flavour.
    var current_city: Dictionary = knight_context.duplicate() # Exercise authoritative city-local selection.
    current_city["in_city"] = true # Mark the knight as already inside the referenced city.
    _assert_additive_key("city", current_city, "current_city") # Mix city-local human and knight alternatives.

    var work_roles: Dictionary[String, String] = {"camper": "camper", "traveller": "traveller", "city_knight": "guard", "resident": "resident", "homesteader": "resident", "marshal": "work"} # Cover every production human work branch.
    for role: String in work_roles: # Exercise occupation-specific knight pools independently.
        var role_context: Dictionary = knight_context.duplicate() # Retain identical facts aside from occupation.
        role_context["role"] = role # Select the requested human base branch.
        _assert_additive_key("work", role_context, work_roles[role]) # Require that factual human work line plus matching knight flavour.

    var picker: DialogueReplyPicker = DialogueReplyPicker.new() # Exercise the production shuffled bag over a combined pool.
    picker._rng.seed = 6317 # Keep the regression deterministic.
    var mixed_key: String = DialoguePhrases.reply_key("stories", knight_context) # Select a representative knight casual pool.
    var mixed_lines: Array = DialoguePhrases.lines(mixed_key) # Read all human and knight alternatives.
    var seen: Dictionary[String, bool] = {} # Track one complete shuffle cycle.
    for index: int in range(mixed_lines.size()): # Consume every alternative once.
        var reply: String = picker.response("stories", knight_context) # Select through production reply logic.
        assert(not seen.has(reply)) # Require no repetition before the complete mixed pool is exhausted.
        seen[reply] = true # Record this human or knight reply.
    assert(seen.size() == mixed_lines.size()) # Require both source layers to participate in the cycle.

    print("PASS additive knight dialogue: ", extra_total, " new replies across ", DialogueKnight.LINES.size(), " pools, all human base dialogue retained") # Report concrete coverage.
    quit() # Complete the bounded regression.

func _assert_additive_key(topic: String, context: Dictionary, expected_shared_key: String) -> void: # Verify one contextual branch remains human-first with knight additions.
    var key: String = DialoguePhrases.reply_key(topic, context) # Resolve the production composite identifier.
    assert(key == DialoguePhrases.KNIGHT_ADDITIVE_PREFIX + expected_shared_key) # Require the expected factual human branch beneath knight flavour.
    var shared_lines: Array = DialoguePhrases.lines(expected_shared_key) # Read the unchanged human alternatives.
    var knight_lines: Array = DialogueKnight.LINES.get("knight_" + expected_shared_key, []) # Read matching knight additions.
    var combined_lines: Array = DialoguePhrases.lines(key) # Resolve the production mixed pool.
    assert(combined_lines.size() == shared_lines.size() + knight_lines.size()) # Reject replacement or loss of either layer.

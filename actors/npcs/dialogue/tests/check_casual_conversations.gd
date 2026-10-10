extends SceneTree # Verify all authored casual paths and randomized reply coverage.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve normal game dependencies before isolated dialogue checks.

func _initialize() -> void: # Wait for autoload initialization.
    run.call_deferred() # Exercise prewritten content and path selection in a live tree.

func run() -> void: # Verify complete graph reachability, contextual expansion and shuffled reply cycles.
    assert(GAME != null) # Require the integrated game composition to compile.
    var reachable: Dictionary[String, bool] = {} # Track authored paths visited from root topics.
    var pending: Array[String] = [] # Retain a bounded graph traversal queue.
    pending.assign(DialoguePhrases.TOPICS.keys()) # Start from every selectable casual subject.
    while not pending.is_empty(): # Traverse only reachable authored follow-up edges.
        var topic: String = pending.pop_back() # Resolve the next path identifier.
        if reachable.has(topic): # Avoid repeat visits through shared subjects.
            continue # Keep traversal finite for future graph extensions.
        reachable[topic] = true # Record the actual reachable conversation node.
        assert(not DialoguePhrases.lines(topic).is_empty()) # Require every selectable topic to have real replies.
        for child: String in DialoguePaths.choices(topic): # Validate both repeat and follow-up options.
            assert(DialoguePaths.LABELS.has(child) or DialoguePhrases.TOPICS.has(child)) # Reject dangling player questions.
            if child != topic: # Exclude the intentional repeat-self choice from recursion.
                pending.append(child) # Visit the authored follow-up path.
    assert(reachable.size() == 41 and DialoguePhrases.TOPICS.size() == 17) # Require all original, new root and follow-up questions to be accessible.
    for label: String in DialoguePaths.LABELS: # Check no authored casual question is orphaned.
        assert(reachable.has(label)) # Keep every authored path accessible through normal choices.
    var ghost_context: Dictionary = {"species": "ghost", "dialogue_species": "ghost", "role": "night_ghost", "affection": 100.0, "clock_time": "23:00", "time_of_day": "night", "city_name": "Stonewatch", "city_direction": "east", "city_distance": "2.0 km"} # Provide complete real-world facts for spectral path selection.
    for topic: String in reachable: # Require every reachable conversation node to have a ghost-authored perspective.
        var ghost_key: String = DialoguePhrases.reply_key(topic, ghost_context) # Resolve production species and context selection.
        assert(ghost_key.begins_with("ghost_") and DialogueGhost.LINES.has(ghost_key)) # Reject accidental fallback to living NPC chatter.
    var reserved_ghost: Dictionary = ghost_context.duplicate() # Exercise low-affection spectral greetings independently.
    reserved_ghost["affection"] = 25.0 # Match the ordinary ghost relationship baseline.
    assert(DialoguePhrases.reply_key("greeting", reserved_ghost) == "ghost_reserved") # Preserve relationship-aware ghost tone.
    var friendly_ghost: Dictionary = ghost_context.duplicate() # Exercise established friendly spectral greetings independently.
    friendly_ghost["affection"] = 150.0 # Represent a strongly positive relationship.
    assert(DialoguePhrases.reply_key("greeting", friendly_ghost) == "ghost_friendly") # Preserve friendly ghost recognition.
    var unknown_ghost: Dictionary = {"species": "ghost", "dialogue_species": "ghost", "role": "night_ghost", "affection": 100.0, "time_of_day": "night"} # Remove optional clock and geography facts deliberately.
    assert(DialoguePhrases.reply_key("city", unknown_ghost) == "ghost_unknown_city") # Require an honest spectral geography fallback.
    assert(DialoguePhrases.reply_key("time", unknown_ghost) == "ghost_unknown_time") # Require an honest spectral clock fallback.
    var current_city_ghost: Dictionary = ghost_context.duplicate() # Exercise a containing-city fact path separately.
    current_city_ghost["in_city"] = true # Mark the speaker as belonging to the authoritative current city context.
    assert(DialoguePhrases.reply_key("city", current_city_ghost) == "ghost_current_city") # Keep spectral city-local phrasing factual.
    var wizard_context: Dictionary = {"species": "human", "dialogue_species": "wizard", "role": "wizard", "affection": 100.0, "clock_time": "14:30", "time_of_day": "afternoon", "city_name": "Stonewatch", "city_direction": "west", "city_distance": "850 metres"} # Preserve human relationship grouping while selecting visible wizard identity.
    for topic: String in reachable: # Require every reachable conversation node to have a wizard-authored perspective.
        var wizard_key: String = DialoguePhrases.reply_key(topic, wizard_context) # Resolve production species and context selection.
        assert(wizard_key.begins_with("wizard_") and DialogueWizard.LINES.has(wizard_key)) # Reject accidental fallback to generic living NPC chatter.
    var reserved_wizard: Dictionary = wizard_context.duplicate() # Exercise low-affection wizard greetings independently.
    reserved_wizard["affection"] = 40.0 # Represent a wizard who distrusts the player.
    assert(DialoguePhrases.reply_key("greeting", reserved_wizard) == "wizard_reserved") # Preserve relationship-aware wizard tone.
    var friendly_wizard: Dictionary = wizard_context.duplicate() # Exercise high-affection wizard greetings independently.
    friendly_wizard["affection"] = 150.0 # Represent a strongly positive wizard relationship.
    assert(DialoguePhrases.reply_key("greeting", friendly_wizard) == "wizard_friendly") # Preserve familiar wizard recognition.
    var unknown_wizard: Dictionary = {"species": "human", "dialogue_species": "wizard", "role": "wizard", "affection": 100.0, "time_of_day": "evening"} # Deliberately omit optional geography and clock facts.
    assert(DialoguePhrases.reply_key("city", unknown_wizard) == "wizard_unknown_city") # Require an honest wizard geography fallback.
    assert(DialoguePhrases.reply_key("time", unknown_wizard) == "wizard_unknown_time") # Require an honest wizard clock fallback.
    var current_city_wizard: Dictionary = wizard_context.duplicate() # Exercise a wizard in an authoritative city context.
    current_city_wizard["in_city"] = true # Mark the wizard as already inside the referenced city.
    assert(DialoguePhrases.reply_key("city", current_city_wizard) == "wizard_current_city") # Keep wizard city-local phrasing factual.
    var king_model_index: int = Villager.MODEL_PATHS.find("res://actors/npcs/villagers/models/king.glb") # Resolve the authored royal model without embedding its numeric index in dialogue logic.
    assert(king_model_index >= 0 and Villager.SPECIES[king_model_index] == "human") # Preserve the existing human relationship classification for kings.
    assert(DialogueContext.dialogue_species_for_model(king_model_index) == "king") # Require the visible royal model to select king-authored chatter.
    var king_context: Dictionary = {"species": "human", "dialogue_species": "king", "role": "king", "affection": 100.0, "clock_time": "11:15", "time_of_day": "morning", "city_name": "Ravenhold", "city_direction": "south", "city_distance": "1.4 km"} # Preserve human relationship grouping while selecting royal authored identity.
    for topic: String in reachable: # Require every reachable conversation node to have a king-authored perspective.
        var king_key: String = DialoguePhrases.reply_key(topic, king_context) # Resolve production species and context selection.
        assert(king_key.begins_with("king_") and DialogueKing.LINES.has(king_key)) # Reject accidental fallback to generic human chatter.
    var reserved_king: Dictionary = king_context.duplicate() # Exercise low-affection royal greetings independently.
    reserved_king["affection"] = 40.0 # Represent a king who distrusts the player.
    assert(DialoguePhrases.reply_key("greeting", reserved_king) == "king_reserved") # Preserve relationship-aware royal tone.
    var friendly_king: Dictionary = king_context.duplicate() # Exercise high-affection royal greetings independently.
    friendly_king["affection"] = 150.0 # Represent a strongly positive royal relationship.
    assert(DialoguePhrases.reply_key("greeting", friendly_king) == "king_friendly") # Preserve familiar royal recognition.
    var unknown_king: Dictionary = {"species": "human", "dialogue_species": "king", "role": "king", "affection": 100.0, "time_of_day": "evening"} # Deliberately omit optional geography and clock facts.
    assert(DialoguePhrases.reply_key("city", unknown_king) == "king_unknown_city") # Require an honest royal geography fallback.
    assert(DialoguePhrases.reply_key("time", unknown_king) == "king_unknown_time") # Require an honest royal clock fallback.
    var current_city_king: Dictionary = king_context.duplicate() # Exercise a king in an authoritative city context.
    current_city_king["in_city"] = true # Mark the king as already inside the referenced city.
    assert(DialoguePhrases.reply_key("city", current_city_king) == "king_current_city") # Keep royal city-local phrasing factual.
    var total: int = 0 # Count the concrete prewritten replies rather than combinatorial claims.
    var pools: Dictionary = {} # Combine pool references only inside this content regression.
    for catalogue: Dictionary in [DialoguePhrases.LINES, DialogueGhost.LINES, DialogueWizard.LINES, DialogueKing.LINES, DialogueEveryday.LINES, DialogueRoadside.LINES, DialogueReflections.LINES]: # Inspect every authored shared and species-specific pool.
        for key: String in catalogue: # Validate all static content identifiers.
            assert(not pools.has(key)) # Reject ambiguous duplicate pool names.
            pools[key] = catalogue[key] # Retain this pool for exhaustive checks.
            total += (catalogue[key] as Array).size() # Count actual authored reply strings.
            var unique: Dictionary[String, bool] = {} # Detect copy-pasted duplicates within a reply cycle.
            for text: String in catalogue[key]: # Inspect every stored prewritten response.
                assert(not text.strip_edges().is_empty() and not unique.has(text)) # Require distinct nonempty authored replies.
                unique[text] = true # Record the reply for this pool.
    assert(total >= 825) # Require all three species-specific catalogues to remain part of the substantial authored conversation library.
    var contexts: Array[Dictionary] = [{}, {"species": "human", "role": "camper", "affection": 100.0, "time_of_day": "morning"}, {"species": "orc", "role": "traveller", "affection": 150.0, "clock_time": "22:00", "time_of_day": "night", "city_name": "Stonewatch", "city_direction": "east", "city_distance": "2.0 km"}, {"species": "orc", "role": "city_knight", "affection": 40.0, "in_city": true, "city_name": "Ravenhold", "time_of_day": "evening"}, unknown_ghost, ghost_context, current_city_ghost, reserved_ghost, friendly_ghost, unknown_wizard, wizard_context, current_city_wizard, reserved_wizard, friendly_wizard, unknown_king, king_context, current_city_king, reserved_king, friendly_king] # Cover shared speakers plus complete ghost, wizard and king contextual variants.
    for context: Dictionary in contexts: # Exercise every path in each supported context.
        var picker: DialogueReplyPicker = DialogueReplyPicker.new() # Use a genuine independent speaker reply sequence.
        picker._rng.seed = 8453 # Keep coverage assertions reproducible.
        for topic: String in reachable: # Test the full accessible path graph.
            var size: int = DialoguePhrases.lines(DialoguePhrases.reply_key(topic, context)).size() # Resolve the real context-specific pool size.
            var previous: String = "" # Track immediate repetition across shuffle rounds.
            for round_index: int in range(3): # Verify complete reply cycles and boundary handling.
                var seen: Dictionary[String, bool] = {} # Track this cycle's selected replies.
                for index: int in range(size): # Consume each contextual pool exactly once.
                    var reply: String = picker.response(topic, context) # Select through production shuffled reply logic.
                    assert(not reply.contains("{") and not reply.contains("}")) # Reject unresolved world or identity substitutions.
                    assert(not seen.has(reply) and (size == 1 or reply != previous)) # Reject duplicates within a cycle and immediate repeats across cycles.
                    seen[reply] = true # Record this cycle's response.
                    previous = reply # Preserve the preceding response at the cycle boundary.
                assert(seen.size() == size) # Require complete prewritten pool coverage before refilling.
    assert(DialoguePaths.choices("invalid_topic").is_empty()) # Reject unsupported paths without exposing new choices.
    print("PASS casual catalogue: ", total, " authored replies including ", DialogueGhost.LINES.size(), " ghost pools, ", DialogueWizard.LINES.size(), " wizard pools and ", DialogueKing.LINES.size(), " king pools, ", reachable.size(), " reachable questions, contextual expansion and complete shuffled cycles") # Report verified concrete content and species-specific coverage.
    quit() # Complete the bounded content regression.

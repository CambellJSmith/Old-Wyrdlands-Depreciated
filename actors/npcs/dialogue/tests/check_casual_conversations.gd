extends SceneTree # Verify every conversational character class uses the human base catalogue plus optional class flavour.

const GAME: PackedScene = preload("res://application/game/game.tscn") # Resolve normal game dependencies before isolated dialogue checks.
const FLAVOURED_CLASSES: Array[String] = ["orc", "ghost", "wizard", "king", "shadow_person"] # Keep every non-peasant conversational class under one additive contract.
const CLASS_ROLES: Dictionary[String, String] = {"orc": "traveller", "ghost": "night_ghost", "wizard": "wizard", "king": "king", "shadow_person": "traveller"} # Exercise representative production roles without changing base identity.

func _initialize() -> void: # Wait for autoload initialization.
    run.call_deferred() # Exercise prewritten content and path selection in a live tree.

func run() -> void: # Verify graph reachability, human-base normalization, additive class composition and shuffled reply cycles.
    assert(GAME != null) # Require the integrated game composition to compile.
    var reachable: Dictionary[String, bool] = _reachable_topics() # Resolve the complete production conversation graph once.
    assert(reachable.size() == 41 and DialoguePhrases.TOPICS.size() == 17) # Preserve all existing root and follow-up questions.
    for label: String in DialoguePaths.LABELS: # Check no authored casual question is orphaned.
        assert(reachable.has(label)) # Keep every authored path accessible through normal choices.

    var expected_models: Dictionary[String, String] = { # Define the visible models that all share the human base dialogue layer.
        "res://actors/npcs/villagers/models/humble_pilgrim.glb": "human", # Male peasant uses only the human base pool.
        "res://actors/npcs/villagers/models/village_weaver.glb": "human", # Female peasant uses only the human base pool.
        "res://actors/npcs/villagers/models/orc.glb": "orc", # Orc keeps its class flavour separately.
        "res://actors/npcs/villagers/models/ghost.glb": "ghost", # Ghost keeps its class flavour separately.
        "res://actors/npcs/villagers/models/wizard.glb": "wizard", # Wizard keeps its class flavour separately.
        "res://actors/npcs/villagers/models/knight.glb": "knight", # Existing knights retain their historical human base dialogue without an additive class pool.
        "res://actors/npcs/villagers/models/king.glb": "king", # King is distinguished from ordinary human models only for class flavour.
        "res://actors/npcs/villagers/models/shadow_person.glb": "shadow_person", # Shadow ninja keeps its class flavour separately.
    }
    for model_path: String in expected_models: # Verify the model-to-dialogue contract explicitly.
        var model_index: int = Villager.MODEL_PATHS.find(model_path) # Resolve the production model index rather than hard-coding numeric positions.
        assert(model_index >= 0) # Require every expected conversational model to remain present.
        assert(DialogueContext.dialogue_class_for_model(model_index) == expected_models[model_path]) # Preserve its visible authored class identity.
        assert(DialogueContext.base_dialogue_species_for_model(model_index) == "human") # Require the ordinary/shared dialogue layer to see every listed class as human.

    var peasant_context: Dictionary = _context("human", "resident") # Represent either male or female peasant dialogue.
    for topic: String in reachable: # Peasants should remain pure human/shared speakers.
        var peasant_key: String = DialoguePhrases.reply_key(topic, peasant_context) # Resolve normal contextual human selection.
        assert(not peasant_key.begins_with(DialoguePhrases.CLASS_ADDITIVE_PREFIX)) # Do not invent a redundant peasant class layer.
        assert(not DialoguePhrases.lines(peasant_key).is_empty()) # Keep every shared human path populated.

    for dialogue_class: String in FLAVOURED_CLASSES: # Require every special class to supplement rather than replace human dialogue.
        var class_context: Dictionary = _context(dialogue_class, CLASS_ROLES[dialogue_class]) # Build a production-shaped human-base context with one class identity.
        for topic: String in reachable: # Check every reachable question under the additive contract.
            _assert_human_base_plus_class(topic, class_context, dialogue_class) # Require complete human retention plus class additions.
        var human_greeting: String = DialoguePhrases.response("greeting", class_context, 1) # Select the second unchanged shared greeting before class additions.
        assert(human_greeting.contains("This human can always spare a moment for conversation.")) # Require shared template substitution to identify the base dialogue species as human.

        var reserved: Dictionary = class_context.duplicate() # Exercise relationship-aware low-affection greeting selection.
        reserved["affection"] = 40.0 # Select the established reserved human base branch.
        _assert_context_key("greeting", reserved, dialogue_class, "reserved") # Retain reserved human lines and append reserved class flavour.
        var friendly: Dictionary = class_context.duplicate() # Exercise relationship-aware high-affection greeting selection.
        friendly["affection"] = 150.0 # Select the established friendly human base branch.
        _assert_context_key("greeting", friendly, dialogue_class, "friendly") # Retain friendly human lines and append friendly class flavour.
        var unknown: Dictionary = _context(dialogue_class, CLASS_ROLES[dialogue_class]) # Build a context without optional clock or city facts.
        unknown.erase("clock_time") # Force the honest missing-clock branch.
        unknown.erase("city_name") # Force the honest missing-city branch.
        unknown.erase("city_direction") # Remove dependent geography facts as well.
        unknown.erase("city_distance") # Remove dependent geography facts as well.
        _assert_context_key("city", unknown, dialogue_class, "unknown_city") # Retain the human fallback and append class-specific uncertainty.
        _assert_context_key("time", unknown, dialogue_class, "unknown_time") # Retain the human fallback and append class-specific uncertainty.
        var current_city: Dictionary = class_context.duplicate() # Exercise authoritative city-local wording.
        current_city["in_city"] = true # Mark the supplied city as the speaker's actual current city.
        _assert_context_key("city", current_city, dialogue_class, "current_city") # Retain human city-local lines plus class flavour.

        for role: String in ["camper", "traveller", "city_knight", "resident"]: # Exercise every occupation-specific shared work branch.
            var work_context: Dictionary = class_context.duplicate() # Preserve class identity while varying factual occupation.
            work_context["role"] = role # Select one real contextual shared work pool.
            _assert_human_base_plus_class("work", work_context, dialogue_class) # Require class flavour even when an older class catalogue only has generic work lines.

        var picker: DialogueReplyPicker = DialogueReplyPicker.new() # Exercise production shuffled selection over one mixed pool per class.
        picker._rng.seed = 8453 + FLAVOURED_CLASSES.find(dialogue_class) # Keep each class cycle deterministic but independent.
        var mixed_key: String = DialoguePhrases.reply_key("food", class_context) # Use a representative casual path with authored class additions.
        var mixed_lines: Array = DialoguePhrases.lines(mixed_key) # Materialize the actual human-plus-class shuffle bag.
        var seen: Dictionary[String, bool] = {} # Track one complete cycle.
        for index: int in range(mixed_lines.size()): # Consume every shared and class alternative exactly once.
            var reply: String = picker.response("food", class_context) # Select through production reply logic.
            assert(not seen.has(reply)) # Reject repeats before the complete mixed pool is exhausted.
            seen[reply] = true # Record this human or class-specific reply.
        assert(seen.size() == mixed_lines.size()) # Require both layers to participate in the same shuffled cycle.

    var total: int = 0 # Count concrete prewritten replies rather than derived composite pools.
    var pools: Dictionary[String, bool] = {} # Detect accidental duplicate authored source identifiers.
    for catalogue: Dictionary in [DialoguePhrases.LINES, DialogueGhost.LINES, DialogueWizard.LINES, DialogueKing.LINES, DialogueOrc.LINES, DialogueShadow.LINES, DialogueEveryday.LINES, DialogueRoadside.LINES, DialogueReflections.LINES]: # Inspect every authored source catalogue.
        for key: String in catalogue: # Validate all stored content identifiers.
            assert(not pools.has(key)) # Keep source pool names unambiguous.
            pools[key] = true # Record this authored source pool.
            var alternatives: Array = catalogue[key] # Read its stored replies without composing class layers.
            total += alternatives.size() # Count actual authored strings once.
            var unique: Dictionary[String, bool] = {} # Reject duplicate strings inside one shuffle source.
            for text: String in alternatives: # Inspect every authored response.
                assert(not text.strip_edges().is_empty() and not unique.has(text)) # Require distinct nonempty content.
                unique[text] = true # Record the reply for this pool.
    assert(total == 1140) # Preserve the complete authored catalogue while changing only composition semantics.
    assert(DialoguePaths.choices("invalid_topic").is_empty()) # Reject unsupported paths without exposing new choices.
    print("PASS human-base dialogue: ", total, " authored replies, ", reachable.size(), " reachable questions, all special classes additive") # Report the clarified architecture.
    quit() # Complete the bounded content regression.

func _reachable_topics() -> Dictionary[String, bool]: # Traverse the production graph without duplicating path definitions in the test.
    var reachable: Dictionary[String, bool] = {} # Track visited authored identifiers.
    var pending: Array[String] = [] # Retain a bounded traversal queue.
    pending.assign(DialoguePhrases.TOPICS.keys()) # Begin from every root subject.
    while not pending.is_empty(): # Traverse follow-up edges until exhausted.
        var topic: String = pending.pop_back() # Resolve the next authored question.
        if reachable.has(topic): # Avoid revisiting shared nodes.
            continue # Keep traversal finite.
        reachable[topic] = true # Record this actual reachable topic.
        assert(not DialoguePhrases.lines(topic).is_empty()) # Require a populated human/shared source pool.
        for child: String in DialoguePaths.choices(topic): # Follow normal player-visible edges.
            assert(DialoguePaths.LABELS.has(child) or DialoguePhrases.TOPICS.has(child)) # Reject dangling question identifiers.
            if child != topic: # Ignore the deliberate repeat-this-subject edge.
                pending.append(child) # Visit each actual follow-up once.
    return reachable # Return the complete live graph.

func _context(dialogue_class: String, role: String) -> Dictionary: # Build a production-shaped context with a human base and independent class identity.
    return {"species": "human", "relationship_species": dialogue_class, "dialogue_class": dialogue_class, "dialogue_species": dialogue_class, "role": role, "occupation": role.replace("_", " "), "affection": 100.0, "clock_time": "14:30", "time_of_day": "afternoon", "city_name": "Stonewatch", "city_direction": "west", "city_distance": "850 metres"} # Keep optional world facts complete unless a test deliberately removes them.

func _human_context_for(context: Dictionary) -> Dictionary: # Reuse identical facts while removing the special class layer.
    var human: Dictionary = context.duplicate() # Keep role, relationship score, time and geography exactly matched.
    human["species"] = "human" # Preserve the human base identity explicitly.
    human["relationship_species"] = "human" # Remove unrelated class relationship metadata for the comparison speaker.
    human["dialogue_class"] = "human" # Select no additive class catalogue.
    human["dialogue_species"] = "human" # Preserve compatibility field semantics for older callers.
    return human # Return a pure peasant/shared comparison context.

func _assert_human_base_plus_class(topic: String, context: Dictionary, dialogue_class: String) -> void: # Verify one production question preserves all human lines and adds class flavour.
    var class_key: String = DialoguePhrases.reply_key(topic, context) # Resolve the composite production key.
    assert(class_key.begins_with(DialoguePhrases.CLASS_ADDITIVE_PREFIX + dialogue_class + ":")) # Require additive rather than replacement routing.
    var human_context: Dictionary = _human_context_for(context) # Resolve the same factual situation as a plain peasant.
    var human_key: String = DialoguePhrases.reply_key(topic, human_context) # Select the exact shared contextual branch beneath the class layer.
    assert(not human_key.begins_with(DialoguePhrases.CLASS_ADDITIVE_PREFIX)) # Keep pure human routing independent of all class catalogues.
    var human_lines: Array = DialoguePhrases.lines(human_key) # Read every ordinary human/peasant alternative.
    var mixed_lines: Array = DialoguePhrases.lines(class_key) # Materialize the human base plus class additions.
    assert(not human_lines.is_empty() and mixed_lines.size() > human_lines.size()) # Require real class additions without replacing the base.
    for text: String in human_lines: # Inspect every existing shared response.
        assert(mixed_lines.has(text)) # Require complete human/peasant retention for the special class.

func _assert_context_key(topic: String, context: Dictionary, dialogue_class: String, expected_human_key: String) -> void: # Verify one contextual branch remains human-first before class additions.
    var class_key: String = DialoguePhrases.reply_key(topic, context) # Resolve production class composition.
    assert(class_key == DialoguePhrases.CLASS_ADDITIVE_PREFIX + dialogue_class + ":" + expected_human_key) # Require the clarified human-base composition identifier.
    var human_lines: Array = DialoguePhrases.lines(expected_human_key) # Read the unchanged contextual human source.
    var mixed_lines: Array = DialoguePhrases.lines(class_key) # Read the actual combined production pool.
    assert(mixed_lines.size() > human_lines.size()) # Require at least one class-specific addition.
    for text: String in human_lines: # Inspect every human contextual alternative.
        assert(mixed_lines.has(text)) # Ensure class flavour never replaces the base dialogue.

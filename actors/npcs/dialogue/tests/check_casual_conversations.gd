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
    var total: int = 0 # Count the concrete prewritten replies rather than combinatorial claims.
    var pools: Dictionary = {} # Combine pool references only inside this content regression.
    for catalogue: Dictionary in [DialoguePhrases.LINES, DialogueEveryday.LINES, DialogueRoadside.LINES, DialogueReflections.LINES]: # Inspect every authored contextual and casual pool.
        for key: String in catalogue: # Validate all static content identifiers.
            assert(not pools.has(key)) # Reject ambiguous duplicate pool names.
            pools[key] = catalogue[key] # Retain this pool for exhaustive checks.
            total += (catalogue[key] as Array).size() # Count actual authored reply strings.
            var unique: Dictionary[String, bool] = {} # Detect copy-pasted duplicates within a reply cycle.
            for text: String in catalogue[key]: # Inspect every stored prewritten response.
                assert(not text.strip_edges().is_empty() and not unique.has(text)) # Require distinct nonempty authored replies.
                unique[text] = true # Record the reply for this pool.
    assert(total >= 370) # Require a substantial expansion beyond the original small-talk library.
    var contexts: Array[Dictionary] = [{}, {"species": "human", "role": "camper", "affection": 100.0, "time_of_day": "morning"}, {"species": "orc", "role": "traveller", "affection": 150.0, "clock_time": "22:00", "time_of_day": "night", "city_name": "Stonewatch", "city_direction": "east", "city_distance": "2.0 km"}, {"species": "orc", "role": "city_knight", "affection": 40.0, "in_city": true, "city_name": "Ravenhold", "time_of_day": "evening"}] # Cover missing facts, camps, known geography, city interiors and social variants.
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
    print("PASS casual catalogue: ", total, " authored replies, ", reachable.size(), " reachable questions, contextual expansion and complete shuffled cycles") # Report verified concrete content and variation coverage.
    quit() # Complete the bounded content regression.

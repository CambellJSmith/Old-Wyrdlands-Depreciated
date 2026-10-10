extends RefCounted # Choose random prewritten replies without repeats until each contextual pool is exhausted.
class_name DialogueReplyPicker # Keep speaker variation independent of UI and factual world queries.

var _rng: RandomNumberGenerator = RandomNumberGenerator.new() # Own random selection without changing the game's global random stream.
var _bags: Dictionary[String, Array] = {} # Retain one small shuffled index bag per visited contextual topic.
var _last: Dictionary[String, int] = {} # Prevent immediate repeats across bag boundaries.

func _init() -> void: # Initialize variety when a new speaker first enters the bounded conversation cache.
    _rng.randomize() # Vary chatter across sessions without changing generated NPC identity.

func response(topic: String, context: Dictionary) -> String: # Choose and expand a valid context-specific authored line.
    var key: String = DialoguePhrases.reply_key(topic, context) # Keep affection, occupation and city variants in separate pools.
    var alternatives: Array = DialoguePhrases.lines(key) # Read the immutable prewritten reply pool.
    if alternatives.is_empty(): # Handle unsupported content without modifying selection state.
        return DialoguePhrases.response(topic, context, 0) # Reuse the safe fallback text.
    var bag: Array = _bags.get(key, []) # Reuse remaining alternatives for this speaker and topic.
    if bag.is_empty(): # Refill only after every authored reply has been used.
        for index: int in range(alternatives.size()): # Populate indices without copying the strings.
            bag.append(index) # Keep the bounded selection state compact.
        for index: int in range(bag.size() - 1, 0, -1): # Shuffle with this speaker's independent random source.
            var other: int = _rng.randi_range(0, index) # Choose a candidate earlier in the bag.
            var value: int = int(bag[index]) # Retain the displaced index.
            bag[index] = bag[other] # Move the selected candidate into this position.
            bag[other] = value # Complete the in-place shuffle.
        if bag.size() > 1 and int(bag.back()) == int(_last.get(key, -1)): # Avoid an identical reply across content rounds.
            var value: int = int(bag[0]) # Preserve another available candidate.
            bag[0] = bag.back() # Move the preceding reply away from the next choice.
            bag[bag.size() - 1] = value # Select a different next reply.
    var choice: int = int(bag.pop_back()) # Consume one random unused reply index.
    _bags[key] = bag # Retain the remaining choices across conversation openings.
    _last[key] = choice # Preserve this pool's most recent reply.
    return DialoguePhrases.response(topic, context, choice) # Expand only the selected line using the authoritative snapshot.

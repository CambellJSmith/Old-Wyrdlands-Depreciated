extends RefCounted # Keep authored conversation content independent of UI and world lookup.
class_name DialoguePhrases # Provide reusable topic definitions and template expansion.

const CLASS_ADDITIVE_PREFIX: String = "class_add:" # Mark composite pools that always begin with unchanged human/shared dialogue.
const ORC_ADDITIVE_PREFIX: String = "class_add:orc:" # Preserve a stable class-specific prefix for existing orc regression helpers.
const GHOST_ADDITIVE_PREFIX: String = "class_add:ghost:" # Identify shared-human pools supplemented by spectral alternatives.
const WIZARD_ADDITIVE_PREFIX: String = "class_add:wizard:" # Identify shared-human pools supplemented by wizard alternatives.
const KING_ADDITIVE_PREFIX: String = "class_add:king:" # Identify shared-human pools supplemented by royal alternatives.
const KNIGHT_ADDITIVE_PREFIX: String = "class_add:knight:" # Identify shared-human pools supplemented by knight alternatives.
const SHADOW_ADDITIVE_PREFIX: String = "class_add:shadow_person:" # Preserve a stable class-specific prefix for shadow-person regression helpers.
const WORK_CONTEXT_KEYS: Array[String] = ["camper", "traveller", "guard", "resident"] # Let classes with one generic work pool supplement occupation-specific human replies.
const TOPICS: Dictionary = { # Define the player-authored conversation choices.
    "greeting": "Hello.", # Start a friendly exchange.
    "city": "Is There A City Nearby?", # Ask for a real known city.
    "work": "What Do You Do Here?", # Ask about the speaker's occupation.
    "time": "How Is Your Day Going?", # Ask about the current world time.
    "advice": "Any Advice For A Traveller?", # Ask for practical world guidance.
    "food": "What Food Do You Like?", # Offer this casual conversation starting point.
    "home": "What Makes Somewhere Feel Like Home?", # Offer this casual conversation starting point.
    "hobbies": "What Do You Do For Fun?", # Offer this casual conversation starting point.
    "annoyances": "Anything Been Annoying You?", # Offer this casual conversation starting point.
    "travel": "How Do You Feel About Travelling?", # Offer this casual conversation starting point.
    "nature": "What Do You Notice Around You?", # Offer this casual conversation starting point.
    "stories": "Tell Me A Little Story.", # Offer this casual conversation starting point.
    "luck": "Do You Believe In Luck?", # Offer this casual conversation starting point.
    "dreams": "What Do You Daydream About?", # Offer this casual conversation starting point.
    "company": "Do You Enjoy Meeting People?", # Offer this casual conversation starting point.
    "wisdom": "Any Thoughts About Life?", # Offer this casual conversation starting point.
    "identity": "Tell Me A Little About Yourself.", # Offer this casual conversation starting point.
} # Finish the topic catalogue.
const LINES: Dictionary = { # Store authored phrases with named world-context substitutions.
    "greeting": ["Good {time_of_day}, traveller.", "This {species} can always spare a moment for conversation.", "Hello there. What brings you this way?", "Well met. It is good to have someone to talk to."], # Vary ordinary greetings.
    "reserved": ["Good {time_of_day}. Keep this brief, please.", "I will hear you out, traveller.", "You may speak, but mind your manners."], # Reflect a poor existing relationship without changing it.
    "friendly": ["Good {time_of_day}! Always a pleasure to see you.", "Come, friend. What is on your mind?", "There you are! I have time for a chat."], # Reflect an established friendly relationship.
    "city": ["{city_name} lies {city_direction}, about {city_distance} from here.", "Looking for a city? Try {city_name}. It is {city_direction}, roughly {city_distance} away.", "I know of {city_name}, {city_distance} to the {city_direction}."], # Reference authoritative generated city coordinates and names.
    "current_city": ["You are already in {city_name}, traveller.", "This is {city_name}. Take your time looking around.", "Welcome to {city_name}. You have found your city."], # Recognize a speaker inside the actual city space.
    "unknown_city": ["I cannot point you towards a city with confidence.", "I do not know a city near here. Ask again further along the road.", "I would rather admit I do not know than send you the wrong way."], # Avoid fabricated place names when context is unavailable.
    "camper": ["I am staying at this camp. A tent and a little company suit me well.", "Mostly I walk around the camp and keep close to my tent.", "This camp is home for now. I am in no hurry to leave."], # Describe an actual camp resident's activity.
    "traveller": ["I travel the roads between settlements.", "I am on the road. There is always another place to visit.", "Walking, resting, then walking again. That is a traveller's life."], # Describe road traveller behavior.
    "guard": ["I keep watch and patrol the streets.", "I am on patrol. Speak quickly, and keep out of trouble.", "Someone has to keep an eye on these streets."], # Describe city and village patrols.
    "resident": ["I live around here. Most days I take a walk and mind my business.", "These streets are familiar to me. I like to stretch my legs.", "I spend my time close to home."], # Describe ordinary residents without inventing services.
    "work": ["I am a {occupation}. That keeps me occupied.", "You will usually find me tending to my own affairs.", "A little walking and a little conversation make a decent day."], # Cover other human occupations safely.
    "time": ["It is {clock_time} already. The {time_of_day} is passing quickly.", "A quiet {time_of_day} so far. I hope yours is going well.", "There is still time for a chat this {time_of_day}."], # Use the live day and night clock.
    "unknown_time": ["I have lost track of the time, but I can spare a moment.", "A conversation makes the day pass more pleasantly."], # Support spaces without a world clock.
    "advice": ["Watch your footing near water. A shoreline can hide deep ground.", "A bedroll at a camp can give you a proper rest.", "Discover wayshrines as you travel. Once awakened, they can help you return.", "Keep an eye on what you carry. Too much weight makes travel harder.", "Keep away from lava. No destination is worth walking through it."], # Offer mechanics that actually exist in the game.
} # Finish the authored phrase library.

static func reply_key(topic: String, context: Dictionary) -> String: # Resolve factual and relationship variants before adding optional class flavour.
    var key: String = topic # Begin with the requested shared-human topic.
    if topic == "greeting": # Tailor the greeting to existing affection.
        var affection: float = float(context.get("affection", AffectionState.NEUTRAL)) # Read the speaker's relationship context.
        key = "reserved" if affection < AffectionState.NEUTRAL - 40.0 else "friendly" if affection >= AffectionState.NEUTRAL + 40.0 else "greeting" # Select a relationship-appropriate shared greeting.
    elif topic == "city": # Require real city information before substituting place details.
        key = "current_city" if context.get("in_city", false) else "city" if context.has("city_name") else "unknown_city" # Avoid inventing missing world facts.
    elif topic == "work": # Prefer occupation-specific shared statements where available.
        var role: String = str(context.get("role", "")) # Resolve the actual NPC role.
        key = "camper" if role == "camper" else "traveller" if role == "traveller" else "guard" if "knight" in role else "resident" if "resident" in role or role == "homesteader" else "work" # Match human base lines to actual behavior.
    elif topic == "time" and not context.has("clock_time"): # Handle scenes with no clock.
        key = "unknown_time" # Select an honest shared fallback.
    var dialogue_class: String = str(context.get("dialogue_class", context.get("dialogue_species", context.get("species", "human")))) # Prefer explicit class identity while preserving older callers.
    if not _class_lines(dialogue_class, key).is_empty(): # Add class flavour only when that class has authored alternatives for this human base topic.
        return CLASS_ADDITIVE_PREFIX + dialogue_class + ":" + key # Give the mixed pool an independent shuffle history without replacing shared dialogue.
    return key # Pure peasants and unsupported classes use the unchanged human/shared pool directly.

static func lines(key: String) -> Array: # Resolve a static authored or composite pool without mutating any source catalogue.
    if key.begins_with(CLASS_ADDITIVE_PREFIX): # Materialize any human-base-plus-class pool through one uniform path.
        var payload: String = key.trim_prefix(CLASS_ADDITIVE_PREFIX) # Remove the composite marker before splitting identity from shared topic.
        var parts: PackedStringArray = payload.split(":", false, 1) # Keep the class and original human/shared pool key explicit.
        if parts.size() == 2: # Reject malformed composite identifiers safely.
            var dialogue_class: String = parts[0] # Recover the visible class flavour identity.
            var shared_key: String = parts[1] # Recover the original human/shared contextual pool.
            var combined: Array = lines(shared_key).duplicate() # Retain every existing human/peasant line exactly as authored.
            combined.append_array(_class_lines(dialogue_class, shared_key)) # Append matching class alternatives after the complete shared pool.
            return combined # Shuffle shared human and class-specific replies together for this speaker.
        return [] # Reject malformed composite identifiers without falling through to unrelated catalogues.
    if LINES.has(key): # Preserve existing contextual replies.
        return LINES[key] # Read the established shared phrase array.
    if DialogueGhost.LINES.has(key): # Keep direct catalogue access available for content validation and tooling.
        return DialogueGhost.LINES[key] # Return the dedicated spectral authored source pool.
    if DialogueWizard.LINES.has(key): # Keep direct catalogue access available for content validation and tooling.
        return DialogueWizard.LINES[key] # Return the dedicated arcane authored source pool.
    if DialogueKing.LINES.has(key): # Keep direct catalogue access available for content validation and tooling.
        return DialogueKing.LINES[key] # Return the dedicated royal authored source pool.
    if DialogueKnight.LINES.has(key): # Keep direct catalogue access available for knight content validation and tooling.
        return DialogueKnight.LINES[key] # Return authored knight alternatives without composing them implicitly.
    if DialogueOrc.LINES.has(key): # Keep direct additive-source access available for catalogue regression.
        return DialogueOrc.LINES[key] # Return authored orc alternatives without composing them implicitly.
    if DialogueShadow.LINES.has(key): # Keep direct additive-source access available for catalogue regression.
        return DialogueShadow.LINES[key] # Return authored shadow-person alternatives without composing them implicitly.
    if DialogueEveryday.LINES.has(key): # Resolve domestic and everyday conversations.
        return DialogueEveryday.LINES[key] # Reuse the authored static content.
    if DialogueRoadside.LINES.has(key): # Resolve travel, scenery, tales and luck conversations.
        return DialogueRoadside.LINES[key] # Reuse the authored static content.
    return DialogueReflections.LINES.get(key, []) # Resolve reflective conversations or reject an unknown identifier.

static func _class_lines(dialogue_class: String, shared_key: String) -> Array: # Resolve only the class-specific additions layered over one human/shared pool.
    var catalogue: Dictionary = {} # Select a source catalogue without exposing it to callers.
    match dialogue_class: # Keep class routing explicit and bounded to authored conversational classes.
        "orc": catalogue = DialogueOrc.LINES # Use orc flavour additions.
        "ghost": catalogue = DialogueGhost.LINES # Use spectral flavour additions.
        "wizard": catalogue = DialogueWizard.LINES # Use arcane flavour additions.
        "king": catalogue = DialogueKing.LINES # Use royal flavour additions.
        "knight": catalogue = DialogueKnight.LINES # Use knight flavour additions.
        "shadow_person": catalogue = DialogueShadow.LINES # Use shadow-ninja flavour additions.
        _: return [] # Male and female peasants deliberately have no extra class layer.
    var exact_key: String = dialogue_class + "_" + shared_key # Prefer a contextual class pool matching the selected human base branch.
    if catalogue.has(exact_key): # Use occupation-aware or contextual additions when authored.
        return catalogue[exact_key] # Return the immutable source alternatives.
    if shared_key in WORK_CONTEXT_KEYS: # Older class catalogues may have only one generic work pool.
        var generic_work_key: String = dialogue_class + "_work" # Reuse genuine class-specific work flavour over the factual human occupation base.
        if catalogue.has(generic_work_key): # Require an actual authored fallback rather than inventing one.
            return catalogue[generic_work_key] # Add generic class work flavour while retaining the specific human occupation lines.
    return [] # Leave the human base untouched when no class addition exists.

static func response(topic: String, context: Dictionary, variation: int) -> String: # Expand one fully contextual authored reply.
    var alternatives: Array = lines(reply_key(topic, context)) # Select a valid human-base-plus-class pool before substituting optional world facts.
    if alternatives.is_empty(): # Reject unsupported topics safely.
        return "What Would You Like To Talk About?" # Keep the conversation usable after content changes.
    var terms: Dictionary = {"time_of_day": "day", "species": "human", "occupation": "traveller"} # Default the shared base identity to human while optional facts remain honest fallbacks.
    terms.merge(context, true) # Prefer authoritative available world facts.
    return str(alternatives[posmod(variation, alternatives.size())]).format(terms) # Substitute only the factual snapshot into the selected prewritten reply.

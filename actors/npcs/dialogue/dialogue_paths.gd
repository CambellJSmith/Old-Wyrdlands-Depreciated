extends RefCounted # Own the authored branching conversation graph independently of presentation.
class_name DialoguePaths # Expose player choices without coupling text files to the menu.

const LABELS: Dictionary[String, String] = { # Name all casual root and follow-up questions.
    "food": "What Food Do You Like?", # Label this authored player question.
    "food_a": "What Makes A Good Meal?", # Label this authored player question.
    "food_b": "Any Kitchen Disasters?", # Label this authored player question.
    "home": "What Makes Somewhere Feel Like Home?", # Label this authored player question.
    "home_a": "What Would Your Ideal Home Be Like?", # Label this authored player question.
    "home_b": "Do You Miss Familiar Things?", # Label this authored player question.
    "hobbies": "What Do You Do For Fun?", # Label this authored player question.
    "hobbies_a": "What Would You Like To Learn?", # Label this authored player question.
    "hobbies_b": "Do You Collect Anything?", # Label this authored player question.
    "annoyances": "Anything Been Annoying You?", # Label this authored player question.
    "annoyances_a": "What Little Things Drive You Mad?", # Label this authored player question.
    "annoyances_b": "How Do You Keep Your Temper?", # Label this authored player question.
    "travel": "How Do You Feel About Travelling?", # Label this authored player question.
    "travel_a": "Any Small Travel Habits?", # Label this authored player question.
    "travel_b": "What Makes A Good Companion?", # Label this authored player question.
    "nature": "What Do You Notice Around You?", # Label this authored player question.
    "nature_a": "What Is Your Favourite Sound?", # Label this authored player question.
    "nature_b": "Do You Like Watching The Sky?", # Label this authored player question.
    "stories": "Tell Me A Little Story.", # Label this authored player question.
    "stories_a": "Got Any Funny Stories?", # Label this authored player question.
    "stories_b": "What Makes A Good Story?", # Label this authored player question.
    "luck": "Do You Believe In Luck?", # Label this authored player question.
    "luck_a": "Any Little Superstitions?", # Label this authored player question.
    "luck_b": "Ever Had A Lucky Escape?", # Label this authored player question.
    "dreams": "What Do You Daydream About?", # Label this authored player question.
    "dreams_a": "What Would You Do With A Fortune?", # Label this authored player question.
    "dreams_b": "Any Odd Dreams?", # Label this authored player question.
    "company": "Do You Enjoy Meeting People?", # Label this authored player question.
    "company_a": "What Makes Someone A Friend?", # Label this authored player question.
    "company_b": "How Do You Start A Conversation?", # Label this authored player question.
    "wisdom": "Any Thoughts About Life?", # Label this authored player question.
    "wisdom_a": "What Have You Learned The Hard Way?", # Label this authored player question.
    "wisdom_b": "Any Favourite Sayings?", # Label this authored player question.
    "identity": "Tell Me A Little About Yourself.", # Label this authored player question.
    "identity_a": "What Are You Proud Of?", # Label this authored player question.
    "identity_b": "What Would Surprise Me About You?", # Label this authored player question.
} # Finish the question labels.

const CHILDREN: Dictionary[String, Array] = { # Link subjects to their available follow-up questions.
    "food": ["food_a", "food_b"], # Offer related authored follow-up paths.
    "home": ["home_a", "home_b"], # Offer related authored follow-up paths.
    "hobbies": ["hobbies_a", "hobbies_b"], # Offer related authored follow-up paths.
    "annoyances": ["annoyances_a", "annoyances_b"], # Offer related authored follow-up paths.
    "travel": ["travel_a", "travel_b"], # Offer related authored follow-up paths.
    "nature": ["nature_a", "nature_b"], # Offer related authored follow-up paths.
    "stories": ["stories_a", "stories_b"], # Offer related authored follow-up paths.
    "luck": ["luck_a", "luck_b"], # Offer related authored follow-up paths.
    "dreams": ["dreams_a", "dreams_b"], # Offer related authored follow-up paths.
    "company": ["company_a", "company_b"], # Offer related authored follow-up paths.
    "wisdom": ["wisdom_a", "wisdom_b"], # Offer related authored follow-up paths.
    "identity": ["identity_a", "identity_b"], # Offer related authored follow-up paths.
    "greeting": ["company", "identity"], # Offer related authored follow-up paths.
    "city": ["travel", "home"], # Offer related authored follow-up paths.
    "work": ["hobbies", "annoyances"], # Offer related authored follow-up paths.
    "time": ["dreams", "nature"], # Offer related authored follow-up paths.
    "advice": ["wisdom", "luck"], # Offer related authored follow-up paths.
} # Finish the conversation edges.

static func choices(topic: String = "") -> Dictionary: # Return the current small choice set in authored order.
    if topic.is_empty(): # Show starting subjects before a branch is selected.
        return DialoguePhrases.TOPICS.duplicate() # Keep callers from editing the shared root catalogue.
    if not DialoguePhrases.TOPICS.has(topic) and not LABELS.has(topic): # Reject unknown conversation paths.
        return {} # Leave the current menu and actor state untouched.
    var result: Dictionary = {topic: "Tell Me More."} # Keep repeated conversation available through a shuffled reply pool.
    for child: String in CHILDREN.get(topic, []): # Offer only follow-ups reachable from this subject.
        result[child] = LABELS[child] # Describe the actual authored next question.
    return result # Keep each branch small enough for comfortable controller navigation.

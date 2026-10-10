extends RefCounted # Store authored casual dialogue without runtime world queries.
class_name DialogueEveryday # Group related prewritten conversations for straightforward editing.

const LINES: Dictionary[String, Array] = { # Retain distinct replies for each authored conversation path.
    "food": [ # Open this topic's independently authored reply pool.
        "Fresh bread makes almost any day seem salvageable.", # Supply a complete casual reply.
        "I like meals that leave only one pot to wash.", # Supply a complete casual reply.
        "A good soup should make you forget the weather.", # Supply a complete casual reply.
        "I have strong opinions about crusts and weak opinions about everything else.", # Supply a complete casual reply.
        "The best seasoning is arriving hungry. The second best is salt.", # Supply a complete casual reply.
        "I never trust a meal described as interesting before it is described as tasty.", # Supply a complete casual reply.
        "Breakfast is my favourite argument for getting out of bed.", # Supply a complete casual reply.
        "Food shared with good company somehow lasts longer in the memory.", # Supply a complete casual reply.
        "I like a little crunch. Otherwise my teeth feel left out.", # Supply a complete casual reply.
        "I can carry a conversation, but I would rather carry a loaf.", # Supply a complete casual reply.
        "Some people dream of treasure. I dream of a second helping.", # Supply a complete casual reply.
        "My stomach is a much more reliable clock than my head.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "food_a": [ # Open this topic's independently authored reply pool.
        "Something warm, something filling, and nobody watching the size of your portion.", # Supply a complete casual reply.
        "A meal is good when the conversation stops for the first bite.", # Supply a complete casual reply.
        "Simple food done carefully beats fancy food done carelessly.", # Supply a complete casual reply.
        "I like knowing what everything in the bowl used to be.", # Supply a complete casual reply.
        "A table that welcomes an unexpected guest is a good table.", # Supply a complete casual reply.
        "The cook should get a seat before everyone starts asking for more.", # Supply a complete casual reply.
        "Bread for soaking up the last of the sauce. That is essential.", # Supply a complete casual reply.
        "Good meals need patience. Hungry people rarely have any.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "food_b": [ # Open this topic's independently authored reply pool.
        "I once forgot the water while making soup. Very crunchy soup.", # Supply a complete casual reply.
        "I burnt bread so thoroughly that I considered using it as a doorstop.", # Supply a complete casual reply.
        "A lid fell into my stew. Apparently that does not count as seasoning.", # Supply a complete casual reply.
        "I confused a pinch with a handful. Nobody asked for seconds.", # Supply a complete casual reply.
        "I tried to turn a pancake with confidence. Confidence landed on the floor.", # Supply a complete casual reply.
        "My proudest dish looked terrible and tasted wonderful. I refuse to explain the other one.", # Supply a complete casual reply.
        "I once served everything cold because I spent too long describing it.", # Supply a complete casual reply.
        "I have learned that watching a pot does not help if you never light the fire.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "home": [ # Open this topic's independently authored reply pool.
        "A familiar creak in the floor can be strangely comforting.", # Supply a complete casual reply.
        "Home is somewhere you can put down a bag without checking it twice.", # Supply a complete casual reply.
        "I like a place where silence does not feel awkward.", # Supply a complete casual reply.
        "There is comfort in knowing which chair wobbles.", # Supply a complete casual reply.
        "Sometimes a smell brings back a whole room.", # Supply a complete casual reply.
        "A welcome matters more than a handsome doorway.", # Supply a complete casual reply.
        "I think every home needs one thoroughly impractical treasured object.", # Supply a complete casual reply.
        "Even a plain cup feels special when it is your cup.", # Supply a complete casual reply.
        "I like doors that shut properly. A modest ambition, perhaps.", # Supply a complete casual reply.
        "You can get used to almost anywhere if someone is glad you returned.", # Supply a complete casual reply.
        "Home is where you stop explaining yourself for a while.", # Supply a complete casual reply.
        "I always notice where people leave their shoes. It tells you whether they feel settled.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "home_a": [ # Open this topic's independently authored reply pool.
        "A warm room, a solid roof, and a window with something green beyond it.", # Supply a complete casual reply.
        "Enough space for visitors, but not enough space to lose my socks forever.", # Supply a complete casual reply.
        "A comfortable chair positioned exactly where the afternoon light falls.", # Supply a complete casual reply.
        "A kitchen close enough to hear someone humming in it.", # Supply a complete casual reply.
        "A shelf for books I mean to finish and objects I cannot throw away.", # Supply a complete casual reply.
        "A door that opens easily for friends and reluctantly for draughts.", # Supply a complete casual reply.
        "I would like a garden mostly because I enjoy imagining gardens.", # Supply a complete casual reply.
        "Somewhere quiet enough to hear rain without worrying about leaks.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "home_b": [ # Open this topic's independently authored reply pool.
        "I miss knowing a place so well that I stop noticing its turns.", # Supply a complete casual reply.
        "Familiar voices can be more comforting than familiar walls.", # Supply a complete casual reply.
        "Sometimes I miss an ordinary day more than a special occasion.", # Supply a complete casual reply.
        "I remember little routines long after the important dates escape me.", # Supply a complete casual reply.
        "There is a particular sort of quiet I associate with feeling safe.", # Supply a complete casual reply.
        "I miss things in no sensible order: a view, a cup, a laugh.", # Supply a complete casual reply.
        "You cannot pack familiarity in a bag. I have tried packing everything else.", # Supply a complete casual reply.
        "I think memories polish the places we leave behind.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "hobbies": [ # Open this topic's independently authored reply pool.
        "I enjoy inventing names for clouds and forgetting them immediately.", # Supply a complete casual reply.
        "I hum when nobody is listening. Occasionally when somebody is, unfortunately.", # Supply a complete casual reply.
        "I like little puzzles that fit in the palm of your hand.", # Supply a complete casual reply.
        "Sometimes I count the birds I see. They never cooperate.", # Supply a complete casual reply.
        "I enjoy watching a difficult knot finally admit defeat.", # Supply a complete casual reply.
        "I make up stories about people passing by. Yours is still in its first chapter.", # Supply a complete casual reply.
        "A slow walk can be a perfectly respectable pastime.", # Supply a complete casual reply.
        "I enjoy a good argument about something that does not matter.", # Supply a complete casual reply.
        "I like seeing how long I can sit before someone asks me to help.", # Supply a complete casual reply.
        "I have a talent for beginning projects. Finishing is another profession.", # Supply a complete casual reply.
        "I practise remembering names. Results remain disappointing.", # Supply a complete casual reply.
        "I enjoy conversation that goes somewhere neither person planned.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "hobbies_a": [ # Open this topic's independently authored reply pool.
        "I would like to mend things without making them look apologetic.", # Supply a complete casual reply.
        "Drawing, perhaps. My trees currently resemble frightened forks.", # Supply a complete casual reply.
        "I want to learn a tune that does not drive everyone away.", # Supply a complete casual reply.
        "I would like to remember a story without forgetting its ending.", # Supply a complete casual reply.
        "Growing things appeals to me. Keeping them alive is the ambitious part.", # Supply a complete casual reply.
        "I would like to understand why some knots are so spiteful.", # Supply a complete casual reply.
        "Writing neatly would be useful. Reading my own writing would be a start.", # Supply a complete casual reply.
        "I would like to learn how to rest without feeling I should be doing something.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "hobbies_b": [ # Open this topic's independently authored reply pool.
        "Interesting stones. Their chief advantage is never demanding attention.", # Supply a complete casual reply.
        "Little bits of string. One day this will prove wise.", # Supply a complete casual reply.
        "Memorable sayings, though I usually remember them incorrectly.", # Supply a complete casual reply.
        "I collect reasons to postpone tidying. An impressive collection.", # Supply a complete casual reply.
        "Sometimes I keep an ordinary object because it reminds me of a good day.", # Supply a complete casual reply.
        "I collect questions. Answers are harder to fit in a pocket.", # Supply a complete casual reply.
        "I seem to collect things that somebody else would call rubbish.", # Supply a complete casual reply.
        "I would collect beautiful cups if carrying them were less worrying.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "annoyances": [ # Open this topic's independently authored reply pool.
        "A stone in a boot can defeat an otherwise excellent day.", # Supply a complete casual reply.
        "People who say just a moment often have a different understanding of moments.", # Supply a complete casual reply.
        "I have never met a loose strap that chose a convenient time to fail.", # Supply a complete casual reply.
        "There is always one fly with a personal interest in your face.", # Supply a complete casual reply.
        "A squeaky hinge can become the loudest thing in the world.", # Supply a complete casual reply.
        "I dislike being interrupted halfway through forgetting what I was saying.", # Supply a complete casual reply.
        "The smallest chore somehow produces the longest list of other chores.", # Supply a complete casual reply.
        "I resent pockets that look useful and turn out to be decorative.", # Supply a complete casual reply.
        "Nothing disappears faster than something I put somewhere safe.", # Supply a complete casual reply.
        "I would complain about the dust, but it would probably settle on my complaint.", # Supply a complete casual reply.
        "Some days every knot seems tied by an enemy.", # Supply a complete casual reply.
        "I dislike finding a comfortable seat just as it becomes time to leave.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "annoyances_a": [ # Open this topic's independently authored reply pool.
        "Crumbs in the bottom of a bag. How do they get under everything?", # Supply a complete casual reply.
        "A sleeve caught on a handle just when you are in a hurry.", # Supply a complete casual reply.
        "Someone finishing my sentence with the wrong ending.", # Supply a complete casual reply.
        "Being told to calm down before I have decided whether to be annoyed.", # Supply a complete casual reply.
        "A chair that rocks only when you finally relax.", # Supply a complete casual reply.
        "Wet cuffs. Such a small thing, such a large irritation.", # Supply a complete casual reply.
        "Looking for something while holding it. I blame the thing.", # Supply a complete casual reply.
        "A person who asks a question and walks away before the answer.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "annoyances_b": [ # Open this topic's independently authored reply pool.
        "I pause long enough to decide whether tomorrow will care.", # Supply a complete casual reply.
        "A slow breath is cheaper than replacing something you throw.", # Supply a complete casual reply.
        "I remind myself that most people are tired, not deliberately difficult.", # Supply a complete casual reply.
        "Sometimes I take a walk until the complaint runs out of words.", # Supply a complete casual reply.
        "I find something small to put right. It helps more than another argument.", # Supply a complete casual reply.
        "I try to laugh before my pride starts making decisions.", # Supply a complete casual reply.
        "A little food improves my patience suspiciously often.", # Supply a complete casual reply.
        "I save my temper for things worth remembering.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
} # Finish the grouped casual conversation library.

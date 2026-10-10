extends RefCounted # Store authored casual dialogue without runtime world queries.
class_name DialogueReflections # Group related prewritten conversations for straightforward editing.

const LINES: Dictionary[String, Array] = { # Retain distinct replies for each authored conversation path.
    "dreams": [ # Open this topic's independently authored reply pool.
        "I sometimes imagine a whole day with no little jobs waiting in it.", # Supply a complete casual reply.
        "I like thinking about a place before worrying how I would reach it.", # Supply a complete casual reply.
        "A comfortable chair features in more of my ambitions than it should.", # Supply a complete casual reply.
        "I daydream about having exactly the right words at exactly the right time.", # Supply a complete casual reply.
        "Sometimes I imagine learning something difficult and skipping the difficult part.", # Supply a complete casual reply.
        "I think about a meal nobody has to hurry through.", # Supply a complete casual reply.
        "I imagine meeting someone who remembers a story I had almost forgotten.", # Supply a complete casual reply.
        "I would enjoy a morning where nothing goes missing before breakfast.", # Supply a complete casual reply.
        "My grand plans tend to become modest plans once I have eaten.", # Supply a complete casual reply.
        "I dream of owning fewer things that need mending.", # Supply a complete casual reply.
        "Sometimes I picture a long table full of people who are pleased to see each other.", # Supply a complete casual reply.
        "It is pleasant imagining a future that leaves room to breathe.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "dreams_a": [ # Open this topic's independently authored reply pool.
        "First I would get very suspicious about why I had it.", # Supply a complete casual reply.
        "I would make sure the people who helped me did not have to ask twice.", # Supply a complete casual reply.
        "A sound roof and comfortable boots would be an excellent beginning.", # Supply a complete casual reply.
        "I would buy time to learn something simply because it interested me.", # Supply a complete casual reply.
        "I would probably spend too much on small useful things and call it wisdom.", # Supply a complete casual reply.
        "I would try to make a few ordinary days easier for other people.", # Supply a complete casual reply.
        "I would keep enough aside to stop worrying about every little mishap.", # Supply a complete casual reply.
        "A fortune should buy freedom from showing off, surely.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "dreams_b": [ # Open this topic's independently authored reply pool.
        "I dreamt I had forgotten how doors worked. Everyone was very patient.", # Supply a complete casual reply.
        "Once I was carrying a cloud in a basket. It kept getting the floor wet.", # Supply a complete casual reply.
        "I dreamt my shoes were having an argument about which way to go.", # Supply a complete casual reply.
        "I was serving soup to a table full of spoons. Nobody thanked me.", # Supply a complete casual reply.
        "A dream once gave me a wonderful idea. By breakfast it had become nonsense.", # Supply a complete casual reply.
        "I dreamed of a staircase that was offended whenever I stopped climbing.", # Supply a complete casual reply.
        "Once every person I met insisted I owed them a turnip. Very tiring.", # Supply a complete casual reply.
        "I dreamed I could sing beautifully. Waking up disappointed the neighbours.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "company": [ # Open this topic's independently authored reply pool.
        "People are often more interesting once they stop trying to sound interesting.", # Supply a complete casual reply.
        "A short conversation can change the shape of an otherwise quiet day.", # Supply a complete casual reply.
        "I like hearing why someone chose one thing instead of another.", # Supply a complete casual reply.
        "There is something pleasant about a stranger becoming a familiar face.", # Supply a complete casual reply.
        "Some people make you feel rested just by sitting beside you.", # Supply a complete casual reply.
        "I enjoy a conversation that leaves both people a little less lonely.", # Supply a complete casual reply.
        "Everyone seems to know one useful thing and one thoroughly useless thing.", # Supply a complete casual reply.
        "I like people who can be curious without turning it into an interrogation.", # Supply a complete casual reply.
        "Company is welcome, provided silence is welcome too.", # Supply a complete casual reply.
        "It is nice when somebody asks a question they actually want answered.", # Supply a complete casual reply.
        "I think a good listener deserves more credit than a clever talker.", # Supply a complete casual reply.
        "You can learn a lot from what makes a person laugh quietly.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "company_a": [ # Open this topic's independently authored reply pool.
        "Someone who remembers what worries you without reminding everybody else.", # Supply a complete casual reply.
        "A person who can tell you an unwelcome truth kindly.", # Supply a complete casual reply.
        "Someone who is pleased by your good fortune without counting their own.", # Supply a complete casual reply.
        "A friend makes it easier to be honest about an ordinary bad day.", # Supply a complete casual reply.
        "Someone who helps before working out whether they will be thanked.", # Supply a complete casual reply.
        "A person who lets you change your mind without calling it a defeat.", # Supply a complete casual reply.
        "A friend notices when the joke has stopped being funny for you.", # Supply a complete casual reply.
        "Someone you can ask for help without rehearsing the question for an hour.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "company_b": [ # Open this topic's independently authored reply pool.
        "I try hello first. It is remarkably versatile.", # Supply a complete casual reply.
        "A small honest question usually works better than a grand introduction.", # Supply a complete casual reply.
        "I mention something we can both see, then hope it is not a cloud shaped like a boot.", # Supply a complete casual reply.
        "I ask whether the other person has a moment. Having a moment matters.", # Supply a complete casual reply.
        "I try not to begin with a complaint unless we are both already complaining.", # Supply a complete casual reply.
        "Sometimes I admit I cannot think of a good beginning. That becomes the beginning.", # Supply a complete casual reply.
        "A friendly nod can save everyone a surprising amount of awkwardness.", # Supply a complete casual reply.
        "I remember that the other person may be just as unsure what to say.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "wisdom": [ # Open this topic's independently authored reply pool.
        "It is easier to be patient with someone when you remember being difficult yourself.", # Supply a complete casual reply.
        "Not every empty moment needs filling with another task.", # Supply a complete casual reply.
        "A small thing done properly can put a whole day back in order.", # Supply a complete casual reply.
        "You can be certain and still be wrong. A useful inconvenience.", # Supply a complete casual reply.
        "Some problems get smaller after a meal and a rest.", # Supply a complete casual reply.
        "Being kind does not require having a clever answer.", # Supply a complete casual reply.
        "I think dignity includes admitting when your boot hurts.", # Supply a complete casual reply.
        "The nicest plans leave room for somebody else to join in.", # Supply a complete casual reply.
        "A little pride is helpful. Too much makes every doorway narrow.", # Supply a complete casual reply.
        "It is worth noticing a good day while it is happening.", # Supply a complete casual reply.
        "Listening carefully can prevent a surprising amount of unnecessary walking.", # Supply a complete casual reply.
        "Changing your mind is less embarrassing than defending a bad idea forever.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "wisdom_a": [ # Open this topic's independently authored reply pool.
        "Putting something somewhere memorable is not the same as remembering it.", # Supply a complete casual reply.
        "A rushed repair usually becomes two repairs.", # Supply a complete casual reply.
        "Arguing when hungry produces very confident nonsense.", # Supply a complete casual reply.
        "A comfortable-looking stone is not always a comfortable seat.", # Supply a complete casual reply.
        "An apology works better before you explain why you were nearly right.", # Supply a complete casual reply.
        "If a bag feels heavy at the start, it will not become kinder later.", # Supply a complete casual reply.
        "I learned to ask what someone meant before deciding to be offended.", # Supply a complete casual reply.
        "Doing a favour badly can create quite a lot of extra work.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "wisdom_b": [ # Open this topic's independently authored reply pool.
        "Measure your temper before you measure someone else's fault.", # Supply a complete casual reply.
        "A shared burden should come with a shared rest.", # Supply a complete casual reply.
        "Leave room in the bag for the things you did not expect.", # Supply a complete casual reply.
        "An honest small promise is better than a magnificent uncertain one.", # Supply a complete casual reply.
        "A knot worth tying is worth checking.", # Supply a complete casual reply.
        "A warm welcome weighs nothing and carries a long way.", # Supply a complete casual reply.
        "If you cannot improve the answer, improve the question.", # Supply a complete casual reply.
        "The longest part of a mistake is often pretending it was intended.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "identity": [ # Open this topic's independently authored reply pool.
        "I am a {species}, though that is a beginning rather than a whole explanation.", # Supply a complete casual reply.
        "I like simple comforts and conversations that take an unexpected turn.", # Supply a complete casual reply.
        "I am better at noticing small problems than remembering large appointments.", # Supply a complete casual reply.
        "I try to be useful without making a performance of it.", # Supply a complete casual reply.
        "I have more curiosity than spare energy, most days.", # Supply a complete casual reply.
        "I am not especially mysterious. I just forget to explain things.", # Supply a complete casual reply.
        "I like having something ordinary to look forward to.", # Supply a complete casual reply.
        "I can be stubborn about matters that nobody else considers important.", # Supply a complete casual reply.
        "I am fond of people who do not make kindness sound complicated.", # Supply a complete casual reply.
        "I would rather be remembered as good company than as terribly impressive.", # Supply a complete casual reply.
        "I try to leave a little space between my first thought and my answer.", # Supply a complete casual reply.
        "There is plenty left for me to learn. I find that rather reassuring.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "identity_a": [ # Open this topic's independently authored reply pool.
        "Times when I kept my patience even though losing it would have felt satisfying.", # Supply a complete casual reply.
        "Remembering to thank someone before the chance passed.", # Supply a complete casual reply.
        "A small job finished carefully when nobody was watching.", # Supply a complete casual reply.
        "Admitting I did not know something and then finding out.", # Supply a complete casual reply.
        "Helping without turning it into a story about myself.", # Supply a complete casual reply.
        "Keeping a promise that became inconvenient.", # Supply a complete casual reply.
        "Learning to laugh at a mistake without repeating it immediately.", # Supply a complete casual reply.
        "Being a little kinder than I felt like being.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "identity_b": [ # Open this topic's independently authored reply pool.
        "I enjoy the beginning of a difficult task. It is the middle that troubles me.", # Supply a complete casual reply.
        "I rehearse conversations and then say something completely different.", # Supply a complete casual reply.
        "I sometimes keep a terrible joke simply because nobody else wants it.", # Supply a complete casual reply.
        "I can remember a useless detail for years and forget why I opened a bag.", # Supply a complete casual reply.
        "I have been persuaded by a well-timed cup of something warm more often than logic.", # Supply a complete casual reply.
        "I notice whether people are comfortable before I notice what they are wearing.", # Supply a complete casual reply.
        "I occasionally apologise to objects after bumping into them.", # Supply a complete casual reply.
        "I think a quiet {time_of_day} with good company is enough of an occasion.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
} # Finish the grouped casual conversation library.

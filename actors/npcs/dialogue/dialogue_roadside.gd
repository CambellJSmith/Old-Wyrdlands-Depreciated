extends RefCounted # Store authored casual dialogue without runtime world queries.
class_name DialogueRoadside # Group related prewritten conversations for straightforward editing.

const LINES: Dictionary[String, Array] = { # Retain distinct replies for each authored conversation path.
    "travel": [ # Open this topic's independently authored reply pool.
        "A road looks very different when you are heading back.", # Supply a complete casual reply.
        "I like the moment a familiar view becomes an unfamiliar one.", # Supply a complete casual reply.
        "Travelling teaches you exactly which belongings are too heavy.", # Supply a complete casual reply.
        "I think journeys are mostly ordinary moments with unexpected views between them.", # Supply a complete casual reply.
        "The first step feels adventurous. The hundredth feels like a step.", # Supply a complete casual reply.
        "I enjoy arriving more than I enjoy announcing that I will arrive.", # Supply a complete casual reply.
        "You can learn a great deal by watching where people choose to rest.", # Supply a complete casual reply.
        "I like paths that leave room for two people to talk.", # Supply a complete casual reply.
        "A journey improves when you stop trying to hurry every part of it.", # Supply a complete casual reply.
        "It is pleasant meeting someone who is going your way for a while.", # Supply a complete casual reply.
        "The distance in your head is rarely the distance in your legs.", # Supply a complete casual reply.
        "A quiet {time_of_day} is a fine time to talk about the road.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "travel_a": [ # Open this topic's independently authored reply pool.
        "I check my straps before setting off, then worry that I forgot.", # Supply a complete casual reply.
        "I always look back once. It helps me remember the way things appeared.", # Supply a complete casual reply.
        "I try not to promise myself that the next rise will be the last.", # Supply a complete casual reply.
        "I take notice of little landmarks that nobody would put on a map.", # Supply a complete casual reply.
        "I prefer resting before my feet turn the suggestion into a demand.", # Supply a complete casual reply.
        "I straighten things in my bag whenever I need an excuse to pause.", # Supply a complete casual reply.
        "I try to leave a resting place as pleasant as I found it.", # Supply a complete casual reply.
        "I count steps for a while and then lose count on purpose.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "travel_b": [ # Open this topic's independently authored reply pool.
        "Someone who can share a silence without trying to repair it.", # Supply a complete casual reply.
        "A person who notices when the other person needs a rest.", # Supply a complete casual reply.
        "Someone who admits being lost before everyone has walked much further.", # Supply a complete casual reply.
        "A companion who shares the last bite fairly is worth keeping.", # Supply a complete casual reply.
        "Somebody with a story for a dull stretch and quiet for a beautiful one.", # Supply a complete casual reply.
        "A sense of humour matters when plans become suggestions.", # Supply a complete casual reply.
        "Someone who walks beside you instead of constantly proving they are faster.", # Supply a complete casual reply.
        "A person who can disagree without making the whole journey an argument.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "nature": [ # Open this topic's independently authored reply pool.
        "A tree can make a plain view feel like somewhere worth remembering.", # Supply a complete casual reply.
        "I like watching grass move when everything else seems still.", # Supply a complete casual reply.
        "The smallest bird always seems to have the largest opinion.", # Supply a complete casual reply.
        "Water looks peaceful until you think about how patiently it moves things.", # Supply a complete casual reply.
        "Some stones look as though they have been waiting for a conversation for ages.", # Supply a complete casual reply.
        "A little green growing through a crack is surprisingly encouraging.", # Supply a complete casual reply.
        "There is something reassuring about a shadow changing slowly.", # Supply a complete casual reply.
        "I enjoy noticing things that have no reason to notice me back.", # Supply a complete casual reply.
        "A distant view always suggests more room for possibilities.", # Supply a complete casual reply.
        "I like the patterns branches make when you stop seeing them as branches.", # Supply a complete casual reply.
        "Occasionally the world looks arranged especially for someone who has time to look.", # Supply a complete casual reply.
        "I can watch a bird hop about for longer than I care to admit.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "nature_a": [ # Open this topic's independently authored reply pool.
        "A familiar voice heard before the person comes into view.", # Supply a complete casual reply.
        "Leaves moving gently, especially when I have nowhere urgent to be.", # Supply a complete casual reply.
        "The first little crackle of a well-behaved fire.", # Supply a complete casual reply.
        "A pot lid settling down after somebody stops fussing with it.", # Supply a complete casual reply.
        "Laughter from another room when you know everyone is safe.", # Supply a complete casual reply.
        "Footsteps approaching that you recognise without thinking.", # Supply a complete casual reply.
        "Water somewhere nearby, provided it is not dripping through the roof.", # Supply a complete casual reply.
        "The sound of a bag being put down at the end of a long walk.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "nature_b": [ # Open this topic's independently authored reply pool.
        "Yes. Clouds never seem embarrassed about changing their minds.", # Supply a complete casual reply.
        "Sometimes I imagine the sky is a very large unfinished painting.", # Supply a complete casual reply.
        "I like how much space there is above an ordinary worry.", # Supply a complete casual reply.
        "Looking upward makes some arguments seem wonderfully small.", # Supply a complete casual reply.
        "I can never decide whether a cloud looks like something or just wants attention.", # Supply a complete casual reply.
        "It is a good place to rest your eyes when the ground has had enough of them.", # Supply a complete casual reply.
        "The colours change without anyone asking whether they suit the room.", # Supply a complete casual reply.
        "I enjoy watching the light go soft towards the end of a day.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "stories": [ # Open this topic's independently authored reply pool.
        "Someone once searched a whole room for a hat they were wearing. A very determined search.", # Supply a complete casual reply.
        "I heard of a cook who named every pot. Apparently that made burning supper feel personal.", # Supply a complete casual reply.
        "A traveller once described being lost as taking the scenic route without permission.", # Supply a complete casual reply.
        "There is a story about a miser who kept a broken chair so visitors would leave sooner.", # Supply a complete casual reply.
        "I heard someone claim a stone was lucky because it had never been stolen.", # Supply a complete casual reply.
        "A person once spent an afternoon arguing with an echo. Neither conceded.", # Supply a complete casual reply.
        "I like the tale of a tailor who measured twice and worried three times.", # Supply a complete casual reply.
        "Someone told me about a singer who blamed every wrong note on a draught.", # Supply a complete casual reply.
        "I heard a story about a baker who made a loaf shaped like an apology. Everyone forgave them.", # Supply a complete casual reply.
        "There is a tale of a gardener who congratulated weeds on their enthusiasm.", # Supply a complete casual reply.
        "Someone once explained a very small fish as a very large success with modest beginnings.", # Supply a complete casual reply.
        "I heard of a person who locked an empty box because possibilities are valuable.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "stories_a": [ # Open this topic's independently authored reply pool.
        "A person polished one boot so carefully that the other looked offended.", # Supply a complete casual reply.
        "Someone gave a grand speech about thrift and lost their purse on the way home.", # Supply a complete casual reply.
        "I heard of a cook who blamed burnt soup on the spoon stirring too slowly.", # Supply a complete casual reply.
        "A traveller argued that falling asleep was simply listening with their eyes shut.", # Supply a complete casual reply.
        "Someone tried to frighten a bird away and dropped their entire lunch. The bird approved.", # Supply a complete casual reply.
        "A person asked for honest advice and then requested the pleasant version instead.", # Supply a complete casual reply.
        "I heard about a storyteller who forgot the ending and called it a mystery.", # Supply a complete casual reply.
        "Someone claimed their snoring was an attempt to keep insects away. A bold defence.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "stories_b": [ # Open this topic's independently authored reply pool.
        "An ending that makes the beginning mean something different.", # Supply a complete casual reply.
        "A character who wants something badly enough to make a foolish choice.", # Supply a complete casual reply.
        "Enough truth to recognise yourself, and enough invention to forgive the resemblance.", # Supply a complete casual reply.
        "A little surprise that feels obvious only afterwards.", # Supply a complete casual reply.
        "Someone telling it as though they are glad you stayed to listen.", # Supply a complete casual reply.
        "A pause in the right place can do more than a hundred extra words.", # Supply a complete casual reply.
        "I like stories where kindness matters without becoming a lecture.", # Supply a complete casual reply.
        "A good story knows when to end. I am still learning that part.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "luck": [ # Open this topic's independently authored reply pool.
        "I believe in checking a knot before trusting luck with it.", # Supply a complete casual reply.
        "Good luck is easier to notice when you were expecting trouble.", # Supply a complete casual reply.
        "Sometimes a fortunate day is simply a day when nothing breaks.", # Supply a complete casual reply.
        "I suspect luck favours people who pack a little extra food.", # Supply a complete casual reply.
        "I like the idea of lucky objects, but I still watch where I step.", # Supply a complete casual reply.
        "A good coincidence can improve the story of an otherwise ordinary day.", # Supply a complete casual reply.
        "I do not ask luck to do work that a little care could manage.", # Supply a complete casual reply.
        "Some people call everything fate. I find that very convenient for forgetting mistakes.", # Supply a complete casual reply.
        "I think a small kindness often comes back looking like luck.", # Supply a complete casual reply.
        "Luck is lovely company and a poor plan.", # Supply a complete casual reply.
        "I never know whether a lucky turn is lucky until much later.", # Supply a complete casual reply.
        "I consider finding someone pleasant to talk to a respectable bit of luck.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "luck_a": [ # Open this topic's independently authored reply pool.
        "I like making the last knot in a bundle neatly. It feels like a good beginning.", # Supply a complete casual reply.
        "Sometimes I keep a smooth stone for confidence, not magic.", # Supply a complete casual reply.
        "I avoid boasting about an easy journey until it is finished.", # Supply a complete casual reply.
        "I think saying nothing can go wrong is an invitation to comedy.", # Supply a complete casual reply.
        "I have little habits that make me feel ready. That is useful enough.", # Supply a complete casual reply.
        "I try not to count a good thing as guaranteed before it arrives.", # Supply a complete casual reply.
        "I always check a pocket twice after thinking its contents are safe.", # Supply a complete casual reply.
        "If something makes me feel brave without making me foolish, I allow it.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
    "luck_b": [ # Open this topic's independently authored reply pool.
        "I once noticed a loose strap just before lifting a heavy bag.", # Supply a complete casual reply.
        "A moment of hesitation has saved me from several embarrassing choices.", # Supply a complete casual reply.
        "I nearly sat on a broken chair. It complained before I committed myself.", # Supply a complete casual reply.
        "I caught a cup with my sleeve once. I could never do it again on purpose.", # Supply a complete casual reply.
        "I discovered a hole in a pocket before putting anything precious in it.", # Supply a complete casual reply.
        "A wrong turn once kept me out of an argument I did not want.", # Supply a complete casual reply.
        "I found something I had lost while searching for something less important.", # Supply a complete casual reply.
        "Once I ducked at exactly the right moment. I still take credit for it.", # Supply a complete casual reply.
    ], # Finish this topic's authored alternatives.
} # Finish the grouped casual conversation library.

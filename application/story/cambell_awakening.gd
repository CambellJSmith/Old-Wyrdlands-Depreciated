extends Node
class_name CambellAwakening
## Own the three-temple mystery separately from the locket intro and casual dialogue.

const ACCOUNTS: Array[String] = [
    "The Healer\n\nA memory rises from the stone: Cambell kneels beside the sick and shelters people abandoned by the other gods. A voice calls him the protector of those nobody else would save.",
    "The Tyrant\n\nA second memory contradicts the first. Cambell's followers beg to leave his sanctuary, but the gates remain shut. A voice says his protection became a demand: nobody under his care was allowed to leave.",
    "The Prisoner\n\nThe third memory shows the first king swearing friendship to Cambell, then sealing him behind the temple stones. A voice calls it betrayal. Was a dangerous god imprisoned, or a protector silenced?"
]
const DECREE: String = "Cambell was not simply forgotten. I found an ancient royal decree ordering his name erased and his temples sealed. That is why their doors were boarded. Our king inherited the protection order without understanding why his ancestors imposed it.\n\nI believe awakening three different temples will let your locket carry your voice to Cambell. Listen to what each temple remembers, then return to an awakened podium with the locket. We must discover whether we are recalling a lost protector or opening his prison."
const KING_REPLY: String = "I inherited the order protecting Cambell's temples. No explanation survived in the records I was given. When I granted your permission, I did not know my ancestors had ordered his name erased. If the first king sealed something there, we must learn why before we decide whether it should be freed."
const VOICE: String = "The three blue lights answer through your locket.\n\nCambell: At last, a voice that can reach me. They remember a healer, a tyrant, a prisoner. Which memory would you believe? When does protection become a prison?\n\nThe warmth fades, but the beams remain. You have spoken to Cambell. Whether he should be freed is still unanswered."
var progress: CambellAwakeningState = CambellAwakeningState.new()
@onready var _story: LocketStory = $"../LocketStory"
@onready var _beacons: TempleBeacons = $"../World/TempleBeacons"
@onready var _messages: StoryMessage = $"../StoryMessage"
@onready var _player: FirstPersonPlayer = $"../DynamicEntities/Player"
var _migrated_notice: bool = false

func _ready() -> void:
    _beacons.beacon_activated.connect(_awakened)

func _awakened(identity: String, point: Vector3) -> void:
    if not progress.awaken(identity, point): return
    var message: String = ACCOUNTS[progress.temples.size() - 1]
    if progress.temples.size() == 1:
        var warmth: String = "Your mysterious locket grows warm. " if has_locket() else "A warmth passes through the podium. "
        message = warmth + "For a moment, a voice whispers: You remembered.\n\n" + message
        message += "\n\n" + ("Your shadow ninja notices figures beyond the temple walls, watching the blue light." if _has_shadow_companion() else "Distant figures watch the blue light beyond the temple walls.")
        message += "\n\nReturn to a town wizard and ask about the voice."
    elif progress.temples.size() == 3:
        message += "\n\n" + ("Three temples are awake. Interact with an awakened podium again while carrying the locket to speak to Cambell." if progress.counsel else "Three temples are awake. Ask a town wizard how to reach the voice through your locket.")
    _messages.show_message(message)

func topic_for(npc: Villager) -> String:
    if not is_instance_valid(npc) or not npc.can_talk(): return ""
    if LocketStory._town_wizard(npc): return wizard_topic()
    if progress.counsel and npc.role == "city_king" and str(npc.get_social_record().get("npc_id", "")) == _story.progress.royal.king_id:
        return "Why Did Your Ancestors Seal Cambell's Temples?"
    return ""

func ask(npc: Villager) -> String:
    if topic_for(npc).is_empty(): return ""
    return ask_wizard() if LocketStory._town_wizard(npc) else KING_REPLY

func wizard_topic() -> String:
    if progress.temples.is_empty(): return ""
    return "About The Voice In Cambell's Temple" if not progress.counsel else "What Have Cambell's Temples Revealed?"

func ask_wizard() -> String:
    if progress.temples.is_empty(): return ""
    if progress.learn_decree(): return DECREE
    var response: String = DECREE + "\n\nAwakened temples: %d / 3." % progress.temples.size()
    for index: int in range(progress.temples.size()): response += "\n\n" + ACCOUNTS[index]
    if progress.communed: response += "\n\nYou reached Cambell, but his answer leaves us with the same question: protector or prisoner? Do not mistake being remembered for being innocent."
    return response

func has_locket() -> bool:
    return LocketStory._has_locket(_player.get_node("PlayerInventory") as PlayerInventory)

func can_commune(podium: TemplePodium) -> bool:
    return is_instance_valid(podium) and progress.can_commune() and _story.has_temple_permission() and has_locket() and _beacons.activated.has(podium.temple_id)

func commune(podium: TemplePodium) -> bool:
    if not can_commune(podium) or not progress.commune(): return false
    _messages.show_message(VOICE)
    return true

func _has_shadow_companion() -> bool:
    for actor: Node in get_tree().get_nodes_in_group(NpcAdventureCompanion.PARTY_GROUP):
        if actor is Villager and actor.model_index == 12 and not actor.health.is_dead(): return true
    return false

func snapshot() -> Dictionary:
    return progress.snapshot()

func restore(data: Dictionary) -> void:
    progress.restore(data)
    _migrated_notice = false
    if data.is_empty():
        for identity: String in _beacons.activated:
            progress.awaken(identity, _beacons.activated[identity])
        _migrated_notice = not progress.temples.is_empty()

func _process(_delta: float) -> void:
    if not _migrated_notice or _messages.is_open() or not _player.is_physics_processing(): return
    var terrain: InfiniteTerrain = get_node("../World/Terrain") as InfiniteTerrain
    if _player.can_receive_radiant_encounter(terrain) and terrain.local_to_world_position(_player.global_position).distance_to(progress.first_point) < 50:
        _migrated_notice = false
        _messages.show_message("The locket stirs in the light of this awakened temple. A voice whispers: You remembered.\n\n" + ACCOUNTS[0] + "\n\nReturn to a town wizard and ask about the voice.")

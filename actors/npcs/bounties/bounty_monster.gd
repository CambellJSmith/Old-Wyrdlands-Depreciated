extends Villager # Use existing monster models, health, equipment, loot, animation and native movement.
class_name BountyMonster # Compose only the encounter-specific target selection behavior.

var human_form: bool = false
var accuser: String = "The person who sent you"

func get_dialogue_opening() -> String:
    if human_form:
        return "%s hates me. He is falsely accusing me of being a monster and attacking people. I haven't done what he says. Please, hear my side before you believe him." % accuser
    return super.get_dialogue_opening()

func can_adventure_with_player(_player: FirstPersonPlayer) -> bool:
    return false

func become_monster(model: int, player: FirstPersonPlayer) -> void:
    if not human_form or health.is_dead(): return
    get_social_record()["bounty_human_affection"] = get_affection()
    var owner: Node = _dialogue_owner.get_ref() if _dialogue_owner != null else null
    if is_instance_valid(owner) and owner.has_method("close_dialogue"):
        owner.close_dialogue() # Return player controls before the encounter turns hostile.
    _replace_form(model) # Swap visuals in place without touching health, inventory or physical position.
    human_form = false
    name = "%s Bounty Target" % BountyJournal.MONSTERS[model]
    combat.free() # Release the peaceful controller and its signal subscriptions.
    combat = _create_combat()
    combat.name = "Combat"
    add_child(combat)
    combat.configure(self, affection, _loot_record.health)
    set_affection(AffectionState.HATE)
    combat.target = player

func _create_combat() -> NpcCombat: # Select the focused combat component before ordinary actor initialization.
    return NpcCombat.new() if human_form else BountyCombat.new() # Daytime humans use ordinary peaceful NPC behavior.

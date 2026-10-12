extends Villager # Use existing monster models, health, equipment, loot, animation and native movement.
class_name BountyMonster # Compose only the encounter-specific target selection behavior.

func _create_combat() -> NpcCombat: # Select the focused combat component before ordinary actor initialization.
    return BountyCombat.new() # Reuse the existing actor controller with player-only target eligibility.

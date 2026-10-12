extends NpcCombat # Reuse existing attacks, damage, perception and cooldowns for a bounty encounter.
class_name BountyCombat # Keep the reported monster focused on the arriving player.

func eligible(body: Node3D) -> bool: # Keep ordinary bystanders from distracting the requested player encounter.
    return is_instance_valid(body) and body.is_in_group("player") and super.eligible(body) # Preserve actual living-player and hostility checks while focusing encounter ownership.

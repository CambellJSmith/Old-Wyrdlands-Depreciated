# Cambell temple guards

Each streamed temple owns a shadow ninja watch. Two guards use the existing shadow-person rig, animations, combat, loot and saved NPC relationships, with stable identities derived from the temple and guard slot. Guards instantiate one at a time through generation operation admission when the player comes within 120 metres, and deactivate outside that range or during interior/loading ownership. Unloading the temple releases its guards and any active conversation.

Guards patrol the ground in front of the temple stairs. One nearby peaceful guard approaches a visitor and opens the ordinary dialogue menu within 3.2 metres and clear line of sight: “You are not allowed to be here.” The warning directs the player to obtain royal permission. Other menus, swimming, flying, climbing, combat and death prevent unsolicited conversation. One warning is given per visit; leaving beyond 85 metres resets it. Guards stay within their approach grounds and cannot be recruited away from duty.

Royal permission stops interceptions and changes manual greetings to acknowledge the player's right to enter. The warning itself never starts combat; existing combat and persistent death rules remain authoritative.

`tests/check_shadow_ninja_guards.gd` covers physical approach, automatic and manual dialogue, input ownership, occlusion, repeat suppression, permission changes, non-recruitment, interior deactivation and persistent identities/death through unloading. Existing temple and dialogue checks cover the shared composition.

extends RefCounted # Retain exterior processing and visibility while the player occupies a detached room.
class_name InteriorExteriorState # Keep scene suspension separate from building travel and room construction.

var _states: Array[Dictionary] = [] # Own the exact prior state of each suspended exterior root.

func suspend(game: Node, player: Node) -> void: # Freeze exterior streaming before moving its tracked player indoors.
    if not _states.is_empty(): return # Preserve the original states across repeated suspension requests.
    var world: Node = game.get_node_or_null("World") # Resolve the exterior composition without requiring preview fixtures to provide it.
    if world != null: # Suspend world geometry and streaming while retaining shared lighting.
        for child: Node in world.get_children(): # Cover terrain, settlements and other world-owned streamers.
            if child is DirectionalLight3D or child is WorldEnvironment: continue # Keep the existing light and environment available inside.
            _capture(child) # Stop exterior simulation and hide unrelated geometry.
    for path: String in ["WorldDecorations", "GroundFlora", "DenseGroundCover", "EnemyCamps", "DungeonSystem", "CitySpace"]: # Suspend exterior systems composed beside the world root.
        var node: Node = game.get_node_or_null(NodePath(path)) # Resolve optional exterior systems without hard dependencies.
        if node != null: _capture(node) # Retain already-disabled city wilderness states exactly.
    var entities: Node = game.get_node_or_null("DynamicEntities") # Resolve actors independently from terrain ownership.
    if entities != null: # Prevent exterior actors and companions from chasing the detached interior coordinates.
        for child: Node in entities.get_children(): # Retain the player's own simulation and UI ownership.
            if child != player: _capture(child) # Suspend only actors outside the room.

func restore() -> void: # Restore the exterior before the player resumes movement at its doorway.
    for state: Dictionary in _states: # Visit each retained root once.
        if not is_instance_valid(state.node): continue # Validate retained references before assigning a freed instance to a typed node.
        var node: Node = state.node # Resolve the surviving exterior instance.
        node.process_mode = state.mode # Restore the exact prior mode instead of enabling already-suspended wilderness.
        if node is Node3D: (node as Node3D).visible = state.visible # Preserve originally hidden roots.
    _states.clear() # Release scene references after returning exterior ownership.

func _capture(node: Node) -> void: # Snapshot one exterior root before suspending its inherited subtree.
    _states.append({"node": node, "mode": node.process_mode, "visible": (node as Node3D).visible if node is Node3D else false}) # Retain processing and visibility independently.
    node.process_mode = Node.PROCESS_MODE_DISABLED # Disable exterior callbacks and their inherited physics objects.
    if node is Node3D: (node as Node3D).visible = false # Keep distant terrain and city surfaces out of interior window views.

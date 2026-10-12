extends RefCounted # Plan bounded exterior walks without evaluating an entire settlement grid every frame.
class_name NpcHouseholdPath # Keep household wayfinding separate from actor movement and interior navigation.

static func find(start: Vector2, goal: Vector2, allowed: Callable) -> Array[Vector2]: # Find a short checked route from a patrol street to the resident's entrance.
    var result: Array[Vector2] = [] # Retain only a successfully connected route.
    var first: Vector2i = Vector2i(start.round()) # Resolve the local metre-grid start.
    var last: Vector2i = Vector2i(goal.round()) # Resolve the local metre-grid entrance.
    var low: Vector2i = first.min(last) - Vector2i(12, 12) # Bound the search around this actual trip.
    var high: Vector2i = first.max(last) + Vector2i(12, 12) # Retain room for street detours.
    var open: Array[Vector2i] = [first] # Own the binary heap of candidate cells.
    var priorities: Array[float] = [0.0] # Retain heap priorities independently from actor state.
    var costs: Dictionary[Vector2i, float] = {first: 0.0} # Retain best discovered travel cost.
    var parents: Dictionary[Vector2i, Vector2i] = {} # Reconstruct a connected route after reaching the entrance.
    var checked: Dictionary[Vector2i, bool] = {first: true} # Cache walkability once per bounded search.
    var visited: int = 0 # Bound work for malformed or inaccessible plots.
    while not open.is_empty() and visited < 4096: # Stop after a bounded number of search expansions.
        var cell: Vector2i = _pop(open, priorities) # Expand the cheapest current candidate.
        if cell == last or Vector2(cell).distance_to(goal) < 0.9: # Accept an entrance-adjacent final grid cell.
            last = cell # Retain the actual reached grid cell.
            while cell != first: # Reconstruct the connected checked walk.
                result.push_front(Vector2(cell)) # Preserve ordered exterior waypoints.
                cell = parents[cell] # Follow the selected predecessor.
            result.push_front(start) # Retain the actor's actual current position.
            result.append(goal) # Finish at the real entrance rather than its grid approximation.
            return result # Supply a complete bounded walk.
        visited += 1 # Charge one expanded cell to the work budget.
        for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: # Avoid diagonal corner cutting around house bounds.
            var next: Vector2i = cell + direction # Inspect an adjacent metre-grid cell.
            if next.x < low.x or next.y < low.y or next.x > high.x or next.y > high.y: continue # Retain the trip's bounded search rectangle.
            if not checked.has(next): checked[next] = bool(allowed.call(Vector2(next))) # Sample each exterior location only once.
            if not checked[next]: continue # Keep routes off water, buildings and blocked city plots.
            var cost: float = costs[cell] + 1.0 # Accumulate physical grid distance.
            if costs.has(next) and costs[next] <= cost: continue # Keep the cheaper discovered route.
            parents[next] = cell # Retain this successful predecessor.
            costs[next] = cost # Remember the best discovered travel cost.
            _push(open, priorities, next, cost + Vector2(next).distance_to(goal)) # Favor candidates that approach the actual entrance.
    return result # Wait safely instead of teleporting through an inaccessible exterior.

static func _push(cells: Array[Vector2i], priorities: Array[float], cell: Vector2i, priority: float) -> void: # Admit a candidate through a small binary min-heap.
    var index: int = cells.size() # Retain the new leaf index.
    cells.append(cell) # Append candidate ownership.
    priorities.append(priority) # Append its matching priority.
    while index > 0: # Restore heap order toward the root.
        var parent: int = (index - 1) / 2 # Resolve the predecessor heap node.
        if priorities[parent] <= priority: break # Stop after restoring the minimum-priority invariant.
        cells[index] = cells[parent] # Shift the parent down one level.
        priorities[index] = priorities[parent] # Keep cell and priority ownership aligned.
        index = parent # Continue toward the root.
    cells[index] = cell # Place the admitted candidate at its final heap position.
    priorities[index] = priority # Retain its matching priority.

static func _pop(cells: Array[Vector2i], priorities: Array[float]) -> Vector2i: # Remove the cheapest candidate without a linear frontier scan.
    var result: Vector2i = cells[0] # Retain the cheapest candidate.
    var leaf: Vector2i = cells.pop_back() # Remove the final heap leaf.
    var priority: float = priorities.pop_back() # Remove its matching priority.
    if cells.is_empty(): return result # Finish after consuming the final candidate.
    var index: int = 0 # Restore heap ordering from the root.
    while index * 2 + 1 < cells.size(): # Inspect the next pair of child candidates.
        var child: int = index * 2 + 1 # Resolve the left child.
        if child + 1 < cells.size() and priorities[child + 1] < priorities[child]: child += 1 # Prefer the cheaper sibling.
        if priority <= priorities[child]: break # Stop when the removed leaf fits this position.
        cells[index] = cells[child] # Shift the cheaper child upward.
        priorities[index] = priorities[child] # Keep cell and priority ownership aligned.
        index = child # Continue restoring heap order downward.
    cells[index] = leaf # Place the retained leaf at its restored heap position.
    priorities[index] = priority # Retain its matching priority.
    return result # Supply the cheapest original candidate.

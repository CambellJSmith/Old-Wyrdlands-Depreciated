# Passing other NPCs

Nearby peaceful NPCs predict capsule conflicts before contact, choose a consistent passing side, and briefly retain that preference to avoid mirrored sidesteps. Opposing pairs share the priority actor's preference when a wall blocks the usual side. Faster followers choose their own overtaking lane. Waiting actors remain solid obstacles.

When no safe passing lane exists, one actor yields while the other backs toward open ground. This keeps the original waypoint, travel direction and journey destination. Ordinary collision stays enabled. Passing candidates must satisfy existing walkability checks along the step and a capsule sweep against static geometry; this keeps avoidance off water, cliffs and bridge edges. Exterior household walks use the same steering with their own entrance and slope checks. Household interior navigation retains its room and stair reservations. Combat movement keeps its existing ownership.

Decisions run at most every 0.12 seconds for near actors, use the shared actor spatial index and consider at most eight closest neighbours. Distant lightweight travel retains its existing cadence. `npcs.avoidance` separates this work in profiler exports.

`tests/check_local_avoidance.gd` exercises actual moving capsules: head-on passing, recovery from an already blocked pair, stationary actors, overtaking, two opposing three-person groups, and a single-file crossing that requires retreat to wider ground. It verifies that actors stay on the deck and keep their route and collision ownership.

# Mountain terrain

Temperate mountain ranges use broad shoulders, long connected summits and roughly 62–82 metre vertical shelf spacing. Continuous bench curves flatten the shelves and connect them with ramps; heights are never snapped into vertical steps. Relief is sized for the available horizontal space rather than forming narrow high cones. The underlying geological ranges use the same continuous bench function.

The player retains the existing 45-degree walking limit. `tests/check_mountain_ranges.gd` finds actual final-height summits across five regions, searches routes from surrounding low-uplift ground with a conservative 40-degree coarse limit, then checks the routes every eight metres against the walking limit. At least 80 percent of sampled summits must be reachable without climbing. Steep alternative faces and distinctive biome cores remain possible.

Generation revision 4 enables existing exterior save clearance repair. Road and ferry cache revision 8 rebuilds approaches against the reshaped ground; terrain chunk fingerprints include the changed sampler sources.

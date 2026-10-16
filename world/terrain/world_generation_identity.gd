extends RefCounted # Defines immutable save compatibility without terrain scene dependencies.
class_name WorldGenerationIdentity # Shares world identity between pure file validation and procedural generation.

const SEED: int = 742_913 # Retains the established deterministic landscape identity.
const REVISION: int = 4 # Regenerates walkable mountain shelves and repairs older exterior save clearance.

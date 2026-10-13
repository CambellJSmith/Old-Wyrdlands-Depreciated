extends RefCounted # Defines immutable save compatibility without terrain scene dependencies.
class_name WorldGenerationIdentity # Shares world identity between pure file validation and procedural generation.

const SEED: int = 742_913 # Retains the established deterministic landscape identity.
const REVISION: int = 2 # Retains the established basin terrain revision.

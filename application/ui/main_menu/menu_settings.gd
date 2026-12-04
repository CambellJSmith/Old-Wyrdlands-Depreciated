extends RefCounted # Mirrors shared preferences for gameplay and owns the Wyrdlands-only autosave settings.
class_name MenuSettings # Shares validated configuration with menu and gameplay composition.

const FILE: String = "user://settings.cfg" # Keeps game-specific preferences outside repository assets.
static var look_sensitivity: float = 1.0 # Mirrors the shared mouse sensitivity.
static var controller_sensitivity: float = 1.0 # Mirrors the shared controller sensitivity.
static var controller_deadzone: float = 0.2 # Mirrors the shared controller deadzone.
static var invert_look: bool = false # Mirrors the shared vertical inversion.
static var autosave_enabled: bool = true # Controls periodic automatic saving independently from manual saving.
static var autosave_interval: float = 60.0 # Supplies the periodic save scheduler cadence.
static var _loaded: bool = false # Prevents disk reads during repeated scene startup or input handling.

static func load_preferences() -> void: # Reads and validates optional configuration once per process.
    if _loaded: return # Reuses already loaded preferences without file work.
    _loaded = true # Claims initialization before applying optional values.
    var config: ConfigFile = ConfigFile.new() # Uses plain configuration rather than executable resources.
    if config.load(FILE) == OK: # Retains safe defaults when no configuration exists.
        autosave_enabled = config.get_value("save", "enabled", true) == true # Retains independent periodic save ownership.
        autosave_interval = _number(config.get_value("save", "interval", 60.0), 30.0, 300.0, 60.0) # Bounds periodic work without allowing invalid intervals.
    sync_shared() # Takes every shared preference from the Oddity settings file.

static func sync_shared() -> void: # Refreshes mirrored values after a live shared change.
    var shared: Dictionary = OddityManifest.settings
    look_sensitivity = float(shared.get("mouse_sensitivity", 1.0))
    controller_sensitivity = float(shared.get("controller_sensitivity", 1.0))
    controller_deadzone = float(shared.get("controller_deadzone", 0.2))
    invert_look = bool(shared.get("invert_y", false))

static func _number(value: Variant, minimum: float, maximum: float, fallback: float) -> float: # Rejects malformed or non-finite configuration values.
    if not (value is float or value is int) or not is_finite(float(value)): return fallback # Retains a safe usable preference.
    return clampf(float(value), minimum, maximum) # Normalizes valid numeric values.

static func save_preferences() -> Error: # Persists only the Wyrdlands-owned autosave preferences.
    var config: ConfigFile = ConfigFile.new() # Builds a plain local configuration file.
    config.set_value("save", "enabled", autosave_enabled) # Stores periodic-save preference.
    config.set_value("save", "interval", autosave_interval) # Stores periodic-save cadence.
    return config.save(FILE) # Keeps shared preferences in the Oddity settings file only.

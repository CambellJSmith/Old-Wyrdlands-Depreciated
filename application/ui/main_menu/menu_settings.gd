extends RefCounted # Owns small persistent settings without a global scene singleton.
class_name MenuSettings # Shares validated configuration with menu and gameplay composition.

const FILE: String = "user://settings.cfg" # Keeps user preferences outside repository assets.
static var look_sensitivity: float = 1.0 # Scales mouse and controller look through one shared preference.
static var controller_sensitivity: float = 1.0
static var controller_deadzone: float = 0.2
static var invert_look: bool = false # Controls vertical look direction.
static var autosave_enabled: bool = true # Controls periodic automatic saving independently from manual saving.
static var autosave_interval: float = 60.0 # Supplies the periodic save scheduler cadence.
static var master_volume: float = 0.85 # Controls the full application audio mix.
static var music_volume: float = 0.5 # Controls original menu ambience separately.
static var interface_volume: float = 0.6 # Controls menu selection feedback separately.
static var _loaded: bool = false # Prevents disk reads during repeated scene startup or input handling.

static func load_preferences() -> void: # Reads and validates optional configuration once per process.
    if _loaded: return # Reuses already loaded preferences without file work.
    _loaded = true # Claims initialization before applying optional values.
    var config: ConfigFile = ConfigFile.new() # Uses plain configuration rather than executable resources.
    if config.load(FILE) == OK: # Retains safe defaults when no configuration exists.
        look_sensitivity = _number(config.get_value("input", "sensitivity", 1.0), 0.2, 3.0, 1.0) # Bounds look scaling independently from frame rate.
        controller_sensitivity = _number(config.get_value("input", "controller_sensitivity", 1.0), 0.2, 3.0, 1.0)
        controller_deadzone = _number(config.get_value("input", "controller_deadzone", 0.2), 0.05, 0.4, 0.2)
        invert_look = config.get_value("input", "invert", false) == true # Accepts only explicit enabled state.
        autosave_enabled = config.get_value("save", "enabled", true) == true # Retains independent periodic save ownership.
        autosave_interval = _number(config.get_value("save", "interval", 60.0), 30.0, 300.0, 60.0) # Bounds periodic work without allowing invalid intervals.
        master_volume = _number(config.get_value("audio", "master", 0.85), 0.0, 1.0, 0.85) # Validates the application mix preference.
        music_volume = _number(config.get_value("audio", "music", 0.5), 0.0, 1.0, 0.5) # Validates the background music preference.
        interface_volume = _number(config.get_value("audio", "interface", 0.6), 0.0, 1.0, 0.6) # Validates menu feedback volume.
    apply_audio() # Applies the resulting preferences immediately.
    var shared: Dictionary = OddityManifest.settings
    look_sensitivity = float(shared.get("mouse_sensitivity", look_sensitivity))
    controller_sensitivity = float(shared.get("controller_sensitivity", controller_sensitivity))
    controller_deadzone = float(shared.get("controller_deadzone", controller_deadzone))
    invert_look = bool(shared.get("invert_y", invert_look))
    master_volume = float(shared.get("master_volume", master_volume))
    music_volume = float(shared.get("music_volume", music_volume))
    interface_volume = float(shared.get("effects_volume", interface_volume))
    apply_audio()

static func _number(value: Variant, minimum: float, maximum: float, fallback: float) -> float: # Rejects malformed or non-finite configuration values.
    if not (value is float or value is int) or not is_finite(float(value)): return fallback # Retains a safe usable preference.
    return clampf(float(value), minimum, maximum) # Normalizes valid numeric values.

static func apply_audio() -> void: # Creates optional audio buses and applies bounded mix levels.
    for title: String in ["Menu Music", "Menu Interface"]: # Keeps ambience and UI feedback independent from gameplay audio.
        if AudioServer.get_bus_index(title) < 0: # Avoids duplicating authored buses.
            AudioServer.add_bus() # Adds one mixer destination when absent.
            AudioServer.set_bus_name(AudioServer.bus_count - 1, title) # Gives the destination a stable readable identity.
    _volume("Master", master_volume) # Applies the complete application mix.
    _volume("Menu Music", music_volume) # Applies original menu ambience volume.
    _volume("Menu Interface", interface_volume) # Applies menu navigation feedback volume.

static func _volume(bus: String, value: float) -> void: # Applies exact silence without logarithm errors.
    var index: int = AudioServer.get_bus_index(bus) # Resolves the native mixer destination once.
    AudioServer.set_bus_mute(index, value <= 0.0) # Supports a true muted preference.
    AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.0001))) # Applies a safe logarithmic volume conversion.

static func save_preferences() -> Error: # Persists only validated menu-owned preferences.
    var config: ConfigFile = ConfigFile.new() # Builds a plain local configuration file.
    config.set_value("input", "sensitivity", look_sensitivity) # Stores shared look scaling.
    config.set_value("input", "controller_sensitivity", controller_sensitivity)
    config.set_value("input", "controller_deadzone", controller_deadzone)
    config.set_value("input", "invert", invert_look) # Stores vertical look direction.
    config.set_value("save", "enabled", autosave_enabled) # Stores periodic-save preference.
    config.set_value("save", "interval", autosave_interval) # Stores periodic-save cadence.
    config.set_value("audio", "master", master_volume) # Stores full mix level.
    config.set_value("audio", "music", music_volume) # Stores original ambience level.
    config.set_value("audio", "interface", interface_volume) # Stores UI feedback level.
    apply_audio() # Applies mix changes before persistence completes.
    var local_result: Error = config.save(FILE) # Keeps existing Wyrdlands-only save preferences intact.
    var shared: Dictionary = OddityManifest.settings.duplicate(true)
    shared["mouse_sensitivity"] = look_sensitivity
    shared["controller_sensitivity"] = controller_sensitivity
    shared["controller_deadzone"] = controller_deadzone
    shared["invert_y"] = invert_look
    shared["master_volume"] = master_volume
    shared["music_volume"] = music_volume
    shared["effects_volume"] = interface_volume
    var shared_result: Error = OddityManifest.save_settings(shared)
    return local_result if local_result != OK else shared_result

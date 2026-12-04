extends Control # Owns the new-game introduction before gameplay starts.

const GAME_SCENE: String = "res://application/game/game.tscn" # Continues the staged new-game request into the existing world scene.
const MAIN_MENU_SCENE: String = "res://application/ui/main_menu/main_menu.tscn" # Restores the title screen if gameplay cannot open.
const INTRO_VIDEO_PATH: String = "res://media/Wyrd.ogv" # Uses the Godot-native Ogg Theora copy of the introduction.
const SKIP_GUARD_SECONDS: float = 0.35 # Prevents the input that confirmed New Game from immediately skipping playback.
@onready var _frame: AspectRatioContainer = $VideoFrame # Preserves the source frame proportions at arbitrary window sizes.
@onready var _video: VideoStreamPlayer = $VideoFrame/Video # Owns decoding, embedded audio, playback, and completion signalling.
# Cue times in seconds, measured from the film's soundtrack: [start, end, text].
const SUBTITLE_CUES: Array = [[0.6, 2.5, "The Wyrdlands are in danger."], [2.9, 4.9, "Rise, my forgotten champion."]]
const CAPTION_CUES: Array = [[4.9, 7.0, "[Thunder gathers]"], [7.0, 9.0, "[Lightning strikes the grave]"], [14.2, 15.1, "[Thunder peals]"]]
const SUBTITLE_SIZES: Dictionary = {"small": 18, "medium": 24, "large": 34}
const FLASH_SHADER: String = "shader_type canvas_item;\nvoid fragment() { vec4 c = texture(TEXTURE, UV); float l = max(dot(c.rgb, vec3(0.299, 0.587, 0.114)), 0.001); float soft = l > 0.45 ? 0.45 + (l - 0.45) * 0.3 : l; COLOR = vec4(c.rgb * (soft / l), c.a); }"
@onready var _subtitle: Label = $Subtitle # Presents the spoken line.
@onready var _caption: Label = $Caption # Presents meaningful non-speech sounds.
var _elapsed: float = 0.0 # Tracks how long this scene has owned input.
var _aspect_ready: bool = false # Avoids recalculating source proportions after the first decoded frame.
var _transitioning: bool = false # Prevents duplicate world transitions from finish and skip arriving together.

func _ready() -> void: # Loads and starts the introduction without altering the staged game-session request.
    add_to_group(OddityManifest.PROMPT_GROUP) # Refreshes visible prompts when the prompt choice changes.
    refresh_prompts() # Applies subtitle size and flash softening before playback.
    get_node("/root/Music").set_cinematic(true) # Let the cinematic retain its embedded soundtrack.
    get_tree().paused = false # Ensures playback advances even if the previous scene had paused the tree.
    Input.mouse_mode = Input.MOUSE_MODE_HIDDEN # Keeps the pointer off the cinematic presentation.
    _video.finished.connect(_finish) # Continues automatically when native playback reaches the end.
    var stream_resource: Resource = load(INTRO_VIDEO_PATH) # Loads the imported Theora resource only when the intro is actually needed.
    var stream: VideoStream = stream_resource as VideoStream # Restricts playback to a valid Godot video stream.
    if stream == null: # Recovers safely if the media file is missing or fails import.
        _finish() # Continues into gameplay rather than trapping New Game on a blank screen.
        return # Stops setup after fallback transition begins.
    _video.bus = &"Speech" # The film's single soundtrack carries the narration.
    _video.stream = stream # Assigns the validated native video resource.
    _video.play() # Starts playback explicitly so failure handling remains under this controller.

func _process(delta: float) -> void: # Tracks skip safety, aspect discovery, and playback failure without polling expensive game state.
    _elapsed += delta # Advances the small local input guard using frame-rate-independent time.
    _update_text(_video.stream_position) # Keeps subtitles and captions in step with playback.
    if not _aspect_ready: # Resolves the real source ratio once a decoded video texture exists.
        var texture: Texture2D = _video.get_video_texture() # Reads the decoder-owned current frame texture without copying image data.
        if texture != null: # Waits until the decoder has published a usable frame.
            var source_size: Vector2 = texture.get_size() # Reads only the source frame dimensions.
            if source_size.y > 0.0: # Avoids division until the frame reports a valid height.
                _frame.ratio = source_size.x / source_size.y # Fits the film without stretching its proportions.
                _aspect_ready = true # Stops further aspect work after the first valid frame.
    if not _transitioning and _elapsed >= SKIP_GUARD_SECONDS and not _video.is_playing(): # Detects decoder failure paths that may not emit finished.
        _finish() # Falls through to gameplay when playback cannot remain active.

func _input(event: InputEvent) -> void: # Allows deliberate keyboard, controller, or mouse skipping after the confirmation guard.
    if _transitioning or _elapsed < SKIP_GUARD_SECONDS or event.is_echo(): # Protects scene changes from repeat input and confirmation carry-over.
        return # Leaves input untouched until skipping is safe.
    var skip_requested: bool = false # Records only a fresh digital press as a cinematic skip.
    if event is InputEventKey: # Accepts any physical keyboard key without adding project actions.
        skip_requested = (event as InputEventKey).pressed # Requires the press edge rather than key release.
    elif event is InputEventJoypadButton: # Accepts any controller button consistently across mappings.
        skip_requested = (event as InputEventJoypadButton).pressed # Requires the press edge rather than release.
    elif event is InputEventMouseButton: # Accepts a deliberate mouse-button press for desktop users.
        skip_requested = (event as InputEventMouseButton).pressed # Requires the press edge rather than release.
    if skip_requested: # Applies the same transition path as natural video completion.
        get_viewport().set_input_as_handled() # Prevents the skip press from leaking into another local input owner.
        _finish() # Stops playback and enters gameplay once.

func _finish() -> void: # Ends playback exactly once and hands the staged New Game request to gameplay.
    if _transitioning: # Coalesces finish, skip, and decoder-failure paths.
        return # Keeps only the first transition authoritative.
    _transitioning = true # Locks playback and input before changing scenes.
    _video.stop() # Releases active decoding before the intro scene leaves the tree.
    var result: Error = get_tree().change_scene_to_file(GAME_SCENE) # Continues with the existing staged GameSessionRequest values.
    if result == OK: # Leaves successful scene replacement to the scene tree.
        return # Avoids mutating the request after gameplay accepted it.
    GameSessionRequest.new_game = false # Clears the failed staged new-game intent before returning to title.
    GameSessionRequest.slot = "" # Removes any stale explicit save-slot request.
    GameSessionRequest.folder = "" # Releases the failed playthrough destination from transition state.
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE # Restores title-screen pointer ownership after failure.
    _transitioning = false # Allows the title scene to resume normal input if it opens successfully.
    push_error("Could Not Open The Game Scene After Intro") # Records the failed world transition for diagnostics.
    get_tree().change_scene_to_file(MAIN_MENU_SCENE) # Returns to a known-safe authored screen instead of leaving a dead cinematic.

func _exit_tree() -> void:
    get_node("/root/Music").set_cinematic(false)

func refresh_prompts() -> void: # Applies live accessibility preferences to the film.
    var text_size: int = SUBTITLE_SIZES.get(str(OddityManifest.settings.get("subtitle_size", "medium")), 24)
    for label: Label in [_subtitle, _caption]:
        label.add_theme_font_size_override("font_size", text_size)
    var softened: ShaderMaterial = null
    if bool(OddityManifest.settings.get("flash_reduction", false)): # Softens the film's lightning highlights.
        var shader: Shader = Shader.new()
        shader.code = FLASH_SHADER
        softened = ShaderMaterial.new()
        softened.shader = shader
    _video.material = softened

func _update_text(time: float) -> void: # Shows only the cues the player has asked for.
    _subtitle.text = _cue(SUBTITLE_CUES, time) if bool(OddityManifest.settings.get("subtitles", true)) else ""
    _caption.text = _cue(CAPTION_CUES, time) if bool(OddityManifest.settings.get("sound_captions", false)) else ""

func _cue(cues: Array, time: float) -> String:
    for cue: Array in cues:
        if time >= float(cue[0]) and time < float(cue[1]): return str(cue[2])
    return ""

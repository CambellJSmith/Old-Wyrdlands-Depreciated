extends Node # Supplies original menu ambience and lightweight selection feedback.

@onready var _ambience: AudioStreamPlayer = $Ambience # Uses the editor-authored background player.
@onready var _feedback: AudioStreamPlayer = $Feedback # Uses the separate editor-authored UI player.

func _ready() -> void: # Builds small reusable wave resources once per menu instance.
    MenuSettings.load_preferences() # Creates and applies mixer destinations before menu audio begins.
    _ambience.bus = &"Menu Music" # Routes ambience through its configured native mixer bus.
    _feedback.bus = &"Menu Interface" # Routes UI feedback through its separate configured mixer bus.
    _ambience.stream = _wave(8.0, true) # Creates an original quiet tonal bed without copyrighted soundtrack assets.
    _feedback.stream = _wave(0.045, false) # Shares one short navigation sound across all controls.
    _ambience.play() # Starts ambience only while the title scene is active.

func feedback() -> void: # Plays bounded UI feedback without adding transient players.
    _feedback.play() # Restarts the shared click resource for deliberate actions.

func _wave(seconds: float, ambient: bool) -> AudioStreamWAV: # Synthesizes signed PCM data once rather than during each frame.
    var rate: int = 8000 # Sets the synthesis sample rate.
    var count: int = int(seconds * rate) # Bounds the generated sample buffer.
    var data: PackedByteArray = PackedByteArray() # Owns the reusable PCM samples.
    data.resize(count * 2) # Reserves the entire signed sample buffer before filling it.
    for index: int in range(count): # Generates each sample once during initialization.
        var time: float = float(index) / float(rate) # Resolves the current synthesis phase.
        var envelope: float = 1.0 if ambient else pow(1.0 - float(index) / float(count), 3.0) # Fades short feedback smoothly.
        var sample: float = (sin(TAU * 55.0 * time) * 0.55 + sin(TAU * 82.5 * time) * 0.3 + sin(TAU * 110.0 * time) * 0.15) * 0.1 if ambient else sin(TAU * 760.0 * time) * envelope * 0.12 # Creates a restrained original chord or confirmation tone.
        data.encode_s16(index * 2, int(sample * 32767.0)) # Stores signed samples in the native waveform format.
    var wave: AudioStreamWAV = AudioStreamWAV.new() # Owns the reusable playback resource.
    wave.format = AudioStreamWAV.FORMAT_16_BITS # Matches the PCM buffer encoding.
    wave.mix_rate = rate # Supplies the synthesis rate to playback.
    wave.data = data # Transfers the completed sample buffer.
    if ambient: # Keeps the sustained chord seamless across repeated playback.
        wave.loop_mode = AudioStreamWAV.LOOP_FORWARD # Enables native looping without per-frame audio work.
        wave.loop_end = count # Uses the exact waveform boundary.
    return wave # Returns one immutable resource for the authored audio player.

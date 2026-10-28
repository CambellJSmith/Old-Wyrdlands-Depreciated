# Threads of Wyrd — original Wyrdlands soundtrack

24 original instrumental compositions, approximately 116 minutes in total. Every cue
contains 112 composed bars and lasts 3:40–6:28. Runtime music is stereo 44.1 kHz Ogg
Vorbis, rendered from the editable MIDI scores in `source/`.

Every track uses explicit song form:

**Intro → Verse 1 → Pre-chorus → Chorus → Verse 2 → Pre-chorus → Chorus → Bridge → Final chorus → Outro.**

The verses use an eight-bar question-and-answer melody in a lower register, with
space between phrases and restrained accompaniment. Verse 2 develops the closing
response and adds instrumental replies. Four-bar pre-choruses rise melodically and
build toward the chorus, with a held dominant and a percussion fill in energetic cues.

Each 16-bar chorus states a separate, higher-register melodic hook with longer notes,
a recurring rhythm and wider chord voicings. The exact lead melody and harmony return
in all three choruses so the refrain is recognizable. The final chorus adds a full
countermelody and stronger dynamics. These are instrumental verses and choruses;
there are no vocals or lyrics.

The 16-bar bridge introduces a third melody with different phrase lengths and a new
harmonic progression. It drops the arpeggio bed and high hats, uses a high pedal and
half-time percussion, then rebuilds with toms into the final chorus. Intro and outro
quote the hook and resolve the song. Instrument choices and energy remain specific
to each game context. Static peak normalization preserves the section dynamics.
Whole-cue loops retain the final cadence and a short breath before the opening returns.

| Context | Cue |
| --- | --- |
| Main menu | The Thread of Wyrd |
| Temperate wilderness, roads | Where the Old Roads Wander |
| Temperate night | Lanterns Beyond the Treeline |
| Ice flats | A Crown of Frozen Stars |
| River valley and waterfalls | The River Remembers |
| Volcanic islands | Under the Ember Crown |
| High terrain outside biome cores | Stone Above the Clouds |
| Swimming and ferries | Across the Silver Water |
| Settlements and homesteads | Smoke Above the Hearths |
| Detached city | A Thousand Doors |
| Ordinary house interior | A Fire Kept for You |
| Inn interior | The Crooked Tankard |
| All other business interiors | Copper and Candlelight |
| Castle interior | Beneath the Royal Banners |
| Wizard tower interior | The Spiral Observatory |
| Temples and wayshrines | Vigil of Cambell |
| Starting and generated graveyards | Names Beneath the Moss |
| Cave/dungeon interior | The Hollow Below |
| Camps | Watchfires on the Border |
| Nearby suspicion and searching | Footsteps Behind the Wall |
| Hostile combat or recent player damage | Iron Against the Dark |
| Royal siege near its gate | Hold the Gates |
| Siege victory near its gate | The Dawn We Held |
| Player death | A Thread Unravels |

The persistent `Music` autoload uses two streaming players with three-second
crossfades. Polling runs twice per second. Area changes require two seconds of stable
context, while combat/death react immediately. Combat releases after eight seconds
without an attacker or further damage. Exploration cues resume after interruptions.
The intro video retains its embedded soundtrack while the score is suspended.
Music continues through pause; modal menus and dialogue retain the current setting's
score. Interior and city coordinates never select wilderness biomes. Floating-origin
conversion uses the terrain's authoritative coordinate API. Only visible, processing
landmarks and eligible nearby hostiles participate.

Priority: death, siege, combat, victory, suspicion, dungeon, building interior, city,
water travel, landmarks, biome/elevation, temperate night, temperate day. Every cue
is referenced by `music_library.gd` so exported builds retain the assets. The existing
Music slider and mute preference control the entire score. The bus keeps its existing
`Menu Music` identifier to preserve settings compatibility.

See the [arrangement listening guide](ARRANGEMENTS.md) for chorus and bridge timestamps
for all 24 tracks.

## Regenerate and validate

Requires Python 3, FluidSynth, FFmpeg and (for validation) NumPy. Download GeneralUser
GS from https://github.com/mrbumpy409/GeneralUser-GS and pass its `.sf2` path:

```sh
python tools/compose_soundtrack.py --soundfont /path/to/GeneralUser-GS.sf2
python tools/validate_score_form.py
python tools/validate_soundtrack.py
godot --headless --editor --import
godot --headless --script application/audio/tests/check_music.gd
godot --headless --audio-driver Dummy --script application/audio/tests/check_music_output.gd
godot --headless --script application/audio/tests/check_music_world.gd
```

For scores/catalogue only, use `--scores-only`. `catalogue.json` records the tempo,
modal scale, separate verse/chorus/bridge melodies, instrumentation, sections, and timings for every cue.
`validation.json` records measurements from decoding the shipped audio. MIDI markers
identify every named section. `form_validation.json` records MIDI readback checks
for chorus recurrence, distinct verse/bridge melodies and rhythms, and the expanded
final chorus. Edits to the generator are deterministic.

All melodies, arrangements and MIDI scores were composed for this project. Instrument
samples were rendered with GeneralUser GS; its license is included in
`SOUNDFONT_LICENSE.txt`. The SoundFont itself is not bundled. No borrowed songs or
external recordings are included.

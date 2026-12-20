# Darkfall audio

## Listen and adjust

Open **Audio** from hero selection or the pause menu. Drag the six sliders to hear the balance change. **Mute** keeps the individual levels. **Defaults** restores Master 85%, Music 66%, SFX 88%, Ambient 49%, Dialogue 90% and UI 76%. **Done** returns to the previous screen. Settings live in `user://audio.cfg`. On first use the mixer reads the previous sound toggle in `user://darkfall.cfg`.

Open [sound_lab.tscn](../tests/sound_lab.tscn) in Godot 4.8 and press F6. Tap a cue to hear it alone on its usual bus. The footer shows its length and routing. A plus marks a loop. Use Previous and Next or the arrow keys to browse five pages. Stop or Space ends playback. Check the master mute and individual bus levels if a cue is silent. The lab is part of the source project and is excluded from game exports.

## What you hear

| Game state or event | Cue |
| --- | --- |
| Hero selection and match start | Cinder Crown and distant horns, then the arrival chime and The Three Roads |
| Bases and lanes | Hollow ruins near either core and distant valley ambience on the open lanes |
| Forest and river | Wind or current under Veil Water, with a short wait before switching regions to avoid repeated fades at the boundary |
| Moving hero | A footstep every 34 world units, with running variants from speed 110 |
| Casting and fighting | A distinct effect for each of the 36 hero skills, projectile and tower launches, strikes, impacts, critical hits and explosions |
| Hero death and return | Nearby death and revival effects. Ashes Remember plays while the player waits to respawn |
| Eclipse | A single cinematic cue and The Hollow King combat score. Respawn music takes precedence while dead |
| Buildings and results | Tower or core collapse, then a single victory or defeat theme when the match ends |
| Interface | Selection, taps, panel changes, level notification, purchases and rejected actions |

[The full catalog](Audio-library.md) gives each file's duration, purpose, playback mode and decoded levels. Seven entries marked preview cover jumping, falling, landing, manipulating objects, floating islands, a boss attack and loose debris. Darkfall has no corresponding actions or locations. The battle theme accompanies Eclipse, the game's existing siege phase. There is no spoken script or voice recording. The dedicated Dialogue channel was tested with a synthesized clip.

## Implementation

[Project analysis and plan](Audio-plan.md) records the starting architecture. [The controller](../game/controller.gd) calls [the soundscape](../game/audio.gd) before the view clears simulation events. It uses the existing 30 Hz movement and combat data. The view places an AudioListener2D on the player so camera clamping does not displace the center of the sound field.

[AudioManager](../game/audio_manager.gd) is registered in [project.godot](../project.godot). [The bus layout](../default_bus_layout.tres) sends Music, Ambient, Dialogue, UI and SFX to Master. A 4.5 dB gain stage feeds a hard limiter with a −1.5 dB ceiling. Slider values are linear amplitude percentages. Zero mutes the bus.

- Music and ambience each have two AudioStreamPlayer voices. Sine gain curves crossfade over 1.35 and 1.75 seconds respectively. Repeating the current request leaves its playback position intact.
- Six shared flat voices handle interface and global cues. Sixteen AudioStreamPlayer2D voices handle local effects, with four reserved for priority calls. Event cooldowns and distance checks limit busy fights. AudioStreamRandomizer selects among three variants per walk, run, strike and impact group without consecutive repeats.
- `AudioManager.play("click")` plays an interface cue. `AudioManager.spatial("impact", global_position)` plays a world impact. `AudioManager.speak(clip)` replaces the current dialogue line with an AudioStream. The audition channel is independent.
- Match pause freezes the world, dialogue and fades while keeping UI feedback available. Application suspension pauses every channel. Resume respects the current menu state.

## Rebuild and check

All audio is original procedural synthesis at 32 kHz. The game ships with 70 mono PCM WAVs and 12 stereo Vorbis streams. Playback needs only Godot. Regeneration requires Python with NumPy and FFmpeg with libvorbis. Put ffmpeg on PATH or set the FFMPEG environment variable to the executable. Run from the project root in PowerShell.

```powershell
python tools/synthesize.py
& ..\Godot_v4.8-stable_win64_console.exe --headless --import
& .\tools\Build.ps1 -Target Test
& .\tools\Build.ps1 -Target Matches
```

The generator uses seed 7619 and rewrites the audio files, [bank](../game/audio_bank.gd) and catalog. Keep the tracked Godot import settings. Five long music cues and five ambient cues use loop playback from zero. Victory and defeat play once. When adding a cue, match its import loop setting to the bank and update the expected preview count in the build script.

## Nine-hero update

The 24 additional casts are grouped by material. Liora uses string and wood transients, Sola uses bells and sustained chords, Bram uses chain and drum hits, Eira uses splintered glass, Rivena uses pulses and blade sweeps, and Pip uses mechanical clicks with an electrical tone. Basic attack and minion effects have lower priority in the mix. The expanded suite passed 7,329 simulation checks, 189 interface checks, 158 gameplay sound checks, 82 audition selections, ten loop boundaries and 18 full matches. The [capture script](../tests/roster_capture.gd) samples a four-second fight from a seeded AI match for each new hero.

## Earlier three-hero build · 18 December 2026

Godot 4.8.stable.official.6b1d9928d passed 7,183 simulation checks, 105 interface checks, 62 gameplay audio checks and the mixer tests. All six automated matches finished. The generator checked 58 distinct non-silent files. The lab automation selected all 58 and the decoder crossed all ten loop boundaries with continuing audio. Two fresh processes using a separate profile saved and restored all six levels and mute. To repeat the persistence check, run `tests/audio_qa.gd` with `-- write` then `-- read` in a disposable profile as the write phase changes preferences.

The 27.53-second Godot capture from [audio_capture.gd](../tests/audio_capture.gd) measured −20.7 LUFS integrated, 3.8 LU range and −5.8 dBTP using FFmpeg ebur128 before video compression. This measurement covers the recorded fight. The Windows embedded pack passed the interface tests. The test-signed Android payload contained all 58 imports and passed simulation, interface, mixer and gameplay audio checks in desktop Godot. Playback, interruptions and latency on physical Android hardware still need verification.

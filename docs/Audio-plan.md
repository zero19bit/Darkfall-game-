# Audio implementation plan

Baseline db705cf · Godot 4.8.stable.official.6b1d9928d · 7,183 simulation assertions passed. Darkfall is a GDScript offline 2D MOBA. Its only game scene is game/main.tscn. The controller advances a 30 Hz simulation and handles touch and keyboard input. View draws the world with Camera2D. HUD is a separate CanvasLayer. There are no animation tracks. View selects sprite frames using movement, speed, cast, damage and arrival state.

1. Generate short mono PCM effects and longer stereo scores and ambient recordings from deterministic Python synthesis. Check duration, RMS, peak, uniqueness and loop seams. Use the existing local FFmpeg for Vorbis encoding.
2. Replace the scene-local eleven-wave generator with one AudioManager autoload. Use independent buses, a master limiter, two music decks and two ambient decks, pooled world and UI voices, one dialogue channel and randomized variants. Test imports and routing before event integration.
3. Consume simulation events before View.refresh clears them. Include hero identity on casts and emit ranged launches. Follow actual locomotion, map location, death, Eclipse and results. Keep simulation independent of audio. Test with the existing simulation and UI fixtures.
4. Add persistent audio controls from the menu and pause, plus a separate audition scene. Retain old mute preferences. Test persistence across fresh processes.
5. Verify a rendered mix, loop behavior, transitions, resource loading, voice limits and packaged regressions. Rebuild offline exports and document mapping and gaps.

No current jump, airborne movement, floating islands, boss actor, narrative scenes or spoken lines exist. Keep unmatched cues accessible in the audition scene. Use the battle score for Eclipse and the emotional score for the defeated hero's wait.

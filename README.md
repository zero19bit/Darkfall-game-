# DARKFALL

A landscape, offline 3v3 MOBA for Godot 4.8. Fight through three lanes, cut across the forest and river, and destroy the enemy core. You control one hero on Dawn. Two allies and the three heroes of Dusk act independently.

![Darkfall hero selection](myket/screenshots/02-select.png)

## Start playing

| Target | Start |
| --- | --- |
| Windows x64 | In the prepared workspace, run [build/Darkfall.exe](build/Darkfall.exe). The game pack is embedded. |
| Android ARM | Use [build/Darkfall-0.1.0-test.apk](build/Darkfall-0.1.0-test.apk) on an ARM64 or ARMv7 device with API 24 or later and OpenGL ES 3.0. This APK is test-signed. |
| Godot source | Import [project.godot](project.godot) in Godot 4.8 stable, wait for the textures to import, and press F5. GDScript is sufficient. |

The source ZIP and Git repository contain the game, art, tools, tests and Myket materials. Executables are distributed separately in the workspace's ignored `build` directory. No server, account, .NET installation or paid asset pack is needed to play.

From PowerShell in the project directory, the adjacent console executable can also import and launch the game.

```powershell
$godot = '..\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --import
& $godot --path .
```

## Audio

Open **Audio** on the hero selection or pause screen to adjust six channels and mute. For individual previews, run [the sound lab](tests/sound_lab.tscn) with F6 in Godot. See the [implementation guide](docs/Audio.md) and [82-file catalog](docs/Audio-library.md).

## First match

Select a hero and enemy difficulty. Tap each skill to preview its effects, cooldown and mana cost. Choose **Battle**. For a first match, try Varkan on Easy. Open **Shop** and buy a Rift Axe. Follow the first group of teal soldiers northeast along the middle lane. Let them enter the tower's red ring first. Use **W** to shield and **E** to stun clustered opponents.

You can leave mid at any time. Tap the minimap to change lanes. Your two allies start top and bottom. Your gold marker identifies you. Red bars mark enemies, teal bars mark allies. The small bars next to the score track both cores. A core can be attacked directly. An intact tower or core will fire back.

| Action | Touch or mouse | Keyboard |
| --- | --- | --- |
| Select a hero and start | Tap portrait and Battle | Left / right, Enter |
| Move | Left stick or tap terrain or minimap | Arrows or I J K L |
| Basic attack | Hold the sword or tap an enemy to lock | Hold Space |
| Cast | Tap one of the four skill buttons | Q W E R or 1 2 3 4 |
| Walk back to heal | Home | H |
| Shop | Tap the gold display | B |
| Score and gear | Tap the timer | Tab |
| Pause or back | Pause, Return or Android Back | Esc or P |

Move manually to drop a lock. A manual lock takes precedence in range. Spells otherwise favor enemy heroes. Nyxara blinks along the movement or facing direction. Offensive skills target units. Use basic attacks to push structures. Shop, scoreboard and pause freeze the offline match. Leaving the app during play opens pause and requires an explicit resume.

### Heroes

| Hero | Passive | Q | W | E | R at level 3 |
| --- | --- | --- | --- | --- | --- |
| Varkan · fighter | Heal from damage below half HP | Iron Split cleave | Bulwark shield | Grave Quake stun | Kingsbane slam and healing |
| Nyxara · mage | Basic hits restore mana and scale with magic | Umbral Bolt slow | Starfall area stun | Rift Step blink | Eventide storm |
| Kael · assassin | Ambush from stealth or after a lull | Dusk Lunge dash | Vanish and gain speed | Rend triple hit | Death Mark finisher |
| Liora · Marksman | Basic shots beyond 140 deal 20% more damage. | Briar fan | Backstep | Pin shot | Sun lance |
| Sola · Support | Basic hits heal the weakest nearby hero. | Glimmer | Sanctuary | Sun thread | Daybreak |
| Bram · Tank | Take 12% less damage while shielded. | Anchor | Rampart | Ram | Undertow |
| Eira · Control mage | Basic hits on slowed foes deal bonus magic. | Rime | Ice veil | Shatter | Whiteout |
| Rivena · Duelist | Missing health speeds up basic attacks. | Reap | Blood price | Crosscut | Red vow |
| Pip · Artillery | Every third basic shot hits twice. | Arc spark | Smoke bomb | Trip mine | Sky barrage |

### Match rules

- Choose from nine heroes. The five bots draft without repeats in 3v3. Each match uses a fresh seed. Open How to play to see the selected passive.

- Six towers guard three lanes. Each team has one core. Destroying a core decides the match regardless of kills.
- Waves start after 1.5 seconds. Every 17 seconds each lane receives two melee and one ranged minion per team. Waves double from wave 14.
- Each hero starts with 350 gold. Income, nearby fights, takedowns and towers fund the shop. Equipment is unique per hero with six slots. Vials take effect immediately. Purchases can be made anywhere while alive.
- The level cap is 12. Heroes respawn at home with health, mana and skills restored. Death timers grow with level.
- At 4 minutes **Eclipse** starts. Siege damage rises to 2.2 times normal and each hero death deals 375 damage to that hero's core. The clock alone never declares a winner.
- Hero choice and difficulty persist in `user://darkfall.cfg`. Audio levels and mute persist in `user://audio.cfg`. Match state lasts for the current session.

## Development

The simulation runs at 30 ticks per second. Rendering interpolates positions between ticks. The compatibility renderer uses nearest filtering, a 640 × 360 logical view and extra space on wider or taller landscape displays.

| Location | Responsibility |
| --- | --- |
| [sim/match.gd](sim/match.gd) | Fixed-step match state, spatial buckets, player orders, teams, victory |
| [sim/battlefield.gd](sim/battlefield.gd) | Mirrored lane geometry, corridors, route progress and A* grid |
| [sim/unit.gd](sim/unit.gd), [sim/roster.gd](sim/roster.gd) | Unit state, hero statistics and skill data |
| [sim/combat.gd](sim/combat.gd) | Targeting, resistances, passives, abilities, critical hits and projectile pool |
| [sim/waves.gd](sim/waves.gd), [sim/brain.gd](sim/brain.gd) | Minion pool, structures and AI state decisions |
| [sim/economy.gd](sim/economy.gd) | Items, XP, gold, assists, deaths, healing and respawn |
| [game](game) | Scene composition, controls, settings, audio, camera and interpolated rendering |
| [ui](ui) | HUD, touch regions, panels, pixel type and engine credits |
| [tools](tools), [art](art) | Original pixel art source and prebuilt PNG assets |

To expand the roster, add data in `roster.gd`, skill behavior in `combat.gd`, an AI purchase order and casting priorities, and a sprite row and four icons. For five heroes per side, the simulation accepts `Match.new(choice, difficulty, seed, false, 5)`. The 3v3 selection menu is the release configuration. Extra tower fractions belong in `Battlefield.TOWER_TIERS`.

## Build and test

On this machine, PowerShell 7 can use the supplied project-local SDK and templates. The helper scopes Godot profile changes to the command. On a new machine install matching Godot templates and configure Java and the SDK in Godot's editor settings. Pass `-Godot` with the path to the console executable if needed. Use `-SystemProfile` to use your own editor settings.

```powershell
.\tools\Build.ps1 -Target Test
.\tools\Build.ps1 -Target Matches
.\tools\Build.ps1 -Target Windows
.\tools\Build.ps1 -Target AndroidTest
.\tools\VerifyAndroid.ps1 -Matches
```

Android export here used Godot's prebuilt template, Temurin JDK 21, SDK platform 36, build tools 36.1.0, platform tools 37.0.4 and command-line tools 24.0 under `cmdline-tools/latest`. The preset builds for both ARM architectures. For setup on another machine see [Godot Android export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). The helper uses `.local/sdk` here. On other machines set `ANDROID_HOME` or provide `-Sdk` to VerifyAndroid.

The local test build uses the release runtime with a **debug key**. If the standard Godot debug key is absent, the helper can export a debug runtime APK named `Darkfall-debug.apk`. Pass that path via `-Apk` when verifying.

For a Myket candidate, confirm the package ID and version in [export_presets.cfg](export_presets.cfg). Use your publisher keystore outside the project. Provide `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` via a private environment. Never commit keys or credentials.

```powershell
.\tools\Build.ps1 -Target AndroidRelease
.\tools\VerifyAndroid.ps1 -Apk build/Darkfall-myket.apk -Matches
```

Review the resulting signer certificate and complete device checks before publishing. No production key, publication or online service is included.

## Release records

- [Tests and reproducible evidence](docs/Testing.md)
- [Known issues and device checklist](docs/Known-issues.md)
- [Asset sources and replacement guide](docs/Assets.md)
- [Myket release materials](myket/README.md)
- [Online multiplayer roadmap](docs/Multiplayer.md)
- [Development checkpoints](docs/Development.md)

Godot Engine and bundled component notices are available from **How to play → Engine credits**.

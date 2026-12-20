# Release A verification · 17 December 2026

This report and its hashes describe the earlier build. See [audio verification](Audio.md) for the 18 December rebuild and `build/SHA256SUMS.txt` for current checksums.

**Result** — The offline game ran on Windows. The Android APK was built, signed and inspected. Its game assets were run under desktop Godot. No Android device appeared in `adb devices` and no installed local emulator was found. Android installation, input latency, audio playback and sustained 60 FPS remain unverified.

## Environment

- Godot 4.8 stable official 6b1d9928d, GDScript, compatibility renderer. Desktop OpenGL 3.3 on Radeon RX 580.
- Temurin JDK 21, SDK platform 36, Android build tools 36.1.0, platform tools 37.0.4, command-line tools 24.0. APK produced with the release engine and a local debug keystore.
- Tests ran without remote services or gameplay network access.

## Coverage

| Check | Observed result |
| --- | --- |
| `tests/suite.gd` | 7,183 checks passed on source and packaged Android assets. Of these, 7,092 cover map geometry, mirrored walkability and routes from home to every accessible grid cell. |
| Hero and combat tests | Movement and pathfinding for every hero, basic attacks, all 12 casts, blocked recasts, level gate, MP, shield absorption, stealth, blink, damage, passives, crit, armor, magic resistance, friendly fire and pooled bolts. |
| Match systems | 3v3 setup, a 5v5 roster smoke test, six first-wave routes, tower targeting, projectiles, core outcomes, retreat and defense, assists, respawn, purchases of all 12 items, slot limit and Eclipse damage. |
| `tests/interface.gd` | 46 checks passed with source, the embedded Windows game pack and the Android payload. Injected screen touches selected each hero and difficulty, combined movement with casting and attack, opened shop and scoreboard, paused, and returned from both results. Also exercised keyboard, mouse, minimap, background and resume notifications, exit confirmation and engine notices. |
| Sound | All 11 PCM buffers had the expected minimum duration and a nonzero sample. Automated runs used headless or dummy sound output. The mix has not been auditioned on a handset. |
| Windows executable | Embedded game pack. The standalone application loaded the scene headless and on OpenGL, exited with code 0 and logged no script errors. The 46 checks also ran under Godot with the executable as the main pack and the OpenGL renderer. |
| Visual inspection | Reviewed hero selection, guide, spawn, both combat and respawn states, shop, scores, result layout, three viewport sizes and six store frames. |
| Android packaging | Verified APK v2 and v3 signatures, ZIP CRCs and 16 KiB page alignment check via `zipalign -c -P 16 4`. Parsed the launcher alias and landscape orientation. Found both ARM libraries, the simulation, game scene and textures. No development directories were packaged. The manifest has no internet permission. |

## Six complete matches

These are unforced simulation outcomes. The first three use six independent AI controllers. In the last three the player slot receives movement, attack, cast and purchase orders from a test driver. The other five heroes use their normal AI. All three commanded players reached level 12 and filled six slots. The interface tests separately inject lethal core damage to exercise each result screen.

| Seed | Hero | Enemy AI | Player driver | Time | Dawn / Dusk kills | Winner | Peak units | Minion reuses |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 64 | Varkan | Easy | AI | 5:15 | 18 / 5 | Dawn | 90 | 374 |
| 75 | Nyxara | Normal | AI | 5:28 | 11 / 10 | Dawn | 89 | 410 |
| 86 | Kael | Hard | AI | 8:43 | 16 / 17 | Dawn | 90 | 806 |
| 97 | Varkan | Easy | Orders | 5:49 | 17 / 10 | Dawn | 90 | 446 |
| 108 | Nyxara | Normal | Orders | 5:10 | 13 / 11 | Dawn | 87 | 377 |
| 119 | Kael | Hard | Orders | 7:01 | 13 / 25 | Dusk | 90 | 590 |

All six ended when the losing core reached zero. Running the same seeds against the APK's extracted game pack reproduced the winner, tick count and score in every case. Source simulation mean time per tick by match ranged from 0.474 to 0.692 ms on the desktop host. This small set does not establish balance or difficulty rankings.

## Desktop rendering under load

`tests/render.gd` advanced an active match and added 72 extra minions. Each size ran 330 measured frames after 12 warm-up frames, offscreen with VSync disabled. Peak population was 104 units in the match. Visibility culling limited how many were drawn. The HUD button rectangles stayed inside all three viewports.

| Window | Logical viewport | Median frame | 95th percentile |
| --- | --- | --- | --- |
| 1280 × 720 | 640 × 360 | 2.829 ms | 4.153 ms |
| 1600 × 720 | 800 × 360 | 2.874 ms | 4.153 ms |
| 1024 × 768 | 640 × 480 | 2.902 ms | 4.462 ms |

This short desktop measurement cannot predict sustained Android performance.

## Corrections during verification

- Three early bot games ran for 900 s without a winner. Added the visible Eclipse rule, adjusted structure health, increased late respawn times and delayed fountain healing after damage. All subsequent recorded matches finished.
- Cleared stale navigation routes on tactical state changes and adjusted chase priority and spacing in crowds.
- Added contrast behind health numbers and redrew several similar skill icons.
- The renderer reported a degenerate polygon when a fading particle became smaller than one pixel. Suppressing those triangles fixed the issue across the repeated stress run.
- The first scene-filtered desktop pack omitted scripts loaded from GDScript. Both presets now package all game resources with explicit exclusions. Startup and pack-level tests passed after rebuilding.

## Android artifact

| Field | Verified value |
| --- | --- |
| Package | `ir.darkfallgame.vale` · provisional |
| Version | 0.1.0 · code 1 |
| Minimum / target API | 24 / 36 |
| Architectures | arm64-v8a and armeabi-v7a |
| Graphics | OpenGL ES 3.0, landscape |
| APK bytes | 52,968,890 |
| APK SHA-256 | `cbed4b7b08513b510f5690a3ccf53bca1a0575a6dab83d7fef32bcd10000c09a` |
| Windows SHA-256 | `57e35a9c1c4fc3196dcfb16eaf907767a1dfad5f1b16253556de8f8195777dd0` |

These fingerprints identify the supplied builds. Rebuilding and signing can change them.

## Repeat the checks

Run from the project root with PowerShell 7. The SDK and export templates are only necessary for the platform checks. The render and capture scripts require access to an OpenGL display.

```powershell
.\tools\Build.ps1 -Target Test
.\tools\Build.ps1 -Target Matches
.\tools\VerifyAndroid.ps1 -Matches
$godot = '..\Godot_v4.8-stable_win64_console.exe'
& $godot --headless --fixed-fps 60 --main-pack build/Darkfall.exe -s "$PWD\tests\interface.gd"
& $godot --audio-driver Dummy -s res://tests/render.gd
& $godot --audio-driver Dummy --fixed-fps 60 -s res://tests/capture.gd
```

The APK verifier rebuilds a temporary ZIP from the `assets/` entries and passes it to desktop Godot as a main pack. This checks packaging and game behavior independently of the Android launcher and native runtime. See [device checks](Known-issues.md) for the remaining release gate.

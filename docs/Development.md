# Darkfall development log

## 1 · Environment
Isolated project in H:/godot/Darkfall. The parent has Godot 4.8 stable (6b1d9928d). Git 2.56.1 and Temurin JDK 21 were on the system path. No existing game files. Godot version check passed. No standard SDK or installed export templates detected initially. The project uses GDScript and the compatibility renderer.

## Implementation plan
1. Build the battlefield, navigation and player control.
2. Add combat, waves, defenses, bots, progression and the match loop.
3. Connect mobile controls and menus. Author original pixel art, effects and audio.
4. Test full matches and performance. Prepare Android and Myket artifacts. Keep online development gated on offline acceptance.

## 2 · Lay out battlefield and navigation
Godot launched the map scene. All 7,092 checks passed, including all lane samples, rotation symmetry and reachability of every open tile. Two mirrored bases, three lanes, jungle passes and a river crossing share one navigation grid.

## 3 · Add hero movement and tracking camera
All three heroes moved at their configured speeds and reached the central river using pathfinding. Startup and 7,098 checks passed. Movement advances at a fixed 30 Hz, separate from drawing.

## 4 · Implement active abilities, passives and combat
Fixed a GDScript type inference error. Godot startup and 7,140 checks passed. Tests exercise all twelve skills, cooldowns, mana, basic attacks, stealth, blink, shielding and the ultimate level gate. Targeted skills use automatic targeting with optional focus.

## 5 · Spawn waves, defensive towers and cores
Godot startup and 7,145 checks passed. All six first-wave groups advanced correctly. Tested tower priority and projectile impact, recycled minions, and core destruction. Spatial buckets limit target scans. Both Android template APKs extracted from the verified portion of the official archive and passed ZIP CRC checks.

## 6 · Add state-based ally and enemy controllers
7,153 checks passed with a clean startup. Five independent AI heroes entered lane and attack states in the 3v3 test. Injected low-health and base breach cases produced Retreat and Defend. Difficulty changes enemy decisions and timing.

## 7 · Add progression, shopping, assists and respawning
Clean startup and 7,170 checks passed. Isolated the tower test from nearby bots and sampled respawn during the one-second arrival effect. Equipment is unique per hero. Consumables apply on purchase. Purchases are allowed anywhere in offline play.

## 7b · Resolve defended core stalemates
All three initial CPU matches reached 900 s without a winner. Reduced fortification health, delayed fountain healing after hits, increased late respawn times and added Eclipse at 240 s. During Eclipse siege damage is multiplied by 2.2 and each hero death costs their core 375 HP. Same seeds now ended in 431, 422 and 451 s. All 7,170 checks passed.

## 8 · Connect landscape HUD, input and match menus
Clean Godot launch, 7,170 simulation checks and 27 interface checks passed. Injected Godot touch events selected each hero, moved and cast simultaneously, held attack, shopped, paused, viewed scores and navigated both outcomes. These tests run on desktop and do not replace Android hardware QA.

## 9 · Bake original pixel art and synthesize the sound set
The deterministic GDScript art baker emitted six PNG files. Reviewed ten captures in the OpenGL renderer on a Radeon RX 580, corrected HP contrast and skill shapes, and resolved headless audio shutdown warnings. Clean launch, 7,170 simulation and 38 input/sample checks passed. ADB listed no devices.

## 10 · Validate full rounds, alternate layouts and a larger roster
7,183 simulation and 45 UI/sample checks passed. Fixed sword targeting, crowded minion spacing, stale retreat paths and subpixel polygon errors exposed by the GPU stress test. Added a headless 5v5 roster smoke check. Six 3v3 matches ended by core destruction in 310–523 s. Three desktop viewport tests reached 104 units and passed with 4.15–4.46 ms p95 frame time. ADB found no Android device. See Testing.md for scope.

## 11 · Package Android and Windows builds and prepare Myket materials
Installed verified SDK components and matching Godot templates under ignored .local. Enabled ETC2/ASTC import, added adaptive launcher art and engine notices, and fixed missing GDScript dependencies by exporting all game resources with exclusions. The Windows executable loaded correctly and its pack passed 46 UI and sound checks in the OpenGL renderer. Android v2/v3 signature and 16 KiB alignment checks passed. The Android payload reproduced 7,183 simulation checks, 46 UI/sample checks and six full games under desktop Godot. Device validation and production signing remain open. Prepared English and Persian listings, icon, privacy draft, six screenshots, launch instructions and release reports.

## Hand-off verification (before the audio update)
An isolated import of the Git source archive under a fresh Godot profile completed with no logged errors. Its clean launch, 7,183 simulation checks and 46 interface and audio checks passed. No signing files, downloaded SDK tools or build caches are included in the archives.

## 12 · Audio update
Added 58 original cues, the AudioManager autoload, a six-bus mix, positional combat and footsteps, crossfading scores and ambience, persistent controls and a sound lab. See [implementation and regression results](Audio.md). Rebuilt Windows and test-signed Android packages.

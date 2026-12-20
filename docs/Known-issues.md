# Known limitations and release checks

## Remaining validation

- The Android launcher and native runtime have not been executed. ADB listed no devices and no local emulator was available. Real multi-touch behavior, device-specific cutouts, the system Back gesture, audio, memory, battery and sustained frame timing are open.
- The APK uses a local debug certificate for testing. A publisher-controlled keystore, final identifier, developer account, support details, content rating and store review are outstanding. Nothing has been submitted. The Windows build is unsigned.
- The six simulated games are a functional sample. All three AI-only tests favored Dawn. More seeds and human playtests are needed before claiming competitive balance.

## Current gameplay limits

- The release menu is offline 3v3. The simulation and scoreboard accept up to five slots per side. Larger teams reuse heroes. A ten-hero smoke test covers setup and early movement only.
- The human starts mid. Movement to another lane is unrestricted. Bots change focus to respond to breaches and nearby pressure. They do not perform coordinated drafts, communicate or maintain fog-of-war estimates.
- The jungle is a network of strategic passages with no neutral camps. Stealth hides Kael from ordinary targeting. Terrain blocks movement. Projectiles can pass over obstacles. There is no general fog of war.
- Powers use automatic targeting or movement direction. There is no free-aim skillshot reticle. The shop accepts purchases anywhere while alive, has no resell action, and consumes healing and mana vials immediately.
- The animation set uses compact two-frame movement cycles and shared death poses. Damage numbers can overlap in dense melee. See [asset guide](Assets.md).
- English in-game text. Persian and English store descriptions are provided. Selected hero, difficulty and sound persist. Closing the process loses an active match.

## Device test plan

1. Install the test APK on a clean ARM phone with USB debugging approved for the test computer or use the package installer. A differently signed build with the same ID can conflict with installation. Keep existing data intact when planning upgrades.
2. Start in airplane mode. Confirm the custom icon, landscape view, readable menu, character selection and correct audio toggle. Test an ordinary 16:9 display and a wide, cutout-equipped phone.
3. Hold the left stick and press two combat controls on the right. Drag each finger away, release, and check that no command sticks. Tap a target, then move to cancel. Test both minimap navigation and Home.
4. Play all three heroes through level three, death and respawn. Buy gear, use a vial, pause, open the scoreboard and complete a match. Verify the core result, restart, and explicitly leave another match.
5. Switch apps, lock and unlock the phone, then return. Confirm pause and deliberate resume. Test a low-memory process restart separately.
6. Measure frame times through several doubled waves after minute four. Target 16.7 ms per rendered frame at 60 Hz. Capture the exact device, OS, refresh rate, thermal state, memory and any sustained frame drops.
7. Repeat install, update and gameplay checks with the publisher-signed candidate before release.

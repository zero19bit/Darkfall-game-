# Art and audio sources

The game uses original geometry, raster drawing routines and generated sound. All required art is checked in. No external font, character, map, sound or UI pack is needed. No asset falls back to the Godot mascot.

| Path | Format and purpose | Source |
| --- | --- | --- |
| `art/legion.png` | 576 × 624, 48 × 48 cells. Rows 0–8 follow roster order. Rows 9–10 are melee soldiers and 11–12 are ranged soldiers. | `tools/figures.gd` |
| `art/bastions.png` | 192 × 192, four 96 × 96 cells. Columns are Dawn and Dusk. Rows are towers and cores. | `tools/figures.gd` |
| `art/runes.png` | 312 × 96, 24 × 24 cells. First row has 12 skills and the sword action. Second row has 12 items and a spare. Slots 26–49 contain the six new kits. The HUD supplies tint. | `tools/figures.gd` |
| `art/vale.png` | 2304 × 2304, includes a 128 pixel perimeter around the 2048 square fight area | `tools/land.gd`, `sim/battlefield.gd` |
| `art/eclipse.png` | 960 × 500, castle skyline, eclipse and pedestal, centered behind the selection screen | `tools/land.gd` |
| `art/icon.png`, `icon_foreground.png`, `icon_background.png` | 432 × 432 classic, adaptive foreground and adaptive background | `tools/figures.gd` |
| `ui/pixel.gd` | 5 × 7 bitmap glyphs, plates, diamonds, labels and bars | Runtime drawing |
| `assets/audio` | [82 original 32 kHz cues](Audio-library.md) with music, ambience, character, ability, combat, environment, UI and cinematic sounds | [Python synthesis](../tools/synthesize.py) |

## Refinement list

No missing asset files block play. The following deliberately compact animations can be replaced incrementally.

- In each hero row, columns 0–1 are idle, 2–3 walk, 4–5 run, 6–7 basic attack, 8 cast, 9 impact, 10 fallen and 11 arrival. Keep the feet at local pixel (24,40). The renderer mirrors the image for left-facing movement. The portrait crops from the idle frame.
- Attack frames currently use short poses plus an animated arc. Death uses a shared fallen silhouette with hero coloring, and arrival uses a rising pose and particles. For longer clips extend the sheet and update `actor` and `vfx` in `game/view.gd`. Replace the shared fallen silhouettes per hero first.
- Structures use debris and persistent rubble after destruction. A dedicated collapse sequence would replace the tower branch in `vfx`.
- New terrain must preserve the walkable grid and river crossings. Extra tower tiers need matching decorative rings in the terrain baker.
- The game HUD uses uppercase Latin pixel lettering. A future Persian interface needs a shaped right-to-left font and layout work. The Persian listing is supplied separately.

## Regenerate

The art baker overwrites its own eight PNG outputs. Keep any hand edits in the drawing routines or a separate tracked source.

```powershell
$godot = '..\Godot_v4.8-stable_win64_console.exe'
& $godot --headless -s res://tools/bake.gd --quit-after 3
& $godot --headless --import
Copy-Item -LiteralPath art/icon.png -Destination myket/icon.png
```

Regenerate the six store captures from the packaged game with a visible-capable OpenGL driver.

```powershell
& $godot --audio-driver Dummy --fixed-fps 60 --main-pack build/Darkfall.exe -s "$PWD\tests\store.gd" -- "$PWD\myket\screenshots"
```

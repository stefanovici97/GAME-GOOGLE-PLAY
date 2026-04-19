# BOUNCE LEGACY (Godot 4 Foundation)

Premium, physics-based precision platformer foundation for mobile/desktop, themed around elemental energy cores.

## What is included

- **Complete Godot project scaffold** (`project.godot`, scenes, scripts, autoload singletons)
- **Core gameplay loop**
  - spawn into level
  - analyze hazards
  - move with physics (tap/hold/swipe/double tap mapped controls)
  - use core ability
  - fail fast and restart
- **Elemental cores**
  - Water (elastic, impact absorbing, sticky micro-hold)
  - Fire (aggressive acceleration, explosive jump release, sliding tendency)
  - Energy (fast, low friction, unforgiving precision)
- **Reactive hazards + systems**
  - spikes, lasers, moving/collapsing platforms
  - gravity zones, phase walls, rotating blades
  - enemy spiders/chasers
  - checkpoints and exit gates
- **Visual reactivity**
  - dynamic parallax-like neon background motion
  - ambient particles/fog/waves
  - combo glow amplification
  - camera shake + near-death slow-mo cues
- **Progression & retention scaffolding**
  - 100 generated levels across 9 worlds
  - missions/challenges metadata
  - save/load progression
  - skins catalog + unlock/equip/purchase (coins)
  - ad + IAP service stubs
  - leaderboard service stub
- **UI flow**
  - Main Menu
  - Level Select
  - Skins
  - Settings
  - In-game HUD

## Project structure

- `scripts/autoload/game_state.gd` – save data, progression, settings, currencies
- `scripts/data/level_catalog.gd` – 9 worlds and 100-level procedural layout data
- `scripts/core/` – player movement/physics and core visual behavior
- `scripts/gameplay/` – runtime scene assembly, HUD, camera, pickups/platforms
- `scripts/hazards/` – all hazard logic
- `scripts/enemies/` – spider/chaser AI
- `scripts/environment/` – reactive visual background layer
- `scripts/services/` – ad/iap/leaderboard integration points
- `scripts/ui/` – menu/level/skins/settings screens
- `scenes/` – all corresponding `.tscn` scene assets
- `data/missions_catalog.json` – mission/challenge pool definitions (daily/weekly/seasonal)

## Input defaults

- `jump`: Space / left mouse (tap/hold)
- `ui_left` / `ui_right`: A/D + arrow keys
- `ability`: E
- `core_switch`: Q
- `swipe_left` / `swipe_right`: A/D fallback impulse mapping

## Notes

- This repository is a **full gameplay foundation**, designed to be extended with final art/audio assets and store SDK integrations.
- Google Play billing/ads/leaderboard integrations are represented with service stubs and clear hook points.

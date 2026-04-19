# BOUNCE LEGACY - Unity URP Project

Bounce Legacy is a physics-driven 2D precision platformer built as a Unity project (URP + 2D + mobile-ready runtime scaffolding).

## Current status

- Unity project structure is fully in place (`Assets`, `Packages`, `ProjectSettings`).
- Core gameplay foundation is implemented in C#:
  - elemental core controller (Water / Fire / Energy)
  - precision movement loop (jump charge, ability trigger, instant fail/restart cadence)
  - hazard and checkpoint runtime systems
  - level flow manager with restart + completion
- Progression systems are implemented:
  - 9 worlds and 100 generated levels
  - level unlock progression, best times, perfect clears
  - skins catalog + unlock/equip/purchase flow
  - save/load JSON persistence
- Audio pipeline is integrated:
  - pooled SFX + looping music service
  - runtime volume settings integration
  - in-project WAV assets in `Assets/Resources/Audio`
- Monetization/Google Play scaffolding is implemented:
  - ad manager facade
  - IAP product catalog and grant logic
  - Google Play billing bridge seam
  - Google Play Games bridge seam + local fallback leaderboard cache
- Android player settings are configured for release baseline in Unity `ProjectSettings`.

## Project layout

- `Assets/Scripts/Data` - game data models
- `Assets/Scripts/Systems` - state, level catalog, bootstrap
- `Assets/Scripts/Gameplay` - player + scene flow + pickups
- `Assets/Scripts/Hazards` - hazard, checkpoint, exit logic
- `Assets/Scripts/UI` - main menu, level select, skins, settings, HUD
- `Assets/Scripts/Audio` - global audio service
- `Assets/Scripts/Monetization` - ads, IAP, leaderboard and Play bridge seams
- `Assets/Scenes` - Bootstrap, MainMenu, Game
- `Assets/Resources/Audio` - runtime-loaded WAV assets
- `ProjectSettings` - Unity project/build/player/input settings
- `Packages` - Unity package manifest and lock file

## Input mapping (legacy Input Manager)

- `Horizontal`: A/D, Left/Right arrows
- `Jump`: Space, Mouse 0
- `Ability`: E, Mouse 1
- `CoreSwitch`: Q

## Build notes

1. Open with Unity `2022.3.55f1` (or compatible 2022.3 LTS).
2. Verify scenes in Build Settings:
   - `Assets/Scenes/Bootstrap.unity`
   - `Assets/Scenes/MainMenu.unity`
   - `Assets/Scenes/Game.unity`
3. Configure Android signing and final identifiers in Player Settings.
4. Build Android App Bundle (AAB) for Google Play.

See `docs/UNITY_GOOGLE_PLAY_RELEASE.md` for the full release checklist.

# Bounce Legacy - Unity Google Play Release Guide

This repository is now a Unity project (URP-ready package set in `Packages/manifest.json`) with:

- runtime gameplay systems for 100 levels across 9 worlds
- in-project audio pipeline (`Assets/Resources/Audio/*.wav`)
- monetization scaffolding (ads + IAP + leaderboard bridge seams)
- Android Player Settings and build scenes configured under `ProjectSettings/`

## 1) Prerequisites

- Unity Editor **2022.3 LTS** (see `ProjectSettings/ProjectVersion.txt`)
- Android Build Support module installed (SDK/NDK/OpenJDK)
- Google Play Console app entry
- Signing keystore for release builds

## 2) Android Player Settings

Key fields are in `ProjectSettings/ProjectSettings.asset`:

- `applicationIdentifier.Android`: `com.bouncelegacy.game`
- `AndroidMinSdkVersion`: `23`
- `scriptingBackend.Android`: `1` (IL2CPP)
- `bundleVersion`: `1.0.0`
- `AndroidBundleVersionCode`: `1`

Before release, update:

1. package name (`applicationIdentifier.Android`)
2. app version + version code
3. keystore config in Unity Build Settings / Player Settings
4. app icon and splash assets

## 3) Build Scenes

Configured in `ProjectSettings/EditorBuildSettings.asset`:

1. `Assets/Scenes/Bootstrap.unity`
2. `Assets/Scenes/MainMenu.unity`
3. `Assets/Scenes/Game.unity`

Keep this order for production.

## 4) Audio Pipeline

`AudioService` loads from Unity Resources:

- `Assets/Resources/Audio/music_loop.wav`
- `Assets/Resources/Audio/jump.wav`
- `Assets/Resources/Audio/impact.wav`
- `Assets/Resources/Audio/fail.wav`
- `Assets/Resources/Audio/collect.wav`
- `Assets/Resources/Audio/ability_water.wav`
- `Assets/Resources/Audio/ability_fire.wav`
- `Assets/Resources/Audio/ability_energy.wav`

Volume is wired to save settings:

- `SaveData.settings.musicVolume`
- `SaveData.settings.sfxVolume`

## 5) IAP Product IDs

Configured in `Assets/Scripts/Monetization/IapManager.cs`:

- `remove_ads_299`
- `assist_mode_299`
- `season_pass_499`
- `life_refill_099`
- `infinite_lives_24h_199`
- `level_skip_099`
- `time_crystal_pack_199`
- skin products:
  - `skin_gold_099`
  - `skin_crystal_099`
  - `skin_flame_099`
  - `skin_galaxy_099`
  - `skin_retro_099`

Create matching managed products in Google Play Console.

## 6) Monetization and Services Bridge Seams

Production wiring points:

- Ads: `Assets/Scripts/Monetization/AdManager.cs`
- Billing: `Assets/Scripts/Monetization/GooglePlayBillingBridge.cs`
- Leaderboards: `Assets/Scripts/Monetization/GooglePlayGamesBridge.cs`

Current implementations are safe stubs; replace internals with real SDK calls.

## 7) Release Checklist

1. Replace placeholder art/icons with production assets.
2. Replace prototype audio if needed.
3. Wire real Google Play Billing and Ad SDK implementation.
4. Wire Google Play Games Services implementation.
5. Set release keystore and signing in Unity.
6. Build Android App Bundle (`.aab`) from Unity.
7. Upload to internal testing track.
8. Verify ads, purchases, leaderboards, save/load, and progression.
9. Complete Play Console Data Safety and content rating forms.

## 8) Security Notes

- Never commit keystore passwords.
- Prefer CI secrets or local secure stores for signing credentials.
- For production IAP anti-fraud, add server-side receipt verification.

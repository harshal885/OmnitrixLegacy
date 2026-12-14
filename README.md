# Omnitrix Legacy (Godot 4.3)

Stage 1-4 vertical slice: city map, hero controller, touch HUD, 4 transformation forms,
melee combat, enemy FSM AI, Mission 1, local save.

Controls: touch (joystick + ATTACK / JUMP / OMNI) or PC: WASD, Space, J or F, Q, R.
Forms: Hero -> Brawler (strong) -> Blaze (long range) -> Dash (fast) -> Shard -> Hero.
Transforming costs 25 energy and drains while active.

## Build the APK on GitHub (no PC needed)
1. Upload every file/folder in this repo to GitHub, including `.github/workflows/build-apk.yml`.
2. Open the **Actions** tab -> **Build Android APK** -> **Run workflow** (it also runs on every push).
3. When it turns green, open the run -> **Artifacts** -> download `OmnitrixLegacy-apk`, unzip, install the APK.

This is a debug-signed APK for testing. A Play Store release needs a release keystore and an AAB.

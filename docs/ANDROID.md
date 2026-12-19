# Android build

Target: Android, landscape, `arm64-v8a`. Reference device: Redmi Note 10 Pro (Snapdragon 732G, Adreno 618).

## One-time setup

1. Godot 4.4.x plus matching **export templates** (Editor > Manage Export Templates).
2. JDK 17 and the Android SDK (platform-tools, build-tools, platform, command-line tools). Set both paths in Editor Settings > Export > Android.
3. Open Project > Export. The presets in `export_presets.cfg` appear; let the editor normalise them.

## Debug APK (for testing)

Preset **Android Debug (APK)** signs with Godot's debug keystore and includes `demo/` because `run/main_scene` is the demo scene. Install with `adb install -r build/android/phoenix-debug.apk`. Add `config/supabase.cfg` to the build only for private test builds; it is git-ignored.

## Release builds

Presets **Release (APK)** and **Release (AAB)** exclude `demo/`, so first set `run/main_scene` to the game's boot scene or the app will not start. Create your own keystore and keep it out of the repository:

```bash
keytool -genkeypair -v -keystore phoenix-release.keystore -alias phoenix -keyalg RSA -keysize 2048 -validity 10000
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/secure/path/phoenix-release.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=phoenix
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD='...'
godot --headless --path . --export-release "Android Release (APK, sideload test)"
```

Back the keystore up in a password manager or vault. Losing it can prevent you from updating a published app. The AAB preset needs the Android build template (Project > Install Android Build Template).

## Decisions needed before a store release

- **Application ID.** `com.projectphoenix.game` is a placeholder and is permanent once uploaded to Google Play.
- App name, icon (adaptive foreground, background, monochrome), splash art.
- Whether to ship a Compatibility-renderer fallback for phones without Vulkan.
- Permissions are INTERNET, ACCESS_NETWORK_STATE and VIBRATE. Remove VIBRATE if you drop haptics.

## Performance checklist (measure, do not assume)

Profile on the real phone: frame time at 1080p, memory after opening each screen, thermal behaviour after 15 minutes, menu stage cost at each Quality tier. Changes made in advance but not yet measured: 2D MSAA off, VRAM-compressed backgrounds, menu stage resolution tied to render scale, spinner only processing when visible.

## Not claimed

No APK has been built or installed, and no FPS figure exists. The project is not ready for Play Store publication.

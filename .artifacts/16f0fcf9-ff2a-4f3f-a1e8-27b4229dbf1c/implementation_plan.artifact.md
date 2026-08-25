# Project Fixes for Gradle Sync and Huawei L29 Support

This plan addresses the Gradle sync errors related to Kotlin deprecations in AGP 9.0 and improves compatibility for the Huawei L29 (Mate 20 Pro) device.

## User Review Required

> [!IMPORTANT]
> The build is currently failing with a `AndroidLocationsBuildService` exception. This is often caused by file locks or permission issues in the `.android` directory on the local machine. While I am applying Gradle configuration fixes, you may need to manually delete the `C:\Users\stand\.android` directory or restart the Gradle daemon if the error persists.

## Proposed Changes

### Gradle Configuration

#### [MODIFY] [gradle.properties](file:///C:/Users/stand/StudioProjects/soundmine/android/gradle.properties)
- Removed `android.newDsl=false` and `android.builtInKotlin=false` as they are deprecated/no longer required in AGP 9.0.

#### [MODIFY] [settings.gradle.kts](file:///C:/Users/stand/StudioProjects/soundmine/android/settings.gradle.kts)
- Removed `org.jetbrains.kotlin.android` plugin application as it is built into AGP 9.0.

#### [MODIFY] [build.gradle.kts (app)](file:///C:/Users/stand/StudioProjects/soundmine/android/app/build.gradle.kts)
- Lowered `compileSdk` and `targetSdk` from 36 to 35 for better stability with current plugins.
- Set `minSdk` to 24 to ensure compatibility with older devices.
- Refined the `kotlin` block to use the modern Property-based `jvmTarget` to resolve the deprecation warning/error.

### Android Manifest & Permissions

#### [MODIFY] [AndroidManifest.xml](file:///C:/Users/stand/StudioProjects/soundmine/android/app/src/main/AndroidManifest.xml)
- Added `INTERNET` permission (required for Supabase).
- Added `READ_EXTERNAL_STORAGE` and `WRITE_EXTERNAL_STORAGE` permissions (required for `file_picker` and `audioplayers`).
- Added `android:requestLegacyExternalStorage="true"` to ensure file access works on Android 10 (Huawei Mate 20 Pro).

## Verification Plan

### Automated Tests
- Run `flutter build apk --debug` to verify the build configuration.

### Manual Verification
- Deploy to the Huawei L29 device and verify that the app launches without permission or storage errors.

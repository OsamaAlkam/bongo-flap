# Publishing Bongo Flap to Google Play Store

This Android project (`android/`) is configured for **Android 15 (`targetSdk 35`)**, **100% offline play** (zero internet permission needed), **native Android haptics**, and **R8 release shrinking**.

## 1. Open & Build in Android Studio
1. Open **Android Studio** → **Open** → select the `android/` folder.
2. Wait for Gradle Sync to finish.
3. Click **Run ▶** to test on an Android emulator or your Android phone.

## 2. Generate a Signed Android App Bundle (`.aab`)
Google Play requires an **`.aab`** file (not `.apk`):
1. In Android Studio, go to **Build → Generate Signed App Bundle / APK**.
2. Choose **Android App Bundle** → **Next**.
3. Click **Create new…** to create your upload keystore (save the `.jks` file and passwords safely!).
4. Select the **`release`** build variant → **Create**.
5. Your Play Store bundle will be at:
   `android/app/release/app-release.aab`

## 3. Upload to Google Play Console
1. Sign in to [Google Play Console](https://play.google.com/console) → **Create app** → **Bongo Flap** (Game, Free).
2. Complete the store listing:
   - App icon (512×512 PNG) & Feature graphic (1024×500 PNG)
   - At least 2 phone screenshots
   - Privacy Policy URL (Bongo Flap collects **no personal data** and needs **no internet permission**)
3. Go to **Release → Testing (or Production) → Create new release** and upload `app-release.aab`.
4. Submit for review!

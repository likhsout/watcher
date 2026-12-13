# Build, Versioning & Release Guide

## 1. Permanent Version System
Watcher implements a decoupled version governance mechanism:
- **Authoritative Version File**: [`.watcher_version`](file:///media/likhon/Pheeww/AppDev/watcher/.watcher_version) (e.g. `4.3.2+26`).
- **`pubspec.yaml` Policy**: The `version:` field in `pubspec.yaml` is **NEVER** edited directly for version increments.
- **Flutter Build Parameterization**: Flutter derives version numbers at build time via compiler arguments:
  ```bash
  flutter build apk --release --no-pub --build-name=<VERSION_NAME> --build-number=<BUILD_NUMBER>
  ```

---

## 2. Compiling Release Builds

Use the automated build script:
```cmd
scripts\build.bat
```
*(Or via the root forwarder `build.bat`)*

### Build Sequence:
1. Validates that `flutter` is available on the system PATH.
2. Reads the current version from `.watcher_version`.
3. Auto-increments patch version and build number:
   - `4.3.2+26` &rarr; `4.3.3+27`
   - Handles rollover (e.g. `4.3.9` &rarr; `4.4.0`).
4. Executes `flutter build apk --release --no-pub`.
5. Renames the output artifact to `Release/Watcher-v<VERSION>-build<NUMBER>.apk`.
6. Enforces local build retention: **prunes older builds to keep only the latest 2 APKs**.
7. Updates `.watcher_version` with the newly compiled version upon complete build success.

---

## 3. Release Safety Guardrail
- **Distribution Prohibition**: Under no circumstances should an automated agent compile or distribute a release APK without explicit user authorization.
- **Git Push Protection**: Local test builds are not pushed to GitHub release assets automatically.

---

## 4. Signing & Verification

### Current state
Release APKs are signed with the **Android debug key** of the machine that builds them
(`~/.android/debug.keystore`). Every existing install was signed this way, so:

- **Back up `~/.android/debug.keystore`.** If it is lost, no future build can update an existing install.
- A build made on another machine has a different debug key and will fail to install over the app.

### Optional: a dedicated release keystore
`android/app/build.gradle.kts` signs the release build with a real keystore when
`android/key.properties` exists, and falls back to the debug key when it does not.

1. Create the keystore once, outside the repository:
   ```bash
   keytool -genkeypair -v -keystore ~/keys/watcher-release.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias watcher
   ```
2. Create `android/key.properties` (git-ignored — never commit it or the keystore):
   ```properties
   storeFile=/absolute/path/to/watcher-release.jks
   storePassword=<store password>
   keyAlias=watcher
   keyPassword=<key password>
   ```

> **Warning — switching keys breaks updates.** Android refuses to install an APK over an app
> signed with a different key. After switching, every user must uninstall and reinstall once,
> which deletes local data: export a backup (Settings → Data & Backup) first. Google Sign-In
> must also have the new key's SHA-1 registered, or Drive backup sign-in will fail.

### Verify every release build
```bash
scripts/verify_release_apk.sh                      # prints signer and SHA-1
scripts/verify_release_apk.sh <apk> <expected-sha1> # exits 1 on mismatch
```

### Code shrinking
Release builds run R8 (`isMinifyEnabled`, `isShrinkResources`) with
[`android/app/proguard-rules.pro`](../../android/app/proguard-rules.pro). The rules keep the
`flutter_local_notifications` classes and Gson type information; without them scheduled
reminders are lost after a reboot.

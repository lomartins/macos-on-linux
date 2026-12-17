# Kotlin Multiplatform from Linux with a supported Mac

Use Linux for editing, JVM tests, and the Android build. Use a supported Mac for Kotlin/Native iOS linking, the Xcode app build, and the Simulator. SSH runs the commands **on the Mac**; Screen Sharing lets you see the Mac's desktop. No macOS VM is needed.

**Status:** These are reproduction steps and acceptance checks, not recorded successes. The earlier VM experiment measured Recovery only. No real-Mac build, iOS Simulator launch, or KMP build was run for this draft.

## 1. Pick the project and toolchain

- Use a supported Mac (Apple silicon is the baseline here) whose installed macOS can run the **full Xcode** version compatible with your Kotlin Multiplatform Gradle plugin. Match Kotlin, Gradle and the Android Gradle Plugin (AGP) using JetBrains' compatibility table, then check Apple’s macOS, SDK, deployment-target and simulator matrix.[2][4]
- Install a JDK compatible with the project's Gradle wrapper and AGP on both systems. Install the Android SDK platform required by `compileSdk` and SDK Build Tools on Linux; make the SDK discoverable with `ANDROID_HOME` or a machine-local `local.properties`. If the generated Android modules require SDK discovery while Gradle configures the Xcode build on the Mac, set up the Android SDK there too. Keep local SDK paths out of Git.
- In the Kotlin Multiplatform IDE wizard, create a **Gradle** project with **Android** and **iOS**, choosing **Do not share UI** for iOS. Follow JetBrains' native UI example for the starter layout; the names used below are `androidApp`, `sharedLogic`, and `iosApp`.[1]
- Put portable business logic in `commonMain` and its tests in `commonTest`. Keep platform implementations in the appropriate source sets, e.g. `androidMain` and `iosMain`. Use the generated Xcode integration, or configure JetBrains' direct integration (`embedAndSignAppleFrameworkForXcode`) for a `binaries.framework` with no CocoaPods dependencies.[3] An Xcode build of that scheme should run the Gradle build phase; a standalone Swift-only build doesn't demonstrate the shared Kotlin framework was built.
- In the shared module use `iosSimulatorArm64()` for the Apple silicon Simulator and `iosArm64()` for physical arm64 devices. These are different targets even though both use arm64. Only add `iosX64()` if deliberately targeting a supported Intel Simulator with a compatible Mac, Xcode and runtime. This tutorial does not require it.[2][4]
- Keep the generated wrapper and version catalog. For repeat runs use the same Git revision on both machines; record it together with JDK, Kotlin, Gradle, AGP, macOS, Xcode and the iOS runtime. Use only a code location you are authorized to sync, and do not copy credentials, keystores or signing material.

If starting from the wizard example and there is no JVM target yet, add `jvm()` to the **existing** `kotlin { }` block and ensure the existing `sourceSets` block includes `commonTest.dependencies { implementation(kotlin("test")) }` once. Adapt the example for renamed modules or targets. For a nonempty portable test suite, try these files in the shared module:

`sharedLogic/src/commonMain/kotlin/example/validation/SharedGreeting.kt`

```kotlin
package example.validation

fun sharedGreeting(name: String): String = "Hello, ${name.trim()}!"
```

`sharedLogic/src/commonTest/kotlin/example/validation/SharedGreetingTest.kt`

```kotlin
package example.validation

import kotlin.test.Test
import kotlin.test.assertEquals

class SharedGreetingTest {
    @Test
    fun greetsWithTrimmedName() {
        assertEquals("Hello, Kotlin!", sharedGreeting(" Kotlin "))
    }
}
```

For an end-to-end check, make the starter app's shared greeting call this function and have both app UIs show the result. This makes a changed string observable rather than treating an unchanged starter screen as proof of shared-code changes.

## 2. Run shared and Android checks on Linux

From the KMP project's root (not this documentation repo):

```sh
git rev-parse HEAD
./gradlew --version
./gradlew :sharedLogic:tasks --all :androidApp:tasks --all
./gradlew :sharedLogic:jvmTest :androidApp:testDebugUnitTest :androidApp:assembleDebug
```

Use the task names from your wrapper if modules, JVM targets, flavors or build types are named differently. Confirm that both test reports contain at least one executed test, not `NO-SOURCE`. If your starter has no Android app unit test, add JUnit 4 for that app (`testImplementation("junit:junit:4.13.2")` in its `dependencies` block) and create `androidApp/src/test/java/example/validation/SharedGreetingAndroidTest.kt`:

```kotlin
package example.validation

import org.junit.Assert.assertEquals
import org.junit.Test

class SharedGreetingAndroidTest {
    @Test
    fun appCanCallSharedLogic() {
        assertEquals("Hello, Android!", sharedGreeting(" Android "))
    }
}
```

Confirm the debug APK exists under `androidApp/build/outputs/apk/` and inspect `build/reports/tests/` under the modules that ran tests.[11] For device tests set up an Android emulator/device and run the relevant `connectedDebugAndroidTest` task separately.[11]

## 3. Connect to the Mac and prepare Xcode

On the Mac, open **System Settings → General → Sharing**. Enable **Remote Login** only for your development account; leave remote full disk access off unless required and approved.[7] For the UI, enable **Screen Sharing** only for permitted accounts; use it on a trusted LAN or private VPN, without public router port forwarding.[8] Verify the Mac’s SSH host key through a trusted channel before trusting it in your client. The account and host below are placeholders:

```sh
ssh developer@mac.example.com
```

For the GUI from Linux, use a VNC client compatible with macOS Screen Sharing. Prefer supported account authentication. If your client specifically requires VNC password compatibility, enable it only if permitted and use an SSH tunnel. In a separate Linux terminal, keep this connection open and point the viewer to host `localhost`, port `15900`. The local listener stays on loopback; do not expose Screen Sharing or the tunnel to other hosts.[8]

```sh
ssh -N -o ExitOnForwardFailure=yes \
  -L localhost:15900:localhost:5900 developer@mac.example.com
```

On the **Mac** install full Xcode from Apple, open it once to finish first-launch tasks as an authorized user, and install iOS platform support plus an iOS Simulator runtime under **Xcode → Settings → Components**.[4][5] The standalone Command Line Tools package is not enough for this workflow. If several Xcode versions are installed or `xcode-select -p` points to standalone tools, set `DEVELOPER_DIR` to the intended app's `Contents/Developer` for this shell (for example `export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`). Check the versions, runtime and available devices:[5][6]

```sh
sw_vers
uname -m
java -version
xcode-select -p
xcodebuild -version
xcrun simctl list runtimes
xcrun simctl list devices available
```

If no iOS device is listed for the installed runtime, create one in Xcode's Devices and Simulators window (or Device Hub, depending on the Xcode version). If Gradle runs in a noninteractive Xcode build phase, ensure its JDK and any needed SDK can be located without your interactive shell configuration.

## 4. Build, install and launch on the Mac

In a checkout of the same KMP revision on the Mac, list the Xcode schemes and destinations from the project root. This example uses an `.xcodeproj`; use `-workspace` in place of `-project` if your app uses a workspace. Change `iosApp` if your shared scheme is named differently.

```sh
git rev-parse HEAD
xcodebuild -list -project iosApp/iosApp.xcodeproj
xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp -showdestinations
```

Select an **iOS Simulator** UDID present in the available devices list and under the scheme's destinations. Replace `REPLACE_WITH_SIMULATOR_UDID`. Adjust `APP_PATH` if the built product name is not `iosApp.app`. `bootstatus -b` boots the device if needed and waits; `xcrun simctl help bootstatus`, `help install`, and `help launch` describe the installed tool's behavior.[6]

```sh
(
  set -eu
  SIM_UDID='REPLACE_WITH_SIMULATOR_UDID'
  BUILD_DIR=$(mktemp -d)
  printf 'Derived data: %s\n' "$BUILD_DIR"
  xcodebuild -project iosApp/iosApp.xcodeproj -scheme iosApp \
    -configuration Debug -destination "platform=iOS Simulator,id=$SIM_UDID" \
    -derivedDataPath "$BUILD_DIR" build
  APP_PATH="$BUILD_DIR/Build/Products/Debug-iphonesimulator/iosApp.app"
  test -d "$APP_PATH"
  BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$APP_PATH/Info.plist")
  xcrun simctl bootstatus "$SIM_UDID" -b
  xcrun simctl install "$SIM_UDID" "$APP_PATH"
  xcrun simctl launch "$SIM_UDID" "$BUNDLE_ID"
)
```

**Accept the iOS check only when all three steps succeed:** Xcode exits zero and produces the simulator `.app`, `simctl install` exits zero, and `simctl launch` exits zero and prints the bundle identifier and process ID. Then open Simulator on the Mac desktop and verify the app renders and the shared greeting changes as expected. A printed process ID does not rule out a crash immediately after launch. Simulator validation is not physical-device signing, provisioning, distribution, or App Store validation.

## What the Recovery experiment measured

| Guest | Recovery upper bound | vCPU | RAM |
| --- | ---: | ---: | ---: |
| macOS Ventura 13.6 | 79 s | 4 | 4 GiB |
| macOS Sonoma 14 | 74 s | 4 | 4 GiB |

The source was a private first-party test record of QEMU/KVM with an AMD host. The [public CSV](docs/recovery.csv) transcribes only the guest versions, endpoint, elapsed bounds and resource configuration; host identifiers, network details, paths and raw artifacts were omitted. No measurement was rounded or reinterpreted. Each time is elapsed to the first check that showed Recovery already present; it is not the exact arrival time, a repeated benchmark or a comparison of version performance. Neither run had an applied AMD patch or GPU acceleration. Ventura reached the installer's Apple Software License Agreement; it was not accepted. Neither VM verified an installed desktop, Xcode, KMP build, or iOS Simulator.

The experimental viewers were isolated to loopback: Ventura used VNC without an SSH forward; Sonoma used SPICE and a loopback-only SSH forward, without a host home-directory share. That describes how the test was isolated, not a setup recipe. Apple's Ventura and Sonoma SLAs specify Apple-branded systems and have additional conditions on virtualization; check the agreement that applies to the version and use case before any macOS virtualization.[9][10] This tutorial does not supply a non-Apple VM setup, installation or licensing bypass.

## Sources

[1] https://kotlinlang.org/docs/multiplatform/multiplatform-create-first-app.html — JetBrains: Native UI and shared logic
[2] https://kotlinlang.org/docs/multiplatform/multiplatform-compatibility-guide.html — JetBrains: Kotlin Multiplatform compatibility guide
[3] https://kotlinlang.org/docs/multiplatform/multiplatform-direct-integration.html — JetBrains: Direct integration with Xcode
[4] https://developer.apple.com/xcode/system-requirements — Apple: Xcode SDKs and system requirements
[5] https://developer.apple.com/documentation/xcode/downloading-and-installing-additional-xcode-components — Apple: Install additional Xcode components
[6] https://developer.apple.com/documentation/xcode/interacting-with-devices-using-the-command-line — Apple: Interact with devices from the command line
[7] https://support.apple.com/guide/mac-help/allow-a-remote-computer-to-access-your-mac-mchlp1066/mac — Apple: Remote Login
[8] https://support.apple.com/guide/mac-help/turn-screen-sharing-on-or-off-mh11848/mac — Apple: Screen Sharing
[9] https://www.apple.com/legal/sla/docs/macOSVentura.pdf — Apple: macOS Ventura SLA (PDF)
[10] https://www.apple.com/legal/sla/docs/macOSSonoma.pdf — Apple: macOS Sonoma SLA (PDF)
[11] https://developer.android.com/studio/test/command-line — Android Developers: Test from the command line

# Signal: Kotlin Multiplatform on iOS Simulator

An original SwiftUI test app. `PulseCopy` in `shared/src/commonMain` clamps and scales the sample index and formats the label. The JVM tests exercise the same class compiled into the static `Signal.framework` that Swift imports. The UI test observes `Kotlin/Native signal: 0`, taps **Sample signal**, then expects `Kotlin/Native signal: 21`.

## Run it

- Apple Silicon Mac, Xcode 16.4 (16F6), iOS 18.5 Simulator runtime and JDK 17. CI uses the standard GitHub-hosted `macos-15` runner in this public repo. It is not a test of a local VM, Intel Simulator, physical iPhone, or App Store signing.
- The build uses Gradle 8.13 (SHA-256 verified on download), Kotlin 2.2.20, and publicly available build dependencies. No app services, private packages, signing credentials, or extra tools are needed.

From this directory on such a Mac:

```sh
export JAVA_HOME=$(/usr/libexec/java_home -v 17)
export DEVELOPER_DIR=/Applications/Xcode_16.4.app/Contents/Developer
bash simulator.sh "$(mktemp -d)"
```

The script checks the toolchain, creates an iPhone 16 on the exact runtime, builds for its UUID, confirms the Kotlin class is defined in the linked iOS Simulator executable, explicitly installs and launches the app, and captures `pulse.png`. It checks the installed bundle's ID and compares its executable with the build. The same Simulator runs `PulseUITests`. The script deletes only its own Simulator device on exit. The temporary build and evidence directories remain available for inspection.

On Linux, test the portable logic with JDK 17 from this directory:

```sh
export GRADLE_DIST_DIR=$(mktemp -d)
bash gradle-pinned.sh :shared:jvmTest
```

## Download public CI proof

Open a successful **KMP iOS Simulator** run for the commit. The job summary records the SHA, runner, Simulator, linked Kotlin symbol, installed bundle, process ID and UI test result. The PNG's original bytes are available in the job log without using artifact storage:

```bash
set -o pipefail
# Replace RUN_ID with the ID from the Actions run URL.
gh run view RUN_ID --repo lomartins/macos-on-linux --log > run.log
awk '{ for (i=1; i<NF; ++i) if ($i=="PULSE_PNG" && $(i+1) ~ /^[A-Za-z0-9+\/=]+$/) print $(i+1) }' run.log | base64 -d > pulse.png
awk '{ for (i=1; i<NF; ++i) if ($i=="PULSE_PNG_SHA256" && length($(i+1))==64) print $(i+1) "  pulse.png" }' run.log | shasum -a 256 -c -
```

Use `base64 -D` instead of `base64 -d` on macOS.

## Toolchain references

- [Standard GitHub-hosted runner pricing and labels](https://docs.github.com/en/actions/reference/runners/github-hosted-runners#standard-github-hosted-runners-for-public-repositories)
- [GitHub macOS 15 ARM64 image contents](https://github.com/actions/runner-images/blob/main/images/macos/macos-15-arm64-Readme.md)
- [Kotlin Multiplatform version compatibility](https://kotlinlang.org/docs/multiplatform/multiplatform-compatibility-guide.html)
- [Gradle distribution checksums](https://gradle.org/release-checksums/)

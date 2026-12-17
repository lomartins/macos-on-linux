#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
work=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/pulse.XXXXXXXX")
export GRADLE_DIST_DIR="$work/gradle-dist"
export GRADLE_USER_HOME="$work/gradle-home"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode_16.4.app/Contents/Developer}"
: "${JAVA_HOME:?Select a JDK 17 installation}"
evidence=${1:?Pass the absolute path for the evidence directory}
[[ "$evidence" = /* ]]
mkdir -p "$evidence"

udid=
cleanup() {
    if [[ -n "$udid" ]]; then
        xcrun simctl shutdown "$udid" >/dev/null 2>&1 || true
        xcrun simctl delete "$udid" >/dev/null 2>&1 || true
    fi
}
trap cleanup EXIT

summary="$evidence/run.txt"
record() { printf '%s\n' "$@" | tee -a "$summary"; }
sha=$(git rev-parse HEAD)
[[ "$sha" = "${GITHUB_SHA:-$sha}" ]]
[[ "$(uname -s)" = Darwin && "$(uname -m)" = arm64 ]]
[[ "$(xcodebuild -version)" = $'Xcode 16.4\nBuild version 16F6' ]]
[[ "$(xcrun --sdk iphonesimulator --show-sdk-version)" = 18.5 ]]
xcodebuild -checkFirstLaunchStatus
runtime=com.apple.CoreSimulator.SimRuntime.iOS-18-5
device=com.apple.CoreSimulator.SimDeviceType.iPhone-16
bundle=dev.example.kmpsignal
record "commit=$sha" "run=${GITHUB_SERVER_URL:-local}/${GITHUB_REPOSITORY:-local}/actions/runs/${GITHUB_RUN_ID:-local}" \
    "image=${ImageOS:-local} ${ImageVersion:-unknown}" "macOS=$(sw_vers -productVersion) $(sw_vers -buildVersion)" \
    "arch=$(uname -m)" "$(xcodebuild -version)" "sdk=$(xcrun --sdk iphonesimulator --show-sdk-version)" "$("$JAVA_HOME/bin/java" -version 2>&1)" \
    "gradle=8.13" "kotlin=2.2.20" "runtime=$runtime" "device=$device" "bundle=$bundle"

xcrun simctl list runtimes -j | python3 -c '
import json, sys
r = [r for r in json.load(sys.stdin)["runtimes"] if r["identifier"] == sys.argv[1] and r["isAvailable"]]
if len(r) != 1:
    sys.exit(f"Required runtime not available: {sys.argv[1]}")
print("runtime_build=" + r[0]["buildversion"])
' "$runtime" | tee -a "$summary"
udid=$(xcrun simctl create "KMP Signal fresh device" "$device" "$runtime")
[[ "$udid" =~ ^[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}$ ]]
record "udid=$udid"

record 'command: bash gradle-pinned.sh :shared:jvmTest :shared:linkDebugFrameworkIosSimulatorArm64'
bash gradle-pinned.sh :shared:jvmTest :shared:linkDebugFrameworkIosSimulatorArm64
framework=shared/build/bin/iosSimulatorArm64/debugFramework/Signal.framework
[[ "$(xcrun lipo -archs "$framework/Signal")" = arm64 ]]
grep -n 'PulseCopy' "$framework/Headers/Signal.h"
record "framework=Signal.framework: $(file -b "$framework/Signal")"

xcode=(xcodebuild -project ios/Pulse.xcodeproj -scheme Pulse -configuration Debug
    -sdk iphonesimulator -destination "platform=iOS Simulator,id=$udid"
    -derivedDataPath "$work/derived" -parallel-testing-enabled NO)
record "command: xcodebuild -project ios/Pulse.xcodeproj -scheme Pulse -configuration Debug -sdk iphonesimulator -destination id=$udid build-for-testing CODE_SIGN_IDENTITY=-"
"${xcode[@]}" build-for-testing CODE_SIGN_IDENTITY=-
app="$work/derived/Build/Products/Debug-iphonesimulator/Pulse.app"
read_bundle() { /usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$1/Info.plist"; }
[[ "$(read_bundle "$app")" = "$bundle" ]]
[[ "$(xcrun lipo -archs "$app/Pulse")" = arm64 ]]
xcrun vtool -show-build "$app/Pulse" | awk '/platform/ { print; if ($2 == "IOSSIMULATOR") ok=1 } END { exit !ok }' | tee -a "$summary"
# -U excludes undefined symbols; the exported Objective-C class must be defined in the app itself.
xcrun nm -Uj "$app/Pulse" | awk '/^_OBJC_CLASS_\$_.*PulseCopy$/ { print; ok=1 } END { exit !ok }' | tee -a "$summary"
record "built=Pulse.app ($bundle, arm64 iOS Simulator)"

record "command: xcrun simctl bootstatus $udid -b"
xcrun simctl bootstatus "$udid" -b
record "command: xcrun simctl install $udid Pulse.app"
xcrun simctl install "$udid" "$app"
record "command: xcrun simctl get_app_container $udid $bundle app"
installed=$(xcrun simctl get_app_container "$udid" "$bundle" app)
[[ "$(read_bundle "$installed")" = "$bundle" ]]
cmp "$app/Pulse" "$installed/Pulse"
record "installed=$(basename "$installed") ($bundle; executable matches build)"
record "command: xcrun simctl launch $udid $bundle"
launch=$(xcrun simctl launch "$udid" "$bundle")
[[ "$launch" =~ ^dev\.example\.kmpsignal:\ [1-9][0-9]*$ ]]
record "launch=$launch"
sleep 4
record "command: xcrun simctl io $udid screenshot pulse.png"
xcrun simctl io "$udid" screenshot "$evidence/pulse.png"
[[ -s "$evidence/pulse.png" ]]

record "command: xcodebuild -project ios/Pulse.xcodeproj -scheme Pulse -destination id=$udid -parallel-testing-enabled NO test-without-building"
"${xcode[@]}" -resultBundlePath "$work/Pulse.xcresult" test-without-building
xcrun xcresulttool get test-results summary --path "$work/Pulse.xcresult" > "$work/xcresult.json"
python3 - "$work/xcresult.json" <<'PY' | tee -a "$summary"
import json
import sys
with open(sys.argv[1]) as source:
    result = json.load(source)
counts = {key: result[key] for key in ("passedTests", "failedTests", "skippedTests")}
if counts != {"passedTests": 1, "failedTests": 0, "skippedTests": 0}:
    sys.exit(f"Unexpected XCUITest counts: {counts}")
print("xcuitest=" + json.dumps(counts, sort_keys=True))
PY
record 'proof: testKotlinSignalChangesWhenSampled observed "Kotlin/Native signal: 0" and then "Kotlin/Native signal: 21" after tapping Sample signal.'

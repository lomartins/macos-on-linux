#!/usr/bin/env bash
set -euo pipefail

# Use a fresh or trusted cache directory. No wrapper code or binaries are vendored.
: "${GRADLE_DIST_DIR:?Set GRADLE_DIST_DIR to a writable distribution directory}"
version=8.13
checksum=20f1b1176237254a6fc204d8434196fa11a4cfb387567519c61556e8710aed78
archive="gradle-$version-bin.zip"
launcher="$GRADLE_DIST_DIR/gradle-$version/bin/gradle"
if [[ ! -x "$launcher" ]]; then
    mkdir -p "$GRADLE_DIST_DIR"
    (
        cd "$GRADLE_DIST_DIR"
        curl --fail --location --silent --show-error --retry 2 --max-time 180 \
            --output "$archive" "https://services.gradle.org/distributions/$archive"
        printf '%s  %s\n' "$checksum" "$archive" | shasum -a 256 -c -
        unzip -q "$archive"
        rm "$archive"
    )
fi
exec "$launcher" --no-daemon --max-workers=2 --console=plain "$@"

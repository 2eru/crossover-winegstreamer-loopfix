#!/bin/bash
# Install / uninstall the looping-video fix into CrossOver 26.3 (macOS).
#
#   bash scripts/install.sh            install dist/winegstreamer.dll
#   bash scripts/install.sh --uninstall restore the winegstreamer.dll you had before
#
# What it changes: one file inside CrossOver.app
#   Contents/SharedSupport/CrossOver/lib/wine/x86_64-windows/winegstreamer.dll
# and re-signs CrossOver.app ad hoc (required after changing a file in the app).
# Your bottles, games and settings are not touched.
set -euo pipefail

REQUIRED_VERSION="26.3"
REPO="$(cd "$(dirname "$0")/.." && pwd)"
NEW="$REPO/dist/winegstreamer.dll"
SUMS="$REPO/dist/SHA256SUMS"

die() { echo "Error: $*" >&2; exit 1; }

APP=""
for candidate in "/Applications/CrossOver.app" "$HOME/Applications/CrossOver.app"; do
    [ -d "$candidate" ] && { APP="$candidate"; break; }
done
[ -n "$APP" ] || die "CrossOver.app not found in /Applications or ~/Applications."

VERSION="$(defaults read "$APP/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || true)"
case "$VERSION" in
    "$REQUIRED_VERSION"|"$REQUIRED_VERSION".*) ;;
    *) die "This fix is built for CrossOver $REQUIRED_VERSION only; found '${VERSION:-unknown}' at $APP." ;;
esac

DIR="$APP/Contents/SharedSupport/CrossOver/lib/wine/x86_64-windows"
DLL="$DIR/winegstreamer.dll"
BACKUP="$DLL.before-loopfix"
[ -f "$DLL" ] || die "winegstreamer.dll not found at $DLL"

if pgrep -x wineserver >/dev/null || pgrep -x CrossOver >/dev/null; then
    die "CrossOver is running. Quit CrossOver (and every game/Steam in it), then run this again."
fi

if [ "${1:-}" = "--uninstall" ]; then
    [ -f "$BACKUP" ] || die "No backup found ($BACKUP). Reinstalling CrossOver also restores the original."
    cp "$BACKUP" "$DLL"
    rm -f "$BACKUP"
    echo "Restored the previous winegstreamer.dll."
else
    [ -f "$NEW" ] || die "Missing $NEW (download the release or run scripts/build.sh)."
    (cd "$REPO/dist" && shasum -a 256 -c "$SUMS" >/dev/null) || die "Checksum mismatch for dist/winegstreamer.dll."
    if [ ! -f "$BACKUP" ]; then
        cp "$DLL" "$BACKUP"
        echo "Backed up the current DLL to: $BACKUP"
    fi
    cp "$NEW" "$DLL"
    echo "Installed the patched winegstreamer.dll."
fi

echo "Re-signing CrossOver.app (ad hoc)..."
codesign --force --deep --sign - "$APP"
echo "Done. Note: updating CrossOver replaces this file; run the installer again afterwards (if the new version is still $REQUIRED_VERSION)."

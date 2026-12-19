#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
STAGING_DIR="$BUILD_DIR/dmg-staging"
APP_NAME="Notchi"
APP_BUNDLE="$APP_NAME.app"
BG_1X="$SCRIPT_DIR/dmg-background.png"
BG_2X="$SCRIPT_DIR/dmg-background@2x.png"
BG_TIFF="$BUILD_DIR/dmg-background.tiff"
SETTINGS="$SCRIPT_DIR/dmg-settings.py"

cd "$ROOT_DIR"

echo "==> Building $APP_NAME.app (Release)..."
xcodebuild \
    -workspace Notchi.xcworkspace \
    -scheme Notchi \
    -configuration Release \
    -destination 'generic/platform=macOS' \
    -derivedDataPath "$BUILD_DIR/DerivedData" \
    CODE_SIGN_IDENTITY="-" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO \
    ONLY_ACTIVE_ARCH=NO \
    -quiet \
    build

BUILT_APP=$(find "$BUILD_DIR/DerivedData" -name "$APP_BUNDLE" -type d | head -n 1)
if [[ -z "$BUILT_APP" || ! -d "$BUILT_APP" ]]; then
    echo "Error: $APP_BUNDLE not found in build output"
    exit 1
fi
echo "    Built: $BUILT_APP"

echo "==> Verifying AppIcon.icns exists in bundle..."
ICNS_PATH="$BUILT_APP/Contents/Resources/AppIcon.icns"
if [[ ! -f "$ICNS_PATH" ]]; then
    echo "Warning: AppIcon.icns not found at $ICNS_PATH"
    echo "    (Xcode generates this from AppIcon.appiconset at build time)"
fi

rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR"
mkdir -p "$DIST_DIR" "$BUILD_DIR"

echo "==> Preparing DMG staging folder..."
cp -R "$BUILT_APP" "$STAGING_DIR/$APP_BUNDLE"

echo "==> Ad-hoc signing $APP_BUNDLE..."
codesign --force --deep --sign - "$STAGING_DIR/$APP_BUNDLE"

echo "==> Creating $APP_NAME-macOS.zip..."
ZIP_PATH="$DIST_DIR/$APP_NAME-macOS.zip"
rm -f "$ZIP_PATH"
ditto -c -k --sequesterRsrc --keepParent "$STAGING_DIR/$APP_BUNDLE" "$ZIP_PATH"
echo "    Created: $ZIP_PATH"

DMG_PATH="$DIST_DIR/$APP_NAME.dmg"
rm -f "$DMG_PATH"

# Prefer a Retina multi-resolution TIFF for Finder (tiffutil is built into macOS).
BACKGROUND_FOR_DMG="$BG_1X"
if [[ -f "$BG_1X" && -f "$BG_2X" ]] && command -v tiffutil >/dev/null 2>&1; then
    echo "==> Building Retina DMG background TIFF with tiffutil..."
    if tiffutil -cathidpicheck "$BG_1X" "$BG_2X" -out "$BG_TIFF"; then
        BACKGROUND_FOR_DMG="$BG_TIFF"
        echo "    Created: $BG_TIFF"
    else
        echo "Warning: tiffutil failed; falling back to $BG_1X"
    fi
elif [[ -f "$BG_1X" ]]; then
    echo "==> Using PNG DMG background: $BG_1X"
else
    echo "Warning: no DMG background found at $BG_1X (Finder will use a plain window)"
    BACKGROUND_FOR_DMG=""
fi

resolve_dmgbuild() {
    if command -v dmgbuild >/dev/null 2>&1; then
        echo "dmgbuild"
        return 0
    fi
    if python3 -c "import dmgbuild" >/dev/null 2>&1; then
        echo "python3 -m dmgbuild"
        return 0
    fi
    # Common --user install location on GitHub Actions / macOS runners
    local user_bin
    user_bin="$(python3 -c 'import site; print(site.USER_BASE)')/bin"
    if [[ -x "$user_bin/dmgbuild" ]]; then
        echo "$user_bin/dmgbuild"
        return 0
    fi
    return 1
}

echo "==> Creating $APP_NAME.dmg..."
if DMGBUILD_CMD="$(resolve_dmgbuild)"; then
    if [[ -z "$BACKGROUND_FOR_DMG" ]]; then
        echo "Error: dmgbuild requires a background image, but none was found."
        exit 1
    fi
    # dmgbuild places Applications symlink itself via settings; do not pre-link.
    # shellcheck disable=SC2086
    $DMGBUILD_CMD -s "$SETTINGS" \
        -D "app=$STAGING_DIR/$APP_BUNDLE" \
        -D "background=$BACKGROUND_FOR_DMG" \
        "$APP_NAME" \
        "$DMG_PATH"
    echo "    Created with dmgbuild: $DMG_PATH"
else
    echo "Warning: dmgbuild not installed; falling back to plain hdiutil create."
    echo "         Install with: python3 -m pip install --user dmgbuild"
    ln -sf /Applications "$STAGING_DIR/Applications"
    hdiutil create \
        -volname "$APP_NAME" \
        -srcfolder "$STAGING_DIR" \
        -ov \
        -format UDZO \
        "$DMG_PATH"
    echo "    Created (unstyled fallback): $DMG_PATH"
fi

rm -rf "$STAGING_DIR"

echo ""
echo "==> Build complete!"
ls -lh "$DIST_DIR"

#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
STAGING_DIR="$BUILD_DIR/dmg-staging"
APP_NAME="Notchi"
APP_BUNDLE="$APP_NAME.app"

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
mkdir -p "$DIST_DIR"

echo "==> Preparing DMG staging folder..."
cp -R "$BUILT_APP" "$STAGING_DIR/$APP_BUNDLE"

echo "==> Ad-hoc signing $APP_BUNDLE..."
codesign --force --deep --sign - "$STAGING_DIR/$APP_BUNDLE"

ln -s /Applications "$STAGING_DIR/Applications"

echo "==> Creating $APP_NAME.dmg..."
DMG_PATH="$DIST_DIR/$APP_NAME.dmg"
rm -f "$DMG_PATH"
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH"
echo "    Created: $DMG_PATH"

echo "==> Creating $APP_NAME-macOS.zip..."
ZIP_PATH="$DIST_DIR/$APP_NAME-macOS.zip"
rm -f "$ZIP_PATH"
ditto -c -k --sequesterRsrc --keepParent "$STAGING_DIR/$APP_BUNDLE" "$ZIP_PATH"
echo "    Created: $ZIP_PATH"

rm -rf "$STAGING_DIR"

echo ""
echo "==> Build complete!"
ls -lh "$DIST_DIR"

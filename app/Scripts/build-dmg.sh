#!/bin/bash
# 构建 UsageLens.app 并打包为压缩 DMG 与 SHA-256 校验文件。
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RAW_VERSION="${1:-}"
if [[ -z "$RAW_VERSION" ]]; then
  RAW_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_DIR/Resources/Info.plist")"
fi
VERSION="${RAW_VERSION#v}"
ARCH="$(uname -m)"

if [[ "${USAGE_LENS_SKIP_APP_BUILD:-0}" != "1" ]]; then
  "$APP_DIR/Scripts/build-app.sh" release >&2
fi

APP_BUNDLE="$APP_DIR/dist/UsageLens.app"
if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "error: missing app bundle at $APP_BUNDLE" >&2
  exit 1
fi

DMG_NAME="UsageLens-${VERSION}-${ARCH}.dmg"
DMG_PATH="$APP_DIR/dist/$DMG_NAME"
SHA_PATH="${DMG_PATH}.sha256"

STAGING="$(mktemp -d "${TMPDIR:-/tmp}/usage-lens-dmg.XXXXXX")"
trap 'rm -rf "$STAGING"' EXIT

ditto "$APP_BUNDLE" "$STAGING/UsageLens.app"
ln -s /Applications "$STAGING/Applications"

rm -f "$DMG_PATH" "$SHA_PATH"
/usr/bin/hdiutil create \
  -volname "UsageLens ${VERSION}" \
  -srcfolder "$STAGING" \
  -ov \
  -format UDZO \
  "$DMG_PATH" >&2

/usr/bin/hdiutil verify "$DMG_PATH" >&2

(
  cd "$APP_DIR/dist"
  /usr/bin/shasum -a 256 "$DMG_NAME" > "${DMG_NAME}.sha256"
)

echo "$DMG_PATH"

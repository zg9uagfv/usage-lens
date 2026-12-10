#!/bin/bash
# 把 SwiftPM 产物装进一个真正的 .app（菜单栏 App 需要 bundle 才能稳定常驻）。
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="${1:-release}"
# 在某些受限/沙箱环境里 SwiftPM 自带的 manifest 沙箱会被拒绝，可用
# SWIFT_BUILD_FLAGS=--disable-sandbox 追加参数。正常机器上不需要设置。
EXTRA_FLAGS="${SWIFT_BUILD_FLAGS:-}"
cd "$APP_DIR"

# shellcheck disable=SC2086
swift build -c "$CONFIG" --product UsageLens $EXTRA_FLAGS

# shellcheck disable=SC2086
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path $EXTRA_FLAGS)"
OUT="$APP_DIR/dist/UsageLens.app"

rm -rf "$OUT"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources/probes"
cp "$BIN_DIR/UsageLens" "$OUT/Contents/MacOS/UsageLens"
cp "$APP_DIR/Resources/Info.plist" "$OUT/Contents/Info.plist"
cp "$APP_DIR"/../probes/*.py "$OUT/Contents/Resources/probes/"

# 证书优先签名：保持跨重建的稳定 designated requirement，使 App 自有钥匙串条目免重复授权；
# 仅在未找到持久证书时兜底 ad-hoc（-）。
SIGN_IDENTITY="${USAGE_LENS_CODESIGN_IDENTITY:-}"
if [[ -z "$SIGN_IDENTITY" ]]; then
  IDENTITIES="$(/usr/bin/security find-identity -v -p codesigning 2>/dev/null || true)"
  for PREFIX in "Developer ID Application:" "Apple Development:" "UsageLens Local Signing"; do
    MATCH="$(printf '%s\n' "$IDENTITIES" | sed -nE "s/^[[:space:]]*[0-9]+\)[[:space:]]+([0-9A-Fa-f]{40})[[:space:]]+\"${PREFIX}[^\"]*\".*/\1/p" | head -n 1 || true)"
    if [[ -n "$MATCH" ]]; then
      SIGN_IDENTITY="$MATCH"
      break
    fi
  done
fi
if [[ -z "$SIGN_IDENTITY" ]]; then
  SIGN_IDENTITY="-"
fi

if [[ "$SIGN_IDENTITY" == "-" ]]; then
  /usr/bin/codesign --force --sign - "$OUT" >/dev/null 2>&1 || true
else
  /usr/bin/codesign --force --sign "$SIGN_IDENTITY" "$OUT" >&2
fi

echo "$OUT"

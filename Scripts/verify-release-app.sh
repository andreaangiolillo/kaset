#!/usr/bin/env bash

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
APP_PATH="$ROOT/.build/app/Kaset.app"
REQUIRE_DEVELOPER_ID=false
EXPECTED_BUNDLE_ID="com.sertacozercan.Kaset"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --require-developer-id)
      REQUIRE_DEVELOPER_ID=true
      shift
      ;;
    --bundle-id)
      [[ $# -ge 2 ]] || { echo "ERROR: --bundle-id requires a value" >&2; exit 1; }
      EXPECTED_BUNDLE_ID="$2"
      shift 2
      ;;
    --help|-h)
      cat <<USAGE
Usage: Scripts/verify-release-app.sh [--require-developer-id] [--bundle-id ID] [path/to/Kaset.app]

Checks:
  - No Sparkle configuration, framework, or installer entitlements are present
  - App Intents metadata and App Shortcut phrases are embedded
  - the Safari web extension is embedded with native messaging
  - codesign verification succeeds
  - optional Developer ID Application signing identity is used
USAGE
      exit 0
      ;;
    *)
      APP_PATH="$1"
      shift
      ;;
  esac
done

INFO_PLIST="$APP_PATH/Contents/Info.plist"
ENTITLEMENTS_PLIST=$(mktemp "${TMPDIR:-/tmp}/kaset-entitlements.XXXXXX.plist")
CODESIGN_DETAILS=$(mktemp "${TMPDIR:-/tmp}/kaset-codesign.XXXXXX.txt")
trap 'rm -f "$ENTITLEMENTS_PLIST" "$CODESIGN_DETAILS"' EXIT

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

[[ -d "$APP_PATH" ]] || fail "App bundle not found: $APP_PATH"
[[ -f "$INFO_PLIST" ]] || fail "Info.plist not found: $INFO_PLIST"

plutil -lint "$INFO_PLIST" >/dev/null

codesign --verify --deep --strict --verbose=2 "$APP_PATH"
codesign -d --entitlements :- "$APP_PATH" >"$ENTITLEMENTS_PLIST" 2>/dev/null || fail "Could not read app entitlements"
plutil -lint "$ENTITLEMENTS_PLIST" >/dev/null
codesign -dv --verbose=4 "$APP_PATH" >"$CODESIGN_DETAILS" 2>&1 || fail "Could not read code signature details"
LINKED_LIBRARIES=$(otool -L "$APP_PATH/Contents/MacOS/Kaset") || fail "Could not read linked libraries"
if grep -Fq 'Sparkle.framework/' <<< "$LINKED_LIBRARIES"; then
  fail "Kaset must not link Sparkle"
fi

python3 - "$APP_PATH" "$INFO_PLIST" "$ENTITLEMENTS_PLIST" "$EXPECTED_BUNDLE_ID" <<'PY'
import json
import plistlib
import sys
from pathlib import Path

app_path = Path(sys.argv[1])
info_path = Path(sys.argv[2])
entitlements_path = Path(sys.argv[3])
expected_bundle_id = sys.argv[4]

with info_path.open("rb") as handle:
    info = plistlib.load(handle)
with entitlements_path.open("rb") as handle:
    entitlements = plistlib.load(handle)

errors: list[str] = []
bundle_id = info.get("CFBundleIdentifier")
if bundle_id != expected_bundle_id:
    errors.append(f"CFBundleIdentifier must be {expected_bundle_id}, found {bundle_id!r}")

sparkle_keys = sorted(key for key in info if key.startswith("SU"))
if sparkle_keys:
    errors.append(f"Info.plist must not configure Sparkle: {', '.join(sparkle_keys)}")

sparkle_framework = app_path / "Contents/Frameworks/Sparkle.framework"
if sparkle_framework.exists() or sparkle_framework.is_symlink():
    errors.append(f"Sparkle must not be embedded at {sparkle_framework}")

app_intents_metadata = app_path / "Contents/Resources/Metadata.appintents/extract.actionsdata"
if not app_intents_metadata.exists():
    errors.append(f"App Intents metadata is missing at {app_intents_metadata}")
elif not json.loads(app_intents_metadata.read_text(encoding="utf-8")).get("actions"):
    errors.append("App Intents metadata declares no actions")
app_shortcut_phrases = app_path / "Contents/Resources/en.lproj/AppShortcuts.strings"
if not app_shortcut_phrases.exists():
    errors.append(f"App Shortcut phrases are missing at {app_shortcut_phrases}")
assets_car = app_path / "Contents/Resources/Assets.car"
if not assets_car.exists():
    errors.append(f"Compiled main asset catalog is missing at {assets_car}")

safari_extension = app_path / "Contents/PlugIns/KasetSafariExtension.appex"
safari_info_path = safari_extension / "Contents/Info.plist"
safari_manifest_path = safari_extension / "Contents/Resources/manifest.json"
if not safari_info_path.exists() or not safari_manifest_path.exists():
    errors.append(f"Safari web extension is missing or incomplete at {safari_extension}")
else:
    with safari_info_path.open("rb") as handle:
        safari_info = plistlib.load(handle)
    if safari_info.get("CFBundleIdentifier") != f"{expected_bundle_id}.SafariExtension":
        errors.append(f"Safari web extension bundle ID must be {expected_bundle_id}.SafariExtension")
    if safari_info.get("NSExtension", {}).get("NSExtensionPointIdentifier") != "com.apple.Safari.web-extension":
        errors.append("Safari web extension must use the com.apple.Safari.web-extension extension point")
    safari_manifest = json.loads(safari_manifest_path.read_text(encoding="utf-8"))
    if "nativeMessaging" not in safari_manifest.get("permissions", []):
        errors.append("Safari web extension manifest must request nativeMessaging")

if entitlements.get("com.apple.security.app-sandbox") is not True:
    errors.append("Kaset release app must be sandboxed")

mach_services = entitlements.get("com.apple.security.temporary-exception.mach-lookup.global-name") or []
if any(service.endswith(("-spks", "-spki")) for service in mach_services):
    errors.append("Kaset must not have Sparkle installer/status mach lookup exceptions")

if errors:
    for error in errors:
        print(f"ERROR: {error}", file=sys.stderr)
    sys.exit(1)
PY

if [[ "$REQUIRE_DEVELOPER_ID" == true ]]; then
  if ! grep -q '^Authority=Developer ID Application:' "$CODESIGN_DETAILS"; then
    cat "$CODESIGN_DETAILS" >&2
    fail "Release builds must be signed with a Developer ID Application certificate"
  fi
  if grep -q '^Authority=Apple Development:' "$CODESIGN_DETAILS"; then
    cat "$CODESIGN_DETAILS" >&2
    fail "Release builds must not be signed with an Apple Development certificate"
  fi
fi

echo "✅ Release app verification passed: $APP_PATH"

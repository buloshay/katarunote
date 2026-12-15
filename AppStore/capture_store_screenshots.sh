#!/usr/bin/env bash
set -euo pipefail

ROOT="/Users/xia/mobile_project/katarunote"
PROJECT="$ROOT/KataruNote.xcodeproj"
SCHEME="KataruNote"
BUNDLE_ID="jp.katarunote.app"
RUNTIME="${SIM_RUNTIME:-com.apple.CoreSimulator.SimRuntime.iOS-26-5}"
DERIVED_DATA="${DERIVED_DATA:-/tmp/katarunote-store-dd}"
APP_PATH="$DERIVED_DATA/Build/Products/Debug-iphonesimulator/KataruNote.app"
OUT_ROOT="$ROOT/AppStore/Screenshots"
ROUND_NUM="${GAUNTLET_ROUND:-7}"
ROUND_DIR="$ROOT/.gauntlet/captures/round_${ROUND_NUM}"
SLEEP_SEC="${CAPTURE_SLEEP:-5.5}"

mkdir -p "$OUT_ROOT/iPhone_6.9" "$OUT_ROOT/iPad_13" "$ROUND_DIR"

TMP_WORK="$(mktemp -d /tmp/katarunote-capture.XXXXXX)"
IPHONE_UDID=""
IPAD_UDID=""

cleanup() {
  for u in "$IPHONE_UDID" "$IPAD_UDID"; do
    if [[ -n "$u" ]]; then
      xcrun simctl shutdown "$u" 2>/dev/null || true
      xcrun simctl delete "$u" 2>/dev/null || true
    fi
  done
  rm -rf "$TMP_WORK"
}
trap cleanup EXIT

echo "=== Building KataruNote & KataruNoteUITests (Debug-iphonesimulator) ==="
xcodebuild build-for-testing \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination "generic/platform=iOS Simulator" \
  -derivedDataPath "$DERIVED_DATA" \
  -quiet

if [[ ! -d "$APP_PATH" ]]; then
  echo "ERROR: Built simulator app not found at $APP_PATH" >&2
  exit 1
fi

apply_ja_jp_locale_and_status_bar() {
  local udid="$1"
  xcrun simctl spawn "$udid" defaults write -g AppleLanguages -array "ja" "ja-JP" >&2
  xcrun simctl spawn "$udid" defaults write -g AppleLocale -string "ja_JP" >&2
  xcrun simctl spawn "$udid" defaults write -g AppleICUForce12HourTime -bool false >&2
  xcrun simctl shutdown "$udid" >&2
  xcrun simctl boot "$udid" >&2
  xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
  xcrun simctl status_bar "$udid" override \
    --time "9:41" \
    --dataNetwork wifi \
    --wifiMode active \
    --wifiBars 3 \
    --cellularMode active \
    --cellularBars 4 \
    --batteryState charged \
    --batteryLevel 100 >&2
}

prepare_sim() {
  local name="$1"
  local device_type="$2"
  local udid
  udid=$(xcrun simctl create "$name" "$device_type" "$RUNTIME")
  xcrun simctl boot "$udid" >&2
  xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
  apply_ja_jp_locale_and_status_bar "$udid"
  xcrun simctl install "$udid" "$APP_PATH" >&2
  printf '%s\n' "$udid"
}

safe_terminate_app() {
  local udid="$1"
  local bundle="$2"
  xcrun simctl terminate "$udid" "$bundle" >/dev/null 2>&1 &
  local pid=$!
  local elapsed=0
  while kill -0 "$pid" 2>/dev/null; do
    if (( elapsed >= 5 )); then
      kill -9 "$pid" 2>/dev/null || true
      break
    fi
    sleep 1
    ((elapsed++))
  done
  wait "$pid" 2>/dev/null || true
}

capture_iphone_shot() {
  local udid="$1"
  local appearance="$2"
  local mode="$3"
  local route="$4"
  local store_png="$5"
  local round_png="$6"

  safe_terminate_app "$udid" "$BUNDLE_ID"
  xcrun simctl ui "$udid" appearance "$appearance"
  sleep 0.5

  local args=(
    -AppleLanguages "(ja)"
    -AppleLocale "ja_JP"
    -gauntletAppearance "$appearance"
  )
  if [[ "$mode" == "onboarding" ]]; then
    args+=(-gauntletShowOnboarding YES)
  else
    args+=(-gauntletRoute "$route" -gauntletSkipOnboarding YES)
  fi

  xcrun simctl launch "$udid" "$BUNDLE_ID" "${args[@]}" >/dev/null
  sleep "$SLEEP_SEC"

  local target_png="${store_png:-$round_png}"
  xcrun simctl io "$udid" screenshot "$target_png" >/dev/null
  if [[ -n "$store_png" && -n "$round_png" ]]; then
    cp "$store_png" "$round_png"
  fi
  safe_terminate_app "$udid" "$BUNDLE_ID"
  echo "Captured iPhone: $(basename "$target_png")"
}

echo "=== Preparing iPhone 17 Pro Max (6.9-inch: 1320x2868, ja_JP) ==="
IPHONE_UDID=$(prepare_sim "Kataru-Store-iPhone69" "com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro-Max")

capture_iphone_shot "$IPHONE_UDID" light route library  "$OUT_ROOT/iPhone_6.9/01_library_light.png"         "$ROUND_DIR/iphone_library_light.png"
capture_iphone_shot "$IPHONE_UDID" dark  route library  ""                                                 "$ROUND_DIR/iphone_library_dark.png"
capture_iphone_shot "$IPHONE_UDID" dark  route studio   "$OUT_ROOT/iPhone_6.9/02_studio_dark.png"          "$ROUND_DIR/iphone_studio_dark.png"
capture_iphone_shot "$IPHONE_UDID" light route graph    "$OUT_ROOT/iPhone_6.9/03_graph_light.png"          "$ROUND_DIR/iphone_graph_light.png"
capture_iphone_shot "$IPHONE_UDID" dark  route graph    ""                                                 "$ROUND_DIR/iphone_graph_dark.png"
capture_iphone_shot "$IPHONE_UDID" dark  route oral     "$OUT_ROOT/iPhone_6.9/04_oral_dark.png"            "$ROUND_DIR/iphone_oral_dark.png"
capture_iphone_shot "$IPHONE_UDID" light route review   "$OUT_ROOT/iPhone_6.9/05_review_light.png"         "$ROUND_DIR/iphone_review_light.png"
capture_iphone_shot "$IPHONE_UDID" light route studio   "$OUT_ROOT/iPhone_6.9/06_studio_light.png"         "$ROUND_DIR/iphone_studio_light.png"
capture_iphone_shot "$IPHONE_UDID" light route settings "$OUT_ROOT/iPhone_6.9/07_settings_themes_light.png" "$ROUND_DIR/iphone_settings_light.png"
capture_iphone_shot "$IPHONE_UDID" light onboarding ""  "$OUT_ROOT/iPhone_6.9/08_onboarding_light.png"     "$ROUND_DIR/iphone_onboarding_light.png"
capture_iphone_shot "$IPHONE_UDID" dark  onboarding ""  ""                                                 "$ROUND_DIR/iphone_onboarding_dark.png"

xcrun simctl shutdown "$IPHONE_UDID" 2>/dev/null || true
xcrun simctl delete "$IPHONE_UDID" 2>/dev/null || true
IPHONE_UDID=""

echo "=== Preparing iPad Pro 13-inch M5 (13-inch Landscape: 2752x2064, ja_JP) ==="
IPAD_UDID=$(prepare_sim "Kataru-Store-iPad13" "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-M5-16GB")

XCRESULT_PATH="$TMP_WORK/iPadLandscape.xcresult"
EXPORT_DIR="$TMP_WORK/iPadExports"
mkdir -p "$EXPORT_DIR"

xcodebuild test-without-building \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -destination "id=$IPAD_UDID" \
  -derivedDataPath "$DERIVED_DATA" \
  -resultBundlePath "$XCRESULT_PATH" \
  -only-testing:KataruNoteUITests/KataruNoteUITests/testCaptureIPadLandscapeGauntletSnapshots \
  -quiet

xcrun xcresulttool export attachments \
  --path "$XCRESULT_PATH" \
  --output-path "$EXPORT_DIR" >/dev/null

python3 - "$EXPORT_DIR" "$OUT_ROOT/iPad_13" "$ROUND_DIR" <<'PYEOF'
import json
import os
import sys
from PIL import Image

export_dir, store_dir, round_dir = sys.argv[1], sys.argv[2], sys.argv[3]
manifest_path = os.path.join(export_dir, "manifest.json")
with open(manifest_path, "r", encoding="utf-8") as fh:
    entries = json.load(fh)

by_key = {}
for group in entries:
    for att in group.get("attachments", []):
        suggested = att["suggestedHumanReadableName"]
        # Format: ipad_<route>_<appearance>_0_<UUID>.png
        key = suggested.split("_0_")[0]
        by_key[key] = os.path.join(export_dir, att["exportedFileName"])

store_map = {
    "ipad_workbench_dark": "01_workbench_dark.png",
    "ipad_workbench_light": "02_workbench_light.png",
    "ipad_graph_light": "03_graph_light.png",
    "ipad_studio_dark": "04_studio_dark.png",
    "ipad_library_light": "05_library_light.png",
    "ipad_review_light": "06_review_light.png",
    "ipad_settings_light": "07_settings_themes_light.png",
    "ipad_onboarding_light": "08_onboarding_light.png",
}

round_keys = sorted(by_key.keys())

rotated_cache = {}
for key in sorted(set(store_map.keys()) | set(round_keys)):
    if key not in by_key:
        raise FileNotFoundError(f"Missing iPad attachment for {key} in {manifest_path}")
    im = Image.open(by_key[key])
    # XCUIScreen.main.screenshot() in landscapeLeft captures 2064x2752 rotated 90 deg CW;
    # rotate 90 deg CCW only when portrait-oriented so output is always upright landscape (2752x2064).
    if im.height > im.width:
        im = im.transpose(Image.Transpose.ROTATE_90)
    rotated_cache[key] = im

for key, dst_name in store_map.items():
    dst = os.path.join(store_dir, dst_name)
    rotated_cache[key].save(dst)
    print(f"Saved iPad Store: {dst_name} ({rotated_cache[key].size[0]}x{rotated_cache[key].size[1]})")

for key in round_keys:
    dst = os.path.join(round_dir, f"{key}.png")
    rotated_cache[key].save(dst)
    print(f"Saved iPad Round: {key}.png ({rotated_cache[key].size[0]}x{rotated_cache[key].size[1]})")
PYEOF

xcrun simctl shutdown "$IPAD_UDID" 2>/dev/null || true
xcrun simctl delete "$IPAD_UDID" 2>/dev/null || true
IPAD_UDID=""

echo "=== Building Gauntlet Round $ROUND_NUM Blind Comparison Pack ==="
python3 "$ROOT/.gauntlet/scripts/build_blind_round.py" "$ROUND_NUM"

echo "=== Verifying App Store PNG Dimensions ==="
for f in "$OUT_ROOT"/iPhone_6.9/*.png "$OUT_ROOT"/iPad_13/*.png; do
  dims=$(sips -g pixelWidth -g pixelHeight "$f" | awk '/pixelWidth/{w=$2} /pixelHeight/{h=$2} END{printf "%sx%s", w, h}')
  echo "$(basename "$(dirname "$f")")/$(basename "$f"): $dims"
done

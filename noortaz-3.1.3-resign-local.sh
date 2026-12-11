#!/usr/bin/env bash
# نورتاز ۳.۱.۱ — امضای مجدد APK با کلید رسمی (نصب مستقیم روی نسخه‌های قبلی)
# Usage: ./noortaz-3.1.0-resign-local.sh <keystore> <input.apk> <output.apk> [storepass] [alias]
set -euo pipefail
if [ $# -lt 3 ]; then
  echo "Usage: $0 <release.keystore> <in.apk> <out.apk> [storepass] [alias]"
  exit 1
fi
KS="$1"; IN="$2"; OUT="$3"; PASS="${4:-rezashelbi_key}"; ALIAS="${5:-noortaz_release}"
BT="${ANDROID_HOME:-$HOME/android-sdk}/build-tools/36.0.0"
if [ ! -x "$BT/apksigner" ]; then
  echo "apksigner not found at $BT — set ANDROID_HOME"; exit 1
fi
echo "→ zipalign…"
"$BT/zipalign" -f -p 4 "$IN" "$OUT.aligned"
echo "→ sign (V1+V2+V3)…"
"$BT/apksigner" sign --ks "$KS" --ks-pass "pass:$PASS" --ks-key-alias "$ALIAS" --key-pass "pass:$PASS" \
  --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true \
  --out "$OUT" "$OUT.aligned"
rm -f "$OUT.aligned"
echo "→ verify…"
"$BT/apksigner" verify --print-certs "$OUT" | head -3
echo "✓ $OUT آماده است — SHA-256 باید 38889cca0f7028314bf50bbbb4a4eef296277b6a9f8e4a0d6ea6944c2ce571e7 باشد"

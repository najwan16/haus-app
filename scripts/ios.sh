#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
ACTION="${1:-run}"
CONFIG="config/supabase.local.json"

if [[ ! -f "$CONFIG" ]]; then
  echo "Config belum ada. Salin config/supabase.example.json menjadi $CONFIG lalu isi URL dan publishable key Supabase."
  exit 1
fi

if grep -q 'YOUR_PROJECT\|YOUR_PUBLISHABLE_KEY' "$CONFIG"; then
  echo "Isi URL dan publishable key Supabase yang benar di $CONFIG terlebih dahulu."
  exit 1
fi

flutter pub get

case "$ACTION" in
  run)
    if [[ $# -ge 2 ]]; then
      flutter run -d "$2" --dart-define-from-file="$CONFIG"
    else
      flutter run --dart-define-from-file="$CONFIG"
    fi
    ;;
  ipa)
    flutter build ipa --release --dart-define-from-file="$CONFIG"
    echo "IPA output: build/ios/ipa/"
    ;;
  *)
    echo "Pemakaian: bash scripts/ios.sh [run|ipa] [device-id]"
    exit 2
    ;;
esac

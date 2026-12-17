#!/bin/bash
# Сборка IPA на macOS. Запуск: bash build-ipa.command YOURTEAMID
set -euo pipefail
cd "$(dirname "$0")"

TEAM_ID="${1:-}"
if [ -z "$TEAM_ID" ]; then
  read -rp "Введите Apple Team ID: " TEAM_ID
fi

if ! xcodebuild -version >/dev/null 2>&1; then
  echo "❌ Xcode не найден. Установите Xcode из App Store."
  exit 1
fi

/usr/libexec/PlistBuddy -c "Set :teamID $TEAM_ID" ExportOptions.plist
rm -rf build/ipa build/MeshGrades.xcarchive

echo "▶️  Архивируем..."
xcodebuild \
  -project MeshGrades.xcodeproj \
  -scheme MeshGrades \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  -archivePath build/MeshGrades.xcarchive \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  CODE_SIGN_STYLE=Automatic \
  archive

echo "▶️  Экспортируем IPA..."
xcodebuild -exportArchive \
  -archivePath build/MeshGrades.xcarchive \
  -exportPath build/ipa \
  -exportOptionsPlist ExportOptions.plist

echo ""
echo "✅ Готово:"
ls -lh build/ipa/*.ipa
open build/ipa

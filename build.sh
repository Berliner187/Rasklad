#!/bin/bash
# Сборка Rasklad.app. Запуск: ./build.sh   |   ./build.sh install  (ещё и в /Applications)
set -e
cd "$(dirname "$0")"
APP="build/Rasklad.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS"
swiftc -O -swift-version 5 -o "$APP/Contents/MacOS/Rasklad" Sources/*.swift
cp Info.plist "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp Assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
if [ -d Flags ]; then cp -R Flags "$APP/Contents/Resources/Flags"; fi
codesign --force --sign - "$APP"
echo "Готово: $APP"
if [ "$1" = "install" ]; then
  pkill -x Rasklad 2>/dev/null || true
  rm -rf /Applications/Rasklad.app
  cp -R "$APP" /Applications/
  sleep 0.5
  open /Applications/Rasklad.app
  echo "Установлено в /Applications и запущено"
else
  open "$APP"
fi

#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

VERSION=$(awk -F'"' '/MARKETING_VERSION/{print $2; exit}' project.yml)
echo "==> Building TimeIsland $VERSION (Release)"

xcodegen generate --quiet
xcodebuild \
  -project TimeIsland.xcodeproj \
  -scheme TimeIsland \
  -configuration Release \
  -derivedDataPath build \
  build 2>&1 | tail -30

APP="build/Build/Products/Release/TimeIsland.app"
[ -d "$APP" ] || { echo "build output missing"; exit 1; }

echo "==> Signing (ad-hoc)"
codesign --force --deep --sign - "$APP" >/dev/null
codesign --verify --deep --strict "$APP"

STAGE=$(mktemp -d)
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/首次打开说明.txt" <<'TXT'
时间提醒 · 灵动岛
================

安装
  把 TimeIsland.app 拖到旁边的「Applications」文件夹。

首次打开
  本应用使用本地签名(非 App Store 分发),macOS 第一次会拦截:

  方式一:右键点 TimeIsland.app → 打开 → 再点「打开」
  方式二:系统设置 → 隐私与安全性 → 仍要打开
  方式三:终端执行
          xattr -dr com.apple.quarantine /Applications/TimeIsland.app

使用
  · 鼠标移到屏幕顶部刘海处,展开倒计时
  · 顶部菜单栏图标里可以改时长、暂停、退出
  · 默认 45 分钟专注 + 15 分钟休息

TXT

mkdir -p dist
OUT="dist/TimeIsland-$VERSION.dmg"
hdiutil create -volname "时间提醒 $VERSION" -srcfolder "$STAGE" \
  -ov -format UDZO -fs HFS+ "$OUT" >/dev/null

echo "DMG=$OUT"
ls -lh "$OUT"

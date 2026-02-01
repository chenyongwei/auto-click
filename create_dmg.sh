#!/bin/bash

# 遇到错误立即停止
set -e

# 配置
APP_NAME="AutoClick"
VERSION=$(defaults read "$(pwd)/AutoClick/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "1.0")
DMG_NAME="${APP_NAME}-v${VERSION}"
DMG_DIR="dist"
TEMP_DMG_DIR="temp_dmg"

echo "📀 开始创建 DMG 安装包..."
echo "📦 应用：${APP_NAME}"
echo "🏷️  版本：v${VERSION}"

# 1. 检查应用是否存在
if [ ! -d "${APP_NAME}.app" ]; then
    echo "❌ 错误：找不到 ${APP_NAME}.app"
    echo "👉 请先运行 ./build_release.sh 构建应用"
    exit 1
fi

# 2. 创建输出目录
echo "📁 创建输出目录..."
mkdir -p "${DMG_DIR}"

# 3. 清理旧的临时文件
echo "🧹 清理旧文件..."
rm -rf "${TEMP_DMG_DIR}"
rm -f "${DMG_DIR}/${DMG_NAME}.dmg"
rm -f "${DMG_DIR}/${DMG_NAME}-temp.dmg"

# 4. 创建临时 DMG 目录
echo "📂 准备 DMG 内容..."
mkdir -p "${TEMP_DMG_DIR}"

# 5. 复制应用到临时目录
echo "📋 复制应用..."
cp -R "${APP_NAME}.app" "${TEMP_DMG_DIR}/"

# 6. 创建应用程序文件夹的符号链接
echo "🔗 创建应用程序链接..."
ln -s /Applications "${TEMP_DMG_DIR}/Applications"

# 7. 可选：添加自述文件到 DMG
if [ -f "README.md" ]; then
    cp README.md "${TEMP_DMG_DIR}/"
fi

# 8. 创建临时 DMG
echo "🔨 创建 DMG 镜像..."
hdiutil create -volname "${APP_NAME}" \
    -srcfolder "${TEMP_DMG_DIR}" \
    -ov -format UDRW \
    "${DMG_DIR}/${DMG_NAME}-temp.dmg"

# 9. 挂载临时 DMG 以设置视图选项
echo "📌 配置 DMG 布局..."
MOUNT_DIR="/Volumes/${APP_NAME}"
hdiutil attach "${DMG_DIR}/${DMG_NAME}-temp.dmg" -mountpoint "${MOUNT_DIR}"

# 10. 设置 Finder 视图选项（使用 AppleScript）
osascript <<EOF
tell application "Finder"
    tell disk "${APP_NAME}"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {100, 100, 600, 400}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 72
        set position of item "${APP_NAME}.app" of container window to {150, 150}
        set position of item "Applications" of container window to {350, 150}
        close
        open
        update without registering applications
        delay 2
    end tell
end tell
EOF

# 11. 卸载临时 DMG
echo "💾 完成布局设置..."
sync
hdiutil detach "${MOUNT_DIR}" -force

# 12. 转换为压缩的只读 DMG
echo "🗜️  压缩 DMG..."
hdiutil convert "${DMG_DIR}/${DMG_NAME}-temp.dmg" \
    -format UDZO \
    -o "${DMG_DIR}/${DMG_NAME}.dmg"

# 13. 清理临时文件
echo "🧹 清理临时文件..."
rm -rf "${TEMP_DMG_DIR}"
rm -f "${DMG_DIR}/${DMG_NAME}-temp.dmg"

# 14. 完成
echo ""
echo "✅ DMG 创建完成！"
echo ""
echo "📍 位置：$(pwd)/${DMG_DIR}/${DMG_NAME}.dmg"
echo "📏 大小：$(du -sh "${DMG_DIR}/${DMG_NAME}.dmg" | cut -f1)"
echo ""
echo "👉 测试 DMG：open ${DMG_DIR}/${DMG_NAME}.dmg"
echo "👉 校验 DMG：hdiutil verify ${DMG_DIR}/${DMG_NAME}.dmg"

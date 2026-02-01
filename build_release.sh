#!/bin/bash

# 遇到错误立即停止
set -e

# 获取版本信息
VERSION=$(defaults read "$(pwd)/AutoClick/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "1.0")
BUILD=$(defaults read "$(pwd)/AutoClick/Info.plist" CFBundleVersion 2>/dev/null || echo "1")

echo "🚀 开始构建 AutoClick (Release v${VERSION} build ${BUILD})..."

# 1. 清理旧的构建产物
echo "🧹 清理旧的构建..."
rm -rf .build/release
rm -rf AutoClick.app/Contents/MacOS/AutoClick

# 2. 编译 Release 版本
echo "⚙️  编译 Release 版本..."
swift build -c release --arch arm64 --arch x86_64 2>/dev/null || swift build -c release

# 3. 确保应用包目录结构存在
echo "📦 准备应用程序包结构..."
mkdir -p AutoClick.app/Contents/MacOS
mkdir -p AutoClick.app/Contents/Resources

# 4. 复制可执行文件
echo "📋 复制可执行文件..."
cp .build/release/AutoClick AutoClick.app/Contents/MacOS/

# 5. 确保 Info.plist 是最新的
echo "📝 更新 Info.plist..."
cp AutoClick/Info.plist AutoClick.app/Contents/Info.plist

# 6. 复制图标资源（如果存在）
if [ -f "AutoClick.app/Contents/Resources/AppIcon.icns" ]; then
    echo "🎨 图标资源已存在"
else
    echo "⚠️  警告：未找到应用图标"
fi

# 7. 设置可执行权限
echo "🔧 设置可执行权限..."
chmod +x AutoClick.app/Contents/MacOS/AutoClick

# 8. 代码签名（临时签名，适用于本地使用）
echo "✍️  添加临时签名..."
codesign --force --deep --sign - AutoClick.app 2>/dev/null || echo "⚠️  签名失败（可能需要 Xcode 命令行工具）"

# 如需正式签名，请使用：
# codesign --force --deep --sign "Developer ID Application: Your Name (TEAM_ID)" AutoClick.app

# 9. 清理扩展属性
echo "🧼 清理扩展属性..."
xattr -cr AutoClick.app 2>/dev/null || true

# 10. 验证应用包
echo "🔍 验证应用包..."
if [ -f "AutoClick.app/Contents/MacOS/AutoClick" ]; then
    echo "✅ 构建完成！"
    echo ""
    echo "📍 应用位于：$(pwd)/AutoClick.app"
    echo "📊 版本：v${VERSION} (build ${BUILD})"
    echo "📏 大小：$(du -sh AutoClick.app | cut -f1)"
    echo ""
    echo "👉 测试运行：open AutoClick.app"
    echo "👉 创建 DMG：./create_dmg.sh"
else
    echo "❌ 构建失败：可执行文件未找到"
    exit 1
fi

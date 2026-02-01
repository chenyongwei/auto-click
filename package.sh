#!/bin/bash

# 一键打包脚本 - 构建 AutoClick 并创建 DMG 安装包
# 用法：./package.sh

# 遇到错误立即停止
set -e

echo "╔══════════════════════════════════════════════════════╗"
echo "║       AutoClick 一键打包工具                         ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""

# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

# 1. 检查必要的工具
echo "🔍 检查构建环境..."
if ! command -v swift &> /dev/null; then
    echo "❌ 错误：未找到 Swift 编译器"
    echo "👉 请安装 Xcode 或 Xcode Command Line Tools"
    exit 1
fi

if ! command -v hdiutil &> /dev/null; then
    echo "❌ 错误：未找到 hdiutil 工具"
    exit 1
fi

echo "✅ 环境检查通过"
echo ""

# 2. 清理旧的发布文件
echo "🧹 清理旧的发布文件..."
rm -rf dist/*.dmg 2>/dev/null || true
echo ""

# 3. 运行构建脚本
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "步骤 1/2：构建应用"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
./build_release.sh
echo ""

# 4. 运行 DMG 创建脚本
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "步骤 2/2：创建 DMG 安装包"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
./create_dmg.sh
echo ""

# 5. 显示总结
echo "╔══════════════════════════════════════════════════════╗"
echo "║       ✅ 打包完成！                                  ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""
echo "📦 发布文件："
ls -lh dist/*.dmg 2>/dev/null || echo "未找到 DMG 文件"
echo ""
echo "🚀 下一步："
echo "   1. 测试 DMG：open dist/*.dmg"
echo "   2. 安装应用：将 AutoClick.app 拖到应用程序文件夹"
echo "   3. 分发 DMG：将 dist/ 目录中的 DMG 文件分享给用户"
echo ""

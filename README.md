# AutoClick - macOS 自动点击工具

<div align="center">

**一款智能的 macOS 自动点击应用，通过图像识别自动检测和点击应用中的按钮**

[![macOS](https://img.shields.io/badge/macOS-14.0+-blue.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-5.9+-orange.svg)](https://swift.org/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

---

## ✨ 功能特性

- 🎯 **智能识别**：基于图像模板匹配，自动识别应用窗口中的按钮
- ⚡ **即时响应**：检测到按钮后立即执行点击操作
- 🖥️ **后台监控**：即使目标窗口被遮挡也能持续监控
- 🎛️ **灵活配置**：支持多个应用、多个按钮模板的同时监控
- ⌨️ **全局快捷键**：使用 `Cmd+Shift+A` 快速启动/停止监控
- 📊 **日志记录**：详细记录所有匹配和点击操作，便于调试

## 📥 安装

### 方式一：DMG 安装（推荐）

1. 下载最新的 `AutoClick-vX.X.dmg` 文件
2. 双击打开 DMG 文件
3. 将 **AutoClick.app** 拖拽到 **应用程序** 文件夹
4. 完成！从启动台或应用程序文件夹启动 AutoClick

### 方式二：从源码构建

```bash
# 克隆仓库
git clone <repository-url>
cd auto-click

# 一键构建和打包
chmod +x package.sh
./package.sh

# 或者只构建应用
chmod +x build_release.sh
./build_release.sh
```

## 🚀 使用指南

### 1️⃣ 首次启动

启动 AutoClick 后，您会在菜单栏看到点击图标 <img src="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='16' height='16' fill='currentColor'%3E%3Cpath d='M3.5 2a.5.5 0 0 0-.5.5v11a.5.5 0 0 0 .5.5h9a.5.5 0 0 0 .5-.5v-11a.5.5 0 0 0-.5-.5h-9z'/%3E%3C/svg%3E" alt="icon" style="vertical-align: middle;"/>。

### 2️⃣ 授权权限

AutoClick 需要以下系统权限：

- **屏幕录制权限**：用于截取目标应用窗口并识别按钮
- **辅助功能权限**：用于执行自动点击操作

首次运行时会自动提示授权，您也可以在 **系统设置 > 隐私与安全性** 中手动授权。

### 3️⃣ 配置监控

1. **打开设置窗口**
   - 点击菜单栏图标
   - 选择"打开设置"

2. **选择目标应用**
   - 在"应用选择"标签中
   - 选择要监控的应用（如 Safari、Chrome 等）
   - 点击"添加到监控列表"

3. **创建按钮模板**
   - 切换到"模板管理"标签
   - 点击"捕获新模板"
   - 框选要自动点击的按钮区域
   - 保存模板

### 4️⃣ 开始监控

有两种方式启动监控：

- **方式一**：点击菜单栏图标，选择"开始监控"
- **方式二**：按快捷键 `Cmd+Shift+A`

监控启动后，图标会变化，表示正在监控中。

### 5️⃣ 查看日志

- 在设置窗口的"日志"标签中
- 可以查看所有的匹配和点击记录
- 包括时间、应用名称、操作结果等详细信息

## ⌨️ 快捷键

| 快捷键 | 功能 |
|--------|------|
| `Cmd+Shift+A` | 启动/停止监控 |

## ⚙️ 高级配置

### 扫描间隔

在"配置"标签中，您可以调整扫描间隔（默认 500ms）：

- **更短间隔**（如 200ms）：响应更快，但 CPU 占用更高
- **更长间隔**（如 1000ms）：更省电，但响应稍慢

### 匹配阈值

调整相似度阈值（默认 0.90）：

- **更高阈值**（如 0.95）：更精确，但可能漏检
- **更低阈值**（如 0.85）：更宽松，但可能误判

## 🔧 开发者信息

### 项目结构

```
auto-click/
├── AutoClick/              # 应用源代码
│   ├── Models/            # 数据模型
│   ├── Services/          # 核心服务
│   ├── Views/             # UI 视图
│   └── Utilities/         # 工具类
├── build_release.sh       # 构建脚本
├── create_dmg.sh          # DMG 打包脚本
├── package.sh             # 一键打包脚本
└── Package.swift          # Swift Package 配置
```

### 构建脚本

- **`build_release.sh`**：构建 Release 版本的应用
- **`create_dmg.sh`**：创建 DMG 安装包
- **`package.sh`**：一键完成构建和打包

### 技术栈

- **语言**：Swift 5.9+
- **框架**：SwiftUI, ScreenCaptureKit, Vision
- **平台**：macOS 14.0+
- **架构**：arm64 & x86_64 通用二进制

## 📝 常见问题

<details>
<summary><strong>Q: 为什么点击位置不准确？</strong></summary>

A: 这可能是由于：
1. 模板截取时包含了太多背景
2. 目标按钮在不同状态下外观差异较大
3. 屏幕缩放设置影响坐标计算

**解决方法**：重新截取模板，只包含按钮核心区域。
</details>

<details>
<summary><strong>Q: 无法检测到按钮？</strong></summary>

A: 请检查：
1. 是否已授予屏幕录制权限
2. 模板图像是否清晰、完整
3. 降低匹配阈值到 0.85 试试
4. 确保目标应用在运行状态
</details>

<details>
<summary><strong>Q: CPU 占用率过高？</strong></summary>

A: 可以：
1. 增加扫描间隔（如设置为 1000ms）
2. 减少监控的应用数量
3. 减少模板数量
</details>

<details>
<summary><strong>Q: 如何卸载？</strong></summary>

A: 
1. 退出 AutoClick 应用
2. 从应用程序文件夹删除 AutoClick.app
3. （可选）在系统设置中移除授予的权限
</details>

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

Copyright © 2026 AutoClick. All rights reserved.

---

<div align="center">
Made with ❤️ for macOS automation
</div>

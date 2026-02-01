import SwiftUI
import AppKit

/// StatusBar 管理器 - 使用传统 NSStatusItem API
class StatusBarController: ObservableObject {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    
    weak var state: MonitoringState?
    weak var engine: MonitoringEngine?
    
    init() {
        setupStatusBar()
    }
    
    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "cursorarrow.click", accessibilityDescription: "AutoClick")
            button.action = #selector(togglePopover)
            button.target = self
        }
        
        // 创建 Popover
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 400)
        popover?.behavior = .transient
        popover?.animates = true
    }
    
    func updatePopoverContent(state: MonitoringState, engine: MonitoringEngine) {
        self.state = state
        self.engine = engine
        
        let contentView = MenuBarView()
            .environmentObject(state)
            .environmentObject(engine)
        
        popover?.contentViewController = NSHostingController(rootView: contentView)
    }
    
    func updateIcon(isMonitoring: Bool) {
        if let button = statusItem?.button {
            let iconName = isMonitoring ? "cursorarrow.click.2" : "cursorarrow.click"
            button.image = NSImage(systemSymbolName: iconName, accessibilityDescription: "AutoClick")
        }
    }
    
    @objc func togglePopover() {
        if let button = statusItem?.button {
            if let popover = popover {
                if popover.isShown {
                    popover.performClose(nil)
                } else {
                    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                    // 激活应用以便接收键盘输入
                    NSApp.activate(ignoringOtherApps: true)
                }
            }
        }
    }
    
    func closePopover() {
        popover?.performClose(nil)
    }
}

/// AppDelegate 用于处理应用生命周期
class AppDelegate: NSObject, NSApplicationDelegate {
    var statusBarController: StatusBarController!
    var state: MonitoringState!
    var engine: MonitoringEngine!
    var settingsWindow: NSWindow?
    var hotkeyService: HotkeyService!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 设置为 accessory 应用（只显示菜单栏图标，不显示 Dock 图标）
        NSApp.setActivationPolicy(.accessory)
        
        // 初始化状态和引擎
        state = MonitoringState()
        engine = MonitoringEngine()
        
        // 初始化状态栏
        statusBarController = StatusBarController()
        statusBarController.updatePopoverContent(state: state, engine: engine)
        
        // 初始化全局快捷键
        hotkeyService = HotkeyService()
        hotkeyService.onToggle = { [weak self] in
            self?.toggleMonitoring()
        }
        
        // 监听打开设置的通知
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(openSettings),
            name: .openSettings,
            object: nil
        )
        
        print("AutoClick 已启动，扩展功能已就绪")
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        engine.stopMonitoring()
    }
    
    @objc func openSettings() {
        // 关闭 popover
        statusBarController.closePopover()
        
        if settingsWindow == nil {
            let contentView = MainWindow()
                .environmentObject(state!)
                .environmentObject(engine!)
            
            settingsWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 900, height: 700),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            settingsWindow?.title = "AutoClick 设置"
            settingsWindow?.contentView = NSHostingView(rootView: contentView)
            settingsWindow?.center()
            settingsWindow?.isReleasedWhenClosed = false
        }
        
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @MainActor
    private func toggleMonitoring() {
        guard !state.monitoringWindows.isEmpty, !state.templates.isEmpty else {
            // 如果没有配置好，打开设置窗口
            openSettings()
            return
        }
        
        engine.toggleMonitoring(
            windows: state.monitoringWindows,
            templates: state.templates,
            scanInterval: state.config.scanInterval,
            onMatch: { result in
                self.state.recordMatch(result)
            },
            onClick: { log in
                self.state.recordClick(log: log)
            }
        )
        
        // 更新图标状态（这里简单使用 Timer 轮询或者 binding 会更好，但 engine update 会触发 UI）
        // 实际图标更新可能需要监听 engine.isMonitoring
        // 这里只是动作触发
    }
}

/// AutoClick 应用入口
@main
struct AutoClickApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        // 使用 Settings scene 作为备用
        Settings {
            EmptyView()
        }
    }
}

import Foundation
import ScreenCaptureKit

/// 监控状态
enum MonitoringStatus: String {
    case idle = "空闲"
    case monitoring = "监控中"
    case paused = "已暂停"
    case error = "错误"
}

/// 目标应用信息
struct TargetApp: Identifiable, Hashable {
    let id: pid_t
    let name: String
    let bundleIdentifier: String?
    let icon: NSImage?
    
    init(from app: NSRunningApplication) {
        self.id = app.processIdentifier
        self.name = app.localizedName ?? "未知应用"
        self.bundleIdentifier = app.bundleIdentifier
        self.icon = app.icon
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: TargetApp, rhs: TargetApp) -> Bool {
        lhs.id == rhs.id
    }
}

/// 目标窗口信息
struct TargetWindow: Identifiable, Hashable, Codable {
    let id: CGWindowID
    let title: String
    let owningAppName: String // 为了 Codable 简化，只存名称
    let frame: CGRect
    
    // 自定义初始化
    init(id: CGWindowID, title: String, owningApp: TargetApp?, frame: CGRect) {
        self.id = id
        self.title = title
        self.owningAppName = owningApp?.name ?? "未知应用"
        self.frame = frame
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: TargetWindow, rhs: TargetWindow) -> Bool {
        lhs.id == rhs.id
    }
}

/// 匹配结果
struct MatchResult {
    let template: ButtonTemplate
    let location: CGPoint       // 在窗口内的位置
    let confidence: Float       // 匹配置信度（距离，越小越好）
    let timestamp: Date
    let window: TargetWindow?    // 匹配到的窗口
    
    /// 计算按钮中心点
    var centerInWindow: CGPoint {
        location
    }
}

/// 监控配置
class MonitoringConfig: ObservableObject {
    @Published var scanInterval: TimeInterval = 0.2     // 扫描间隔（秒）
    @Published var clickCooldown: TimeInterval = 1.0    // 点击冷却时间
    @Published var maxMatchDistance: Float = 0.1        // 最大匹配距离
}

/// 全局监控状态
class MonitoringState: ObservableObject {
    @Published var status: MonitoringStatus = .idle
    @Published var selectedApp: TargetApp?
    
    // 主选窗口（用于截图添加模板）
    @Published var selectedWindow: TargetWindow?
    
    // 是否监控应用的所有窗口
    @Published var monitorAllAppWindows: Bool = true
    
    // 监控窗口列表（支持多窗口）
    @Published var monitoringWindows: Set<TargetWindow> = []
    
    @Published var templates: [ButtonTemplate] = []
    @Published var lastMatch: MatchResult?
    @Published var lastError: String?
    
    @Published var clickLogs: [ClickLog] = []
    @Published var matchCount: Int = 0
    @Published var clickCount: Int = 0
    
    // 配置
    @Published var config = MonitoringConfig()
    
    // 存储路径
    private let templatesKey = "savedTemplates"
    
    init() {
        loadTemplates()
    }
    
    // MARK: - Template Management
    
    func addTemplate(_ template: ButtonTemplate) {
        templates.append(template)
        saveTemplates()
    }
    
    func removeTemplate(_ template: ButtonTemplate) {
        templates.removeAll { $0.id == template.id }
        saveTemplates()
    }
    
    func updateTemplate(_ template: ButtonTemplate) {
        if let index = templates.firstIndex(where: { $0.id == template.id }) {
            templates[index] = template
            saveTemplates()
        }
    }
    
    // MARK: - Import / Export
    
    func exportTemplates() -> URL? {
        guard let data = try? JSONEncoder().encode(templates) else { return nil }
        
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("AutoClick_Templates.json")
        try? data.write(to: tempURL)
        return tempURL
    }
    
    func importTemplates(from url: URL) -> Bool {
        guard let data = try? Data(contentsOf: url),
              let imported = try? JSONDecoder().decode([ButtonTemplate].self, from: data) else {
            return false
        }
        
        // 合并而非覆盖? 这里我们追加且去重(按ID)
        for template in imported {
            if !templates.contains(where: { $0.id == template.id }) {
                templates.append(template)
            }
        }
        saveTemplates()
        return true
    }
    
    // MARK: - Persistence
    
    private func saveTemplates() {
        if let encoded = try? JSONEncoder().encode(templates) {
            UserDefaults.standard.set(encoded, forKey: templatesKey)
        }
    }
    
    private func loadTemplates() {
        if let data = UserDefaults.standard.data(forKey: templatesKey),
           let decoded = try? JSONDecoder().decode([ButtonTemplate].self, from: data) {
            templates = decoded
        }
    }
    
    // MARK: - Status & Logging
    
    func recordMatch(_ result: MatchResult) {
        lastMatch = result
        matchCount += 1
    }
    
    func recordClick(log: ClickLog) {
        clickCount += 1
        clickLogs.insert(log, at: 0)
        // 限制日志数量
        if clickLogs.count > 100 {
            clickLogs = Array(clickLogs.prefix(100))
        }
    }
    
    func recordError(_ error: String) {
        lastError = error
        status = .error
    }
    
    func clearError() {
        lastError = nil
        if status == .error {
            status = .idle
        }
    }
    
    // MARK: - Window Selection
    
    func toggleWindowMonitoring(_ window: TargetWindow) {
        // 如果正在监控所有窗口，并在此时点击了某个特定的窗口，
        // 我们假设用户想要切换到手动选择模式。
        // 为了体验更平滑，我们保持该窗口的选中状态，但关闭"全选"。
        if monitorAllAppWindows {
            monitorAllAppWindows = false
            // 此时 monitoringWindows 应该是空的（或者之前的残留），
            // 我们可能希望保留用户刚才点击的那个窗口为选中状态。
            monitoringWindows = [window]
        } else {
            if monitoringWindows.contains(window) {
                monitoringWindows.remove(window)
            } else {
                monitoringWindows.insert(window)
            }
        }
    }
}

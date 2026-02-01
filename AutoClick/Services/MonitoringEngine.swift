import Foundation
import ScreenCaptureKit
import Combine

/// 监控引擎 - 主监控循环
@MainActor
class MonitoringEngine: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var isMonitoring: Bool = false
    @Published var lastCaptureTime: Date?
    @Published var lastMatchTime: Date?
    @Published var errorMessage: String?
    @Published var capturedImage: CGImage?
    
    // MARK: - Services (MainActor instances for UI use if needed)
    private let captureService = ScreenCaptureService()
    private let clickService = ClickService()
    
    // MARK: - State
    
    private var monitoringTask: Task<Void, Never>?
    
    // MARK: - Monitoring Control
    
    /// 开始监控多个窗口
    func startMonitoring(
        app: TargetApp? = nil,
        monitorAllWindows: Bool = false,
        windows: Set<TargetWindow>,
        templates: [ButtonTemplate],
        scanInterval: TimeInterval = 0.2,
        onMatch: ((MatchResult) -> Void)? = nil,
        onClick: ((ClickLog) -> Void)? = nil
    ) {
        guard !isMonitoring else { return }
        
        // 验证
        if !monitorAllWindows && windows.isEmpty {
            errorMessage = "未选择监控窗口"
            return
        }
        
        if monitorAllWindows && app == nil {
             errorMessage = "未选择目标应用"
             return
        }
        
        isMonitoring = true
        errorMessage = nil
        
        // 使用 detached task 将繁重的监控工作移出主线程
        monitoringTask = Task.detached(priority: .userInitiated) { [weak self] in
            // 在后台任务中创建独立的服务实例，避免 Actor 隔离问题
            let bgCaptureService = ScreenCaptureService()
            let bgMatchingService = ImageMatchingService()
            let bgClickService = ClickService()
            
            // 局部状态跟踪
            var lastClickTimes: [UUID: Date] = [:]
            
            // 循环检查
            while !Task.isCancelled {
                // 检查是否还在监控 (需回到主线程检查 self.isMonitoring，或者通过 cancel flag)
                // 简单起见，我们依赖 Task cancellation 和 weak self
                guard let self = self else { break }
                let shouldContinue = await self.isMonitoring
                if !shouldContinue { break }
                
                do {
                    // 确定当前要扫描的窗口列表
                    var targetWindows: [TargetWindow] = []
                    
                    if monitorAllWindows, let targetApp = app {
                        // 动态获取应用的所有窗口
                        let scWindows = try await bgCaptureService.getWindows(for: targetApp)
                        targetWindows = scWindows
                            .filter { $0.frame.width > 50 && $0.frame.height > 50 } // 过滤极小窗口
                            .map { bgCaptureService.convertToTargetWindow($0, app: targetApp) }
                    } else {
                        // 使用固定列表
                        targetWindows = Array(windows)
                    }
                    
                    // 遍历所有监控窗口
                    for targetWindow in targetWindows {
                        // 1. 获取窗口对象
                        let window = try await bgCaptureService.getSCWindow(for: targetWindow.id)
                        
                        // 2. 截取窗口
                        let (image, scale) = try await bgCaptureService.captureWindow(window)
                        
                        // 更新 UI (图像)
                        await MainActor.run {
                            self.capturedImage = image
                            self.lastCaptureTime = Date()
                        }
                        
                        // 3. 匹配模板 (CPU 密集型)
                        let matches = bgMatchingService.findTemplates(templates, in: image)
                        
                        // 4. 处理匹配结果
                        for match in matches {
                            // 检查冷却时间
                            if let lastClick = lastClickTimes[match.template.id] {
                                let elapsed = Date().timeIntervalSince(lastClick)
                                if elapsed < match.template.clickDelay {
                                    continue  // 仍在冷却中
                                }
                            }
                            
                            // 构造结果
                            let result = MatchResult(
                                template: match.template,
                                location: match.location,
                                confidence: match.score,
                                timestamp: match.timestamp,
                                window: targetWindow
                            )
                            
                            // 更新 UI 和回调
                            await MainActor.run {
                                self.lastMatchTime = Date()
                                onMatch?(result)
                            }
                            
                            // 5. 执行点击
                            do {
                                try bgClickService.click(
                                    at: result.location,
                                    windowFrame: window.frame,
                                    windowScale: scale
                                )
                                lastClickTimes[match.template.id] = Date()
                                
                                // 记录日志
                                let log = ClickLog(
                                    match: result,
                                    appName: targetWindow.owningAppName,
                                    windowTitle: targetWindow.title
                                )
                                await MainActor.run {
                                    onClick?(log)
                                }
                                
                            } catch {
                                await MainActor.run {
                                    self.errorMessage = "点击失败: \(error.localizedDescription)"
                                }
                            }
                        }
                    }
                    
                } catch {
                    // 忽略错误，继续
                    print("后台监控循环错误: \(error.localizedDescription)")
                }
                
                // 等待间隔
                try? await Task.sleep(nanoseconds: UInt64(scanInterval * 1_000_000_000))
            }
            
            // 任务结束清理
            await MainActor.run {
                if self?.isMonitoring == true {
                    self?.isMonitoring = false
                }
            }
        }
    }
    
    /// 停止监控
    func stopMonitoring() {
        isMonitoring = false
        monitoringTask?.cancel()
        monitoringTask = nil
    }
    
    /// 切换监控状态
    /// 切换监控状态
    func toggleMonitoring(
        app: TargetApp? = nil,
        monitorAllWindows: Bool = false,
        windows: Set<TargetWindow>,
        templates: [ButtonTemplate],
        scanInterval: TimeInterval = 0.2,
        onMatch: ((MatchResult) -> Void)? = nil,
        onClick: ((ClickLog) -> Void)? = nil
    ) {
        if isMonitoring {
            stopMonitoring()
        } else {
            startMonitoring(
                app: app,
                monitorAllWindows: monitorAllWindows,
                windows: windows,
                templates: templates,
                scanInterval: scanInterval,
                onMatch: onMatch,
                onClick: onClick
            )
        }
    }
    
    // MARK: - Permission Check
    
    /// 检查所有必需权限
    func checkPermissions() async -> (screenCapture: Bool, accessibility: Bool) {
        let screenCapture = await captureService.checkPermission()
        let accessibility = clickService.checkAccessibilityPermission()
        return (screenCapture, accessibility)
    }
    
    /// 请求辅助功能权限
    func requestAccessibilityPermission() {
        clickService.requestAccessibilityPermission()
    }
}

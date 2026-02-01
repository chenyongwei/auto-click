import Foundation
import ScreenCaptureKit
import AppKit

/// 屏幕捕获服务 - 使用 ScreenCaptureKit 捕获指定窗口
class ScreenCaptureService: ObservableObject {
    
    enum CaptureError: Error, LocalizedError {
        case permissionDenied
        case windowNotFound
        case captureFailedj
        case invalidImage
        
        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "没有屏幕录制权限，请在系统设置中授权"
            case .windowNotFound:
                return "未找到指定窗口"
            case .captureFailedj:
                return "截图失败"
            case .invalidImage:
                return "无效的图像数据"
            }
        }
    }
    
    // MARK: - Permission Check
    
    /// 检查是否有屏幕录制权限
    func checkPermission() async -> Bool {
        do {
            // 尝试获取可共享内容会触发权限请求
            _ = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            return true
        } catch {
            return false
        }
    }
    
    /// 请求屏幕录制权限
    func requestPermission() async -> Bool {
        return await checkPermission()
    }
    
    // MARK: - Get Available Windows
    
    /// 获取所有可用窗口
    func getAvailableContent() async throws -> SCShareableContent {
        do {
            return try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        } catch {
            throw CaptureError.permissionDenied
        }
    }
    
    /// 获取运行中的应用列表
    func getRunningApps() -> [TargetApp] {
        let apps = NSWorkspace.shared.runningApplications
        return apps
            .filter { $0.activationPolicy == .regular }  // 只显示普通应用（有窗口的）
            .map { TargetApp(from: $0) }
            .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }
    
    /// 获取指定应用的所有窗口
    func getWindows(for app: TargetApp) async throws -> [SCWindow] {
        let content = try await getAvailableContent()
        
        return content.windows.filter { window in
            guard let owningApp = window.owningApplication else { return false }
            return owningApp.processID == app.id
        }
    }
    
    /// 将 SCWindow 转换为 TargetWindow
    func convertToTargetWindow(_ scWindow: SCWindow, app: TargetApp) -> TargetWindow {
        return TargetWindow(
            id: scWindow.windowID,
            title: scWindow.title ?? "无标题",
            owningApp: app,
            frame: scWindow.frame
        )
    }
    
    // MARK: - Capture Window
    
    /// 捕获指定窗口的图像
    /// Returns: (CGImage, ScaleFactor)
    func captureWindow(_ windowID: CGWindowID) async throws -> (CGImage, CGFloat) {
        let content = try await getAvailableContent()
        
        guard let window = content.windows.first(where: { $0.windowID == windowID }) else {
            throw CaptureError.windowNotFound
        }
        
        // 确定窗口所在的屏幕及其缩放因子
        let scale = getScaleFactor(for: window.frame)
        
        // 配置捕获
        let filter = SCContentFilter(desktopIndependentWindow: window)
        
        let config = SCStreamConfiguration()
        config.width = Int(Double(window.frame.width) * scale)
        config.height = Int(Double(window.frame.height) * scale)
        config.scalesToFit = false
        config.showsCursor = false
        config.captureResolution = .best
        
        // 执行捕获
        let image = try await SCScreenshotManager.captureImage(
            contentFilter: filter,
            configuration: config
        )
        
        return (image, CGFloat(scale))
    }
    
    /// 捕获 SCWindow 对象
    func captureWindow(_ window: SCWindow) async throws -> (CGImage, CGFloat) {
        let scale = getScaleFactor(for: window.frame)
        
        let filter = SCContentFilter(desktopIndependentWindow: window)
        
        let config = SCStreamConfiguration()
        config.width = Int(Double(window.frame.width) * scale)
        config.height = Int(Double(window.frame.height) * scale)
        config.scalesToFit = false
        config.showsCursor = false
        config.captureResolution = .best
        
        let image = try await SCScreenshotManager.captureImage(
            contentFilter: filter,
            configuration: config
        )
        
        return (image, CGFloat(scale))
    }
    
    /// 获取窗口所在屏幕的缩放因子
    private func getScaleFactor(for windowFrame: CGRect) -> Double {
        // SCWindow frame 的原点是左上角 (Y 向下增加)
        // NSScreen frame 的原点是左下角 (Y 向上增加)
        // 需要进行坐标转换
        
        let screenHeight = NSScreen.screens.first?.frame.height ?? 0
        // 将 windowFrame 转换为屏幕坐标系 (左下角原点)
        let windowBottomLeftY = screenHeight - windowFrame.maxY
        let windowRect = CGRect(
            x: windowFrame.origin.x,
            y: windowBottomLeftY,
            width: windowFrame.width,
            height: windowFrame.height
        )
        
        // 查找与窗口重叠最多的屏幕
        var maxIntersectionArea: CGFloat = 0
        var bestScale: Double = 2.0 // 默认值
        
        for screen in NSScreen.screens {
            let intersection = windowRect.intersection(screen.frame)
            let area = intersection.width * intersection.height
            
            if area > maxIntersectionArea {
                maxIntersectionArea = area
                bestScale = Double(screen.backingScaleFactor)
            }
        }
        
        return bestScale
    }
    

    
    /// 获取 SCWindow 对象
    func getSCWindow(for windowID: CGWindowID) async throws -> SCWindow {
        let content = try await getAvailableContent()
        
        guard let window = content.windows.first(where: { $0.windowID == windowID }) else {
            throw CaptureError.windowNotFound
        }
        
        return window
    }
}

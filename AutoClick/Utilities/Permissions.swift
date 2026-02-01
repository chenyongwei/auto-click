import Foundation
import AppKit

/// 权限管理工具
class PermissionManager {
    
    static let shared = PermissionManager()
    
    private init() {}
    
    // MARK: - Screen Recording
    
    /// 检查屏幕录制权限
    /// 注意：这个检查会触发系统权限请求对话框
    func checkScreenRecordingPermission() -> Bool {
        // macOS 没有直接的 API 来检查屏幕录制权限
        // 我们通过尝试捕获屏幕来判断
        let displayID = CGMainDisplayID()
        let image = CGDisplayCreateImage(displayID)
        return image != nil
    }
    
    /// 打开系统设置 - 屏幕录制
    func openScreenRecordingSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }
    
    // MARK: - Accessibility
    
    /// 检查辅助功能权限
    func checkAccessibilityPermission() -> Bool {
        return AXIsProcessTrusted()
    }
    
    /// 请求辅助功能权限（显示系统对话框）
    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
    
    /// 打开系统设置 - 辅助功能
    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
    
    // MARK: - Combined Check
    
    /// 检查所有必需权限
    func checkAllPermissions() -> (screenRecording: Bool, accessibility: Bool) {
        return (
            screenRecording: checkScreenRecordingPermission(),
            accessibility: checkAccessibilityPermission()
        )
    }
    
    /// 检查是否所有权限都已授予
    func hasAllPermissions() -> Bool {
        let status = checkAllPermissions()
        return status.screenRecording && status.accessibility
    }
}

/// 权限状态
struct PermissionStatus {
    var screenRecording: Bool
    var accessibility: Bool
    
    var allGranted: Bool {
        screenRecording && accessibility
    }
    
    static var unknown: PermissionStatus {
        PermissionStatus(screenRecording: false, accessibility: false)
    }
}

import Foundation
import CoreGraphics
import AppKit

/// 点击模拟服务 - 使用 CGEvent 模拟鼠标点击
class ClickService {
    
    enum ClickError: Error, LocalizedError {
        case eventCreationFailed
        case permissionDenied
        case invalidCoordinates
        
        var errorDescription: String? {
            switch self {
            case .eventCreationFailed:
                return "无法创建点击事件"
            case .permissionDenied:
                return "没有辅助功能权限，请在系统设置中授权"
            case .invalidCoordinates:
                return "无效的点击坐标"
            }
        }
    }
    
    // MARK: - Permission Check
    
    /// 检查是否有辅助功能权限
    func checkAccessibilityPermission() -> Bool {
        let trusted = AXIsProcessTrusted()
        return trusted
    }
    
    /// 请求辅助功能权限（打开系统设置）
    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
    
    // MARK: - Click Actions
    
    /// 在屏幕坐标处执行单击
    func click(at screenPoint: CGPoint) throws {
        guard checkAccessibilityPermission() else {
            throw ClickError.permissionDenied
        }
        
        // 创建鼠标按下事件
        guard let mouseDown = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: screenPoint,
            mouseButton: .left
        ) else {
            throw ClickError.eventCreationFailed
        }
        
        // 创建鼠标释放事件
        guard let mouseUp = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: screenPoint,
            mouseButton: .left
        ) else {
            throw ClickError.eventCreationFailed
        }
        
        // 发送事件
        mouseDown.post(tap: .cghidEventTap)
        mouseUp.post(tap: .cghidEventTap)
    }
    
    /// 将窗口内坐标转换为屏幕坐标并点击
    func click(at windowPoint: CGPoint, windowFrame: CGRect, windowScale: CGFloat = 2.0) throws {
        // 窗口坐标系：ScreenCaptureKit / CGWindow 返回的 frame origin 是左上角 (Quartz/Global 坐标系)
        // 屏幕坐标系：CGEvent 也使用左上角为原点
        
        // 1. 考虑 Retina 显示器的缩放，将图像内的点转换为 Point 单位
        let scaledX = windowPoint.x / windowScale
        let scaledY = windowPoint.y / windowScale
        
        // 2. 直接计算全局点击坐标
        // windowFrame.origin 已经是全局坐标系下的左上角
        let screenX = windowFrame.origin.x + scaledX
        let screenY = windowFrame.origin.y + scaledY
        
        let screenPoint = CGPoint(x: screenX, y: screenY)
        
        print("[ClickService] WindowFrame: \(windowFrame), Point: \(windowPoint) -> Screen: \(screenPoint)")
        
        try click(at: screenPoint)
    }
    
    /// 双击
    func doubleClick(at screenPoint: CGPoint) throws {
        guard checkAccessibilityPermission() else {
            throw ClickError.permissionDenied
        }
        
        // 第一次点击
        guard let mouseDown1 = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: screenPoint,
            mouseButton: .left
        ) else {
            throw ClickError.eventCreationFailed
        }
        
        guard let mouseUp1 = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: screenPoint,
            mouseButton: .left
        ) else {
            throw ClickError.eventCreationFailed
        }
        
        // 第二次点击
        guard let mouseDown2 = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseDown,
            mouseCursorPosition: screenPoint,
            mouseButton: .left
        ) else {
            throw ClickError.eventCreationFailed
        }
        mouseDown2.setIntegerValueField(.mouseEventClickState, value: 2)
        
        guard let mouseUp2 = CGEvent(
            mouseEventSource: nil,
            mouseType: .leftMouseUp,
            mouseCursorPosition: screenPoint,
            mouseButton: .left
        ) else {
            throw ClickError.eventCreationFailed
        }
        mouseUp2.setIntegerValueField(.mouseEventClickState, value: 2)
        
        // 发送事件
        mouseDown1.post(tap: .cghidEventTap)
        mouseUp1.post(tap: .cghidEventTap)
        mouseDown2.post(tap: .cghidEventTap)
        mouseUp2.post(tap: .cghidEventTap)
    }
    
    /// 移动鼠标到指定位置（不点击）
    func moveMouse(to screenPoint: CGPoint) throws {
        guard let moveEvent = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: screenPoint,
            mouseButton: .left
        ) else {
            throw ClickError.eventCreationFailed
        }
        
        moveEvent.post(tap: .cghidEventTap)
    }
}

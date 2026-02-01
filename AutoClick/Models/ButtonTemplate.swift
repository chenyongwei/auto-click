import Foundation
import AppKit

/// 按钮模板 - 用于匹配和点击的目标按钮
struct ButtonTemplate: Identifiable, Codable {
    let id: UUID
    var name: String
    var imageData: Data          // PNG 图像数据
    var isEnabled: Bool
    var matchThreshold: Float    // 匹配阈值 0.0-1.0，值越小匹配越严格
    var clickDelay: TimeInterval // 点击后延迟，避免重复点击
    
    init(id: UUID = UUID(), name: String, imageData: Data, isEnabled: Bool = true, matchThreshold: Float = 0.5, clickDelay: TimeInterval = 1.0) {
        self.id = id
        self.name = name
        self.imageData = imageData
        self.isEnabled = isEnabled
        self.matchThreshold = matchThreshold
        self.clickDelay = clickDelay
    }
    
    /// 从 Data 创建 NSImage
    var image: NSImage? {
        NSImage(data: imageData)
    }
    
    /// 从 Data 创建 CGImage
    var cgImage: CGImage? {
        guard let nsImage = image,
              let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }
        return cgImage
    }
}

extension ButtonTemplate {
    /// 创建测试用模板
    static func placeholder(name: String = "测试按钮") -> ButtonTemplate {
        ButtonTemplate(id: UUID(), name: name, imageData: Data(), isEnabled: true)
    }
}

import Foundation

/// 点击日志记录
struct ClickLog: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let templateName: String
    let appName: String
    let windowTitle: String
    let location: CGPoint
    let matchConfidence: Float
    
    init(match: MatchResult, appName: String, windowTitle: String) {
        self.id = UUID()
        self.timestamp = Date()
        self.templateName = match.template.name
        self.appName = appName
        self.windowTitle = windowTitle
        self.location = match.location
        self.matchConfidence = match.confidence
    }
}

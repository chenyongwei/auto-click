// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AutoClick",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "AutoClick", targets: ["AutoClick"])
    ],
    targets: [
        .executableTarget(
            name: "AutoClick",
            path: "AutoClick",
            exclude: ["Info.plist", "AutoClick.entitlements"],
            sources: [
                "AutoClickApp.swift",
                "Models/ButtonTemplate.swift",
                "Models/MonitoringState.swift",
                "Models/ClickLog.swift",
                "Services/ScreenCaptureService.swift",
                "Services/ImageMatchingService.swift",
                "Services/ClickService.swift",
                "Services/MonitoringEngine.swift",
                "Services/HotkeyService.swift",
                "Views/MenuBarView.swift",
                "Views/MainWindow.swift",
                "Views/AppSelectorView.swift",
                "Views/TemplateListView.swift",
                "Views/TemplateCaptureView.swift",
                "Views/LogView.swift",
                "Utilities/Permissions.swift"
            ],
            linkerSettings: [
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("Vision"),
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("Carbon")
            ]
        )
    ]
)

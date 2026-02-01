import ScreenCaptureKit
import Cocoa

@main
struct DebugCoordinates {
    static func main() async {
        print("--- Screen Info ---")
        for (i, screen) in NSScreen.screens.enumerated() {
            print("Screen \(i): Frame=\(screen.frame), VisibleFrame=\(screen.visibleFrame)")
        }
        
        print("\n--- Window Info (SCShareableContent) ---")
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            for window in content.windows.prefix(5) {
                print("Window '\(window.title ?? "nil")': Frame=\(window.frame)")
            }
        } catch {
            print("Error: \(error)")
        }
    }
}

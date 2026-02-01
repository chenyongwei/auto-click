import SwiftUI
import ScreenCaptureKit

/// 应用选择视图 - 支持多窗口选择
struct AppSelectorView: View {
    @EnvironmentObject var state: MonitoringState
    
    @State private var runningApps: [TargetApp] = []
    @State private var availableWindows: [SCWindow] = []
    @State private var isLoadingWindows = false
    
    private let captureService = ScreenCaptureService()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 应用选择
            appPicker
            
            // 窗口选择
            if state.selectedApp != nil {
                Toggle("监控所有窗口 (自动发现)", isOn: $state.monitorAllAppWindows)
                    .toggleStyle(.checkbox)
                    .padding(.vertical, 4)
                
                if !state.monitorAllAppWindows {
                    windowList
                } else {
                    Text("将自动监控该应用的所有可用窗口")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.leading, 20)
                }
            }
        }
        .onAppear {
            refreshApps()
        }
    }
    
    // MARK: - App Picker
    
    private var appPicker: some View {
        HStack {
            Picker("应用", selection: Binding(
                get: { state.selectedApp },
                set: { newApp in
                    state.selectedApp = newApp
                    state.selectedWindow = nil
                    state.monitoringWindows.removeAll() // 切换应用时清空监控列表
                    if newApp != nil {
                        Task { await loadWindows() }
                    }
                }
            )) {
                Text("选择应用...")
                    .tag(nil as TargetApp?)
                
                ForEach(runningApps) { app in
                    HStack {
                        if let icon = app.icon {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 16, height: 16)
                        }
                        Text(app.name)
                    }
                    .tag(app as TargetApp?)
                }
            }
            .labelsHidden()
            
            Button(action: refreshApps) {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("刷新应用列表")
        }
    }
    
    // MARK: - Window List (Multi-Select)
    
    private var windowList: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("选择要监控的窗口:")
                .font(.caption)
                .foregroundColor(.secondary)
            
            if isLoadingWindows {
                HStack {
                    ProgressView()
                        .controlSize(.small)
                    Text("加载窗口...")
                        .foregroundColor(.secondary)
                }
            } else if availableWindows.isEmpty {
                Text("该应用没有可用窗口")
                    .foregroundColor(.secondary)
                    .font(.caption)
            } else {
                List {
                    ForEach(availableWindows, id: \.windowID) { window in
                        let target = captureService.convertToTargetWindow(window, app: state.selectedApp!)
                        WindowRow(window: target)
                    }
                }
                .frame(maxHeight: 200)
                .border(Color.gray.opacity(0.2))
            }
        }
    }
    
    // MARK: - Actions
    
    private func refreshApps() {
        runningApps = captureService.getRunningApps()
    }
    
    private func loadWindows() async {
        guard let app = state.selectedApp else { return }
        
        isLoadingWindows = true
        defer { isLoadingWindows = false }
        
        do {
            let windows = try await captureService.getWindows(for: app)
            await MainActor.run {
                availableWindows = windows.filter { $0.frame.width > 100 && $0.frame.height > 100 }
                
                // 默认选中第一个
                if let first = availableWindows.first {
                    let target = captureService.convertToTargetWindow(first, app: app)
                    state.selectedWindow = target
                    state.monitoringWindows.insert(target)
                }
            }
        } catch {
            print("加载窗口失败: \(error)")
            await MainActor.run {
                availableWindows = []
            }
        }
    }
}

struct WindowRow: View {
    let window: TargetWindow
    @EnvironmentObject var state: MonitoringState
    
    var isSelected: Bool {
        state.monitoringWindows.contains(window)
    }
    
    var isPrimary: Bool {
        state.selectedWindow == window
    }
    
    var body: some View {
        HStack {
            // 复选框 - 是否监控
            // 简化 Binding 避免编译器错误
            Button(action: {
                state.toggleWindowMonitoring(window)
            }) {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .foregroundColor(isSelected ? .blue : .secondary)
            }
            .buttonStyle(.borderless)
            
            // 窗口标题
            Text(window.title)
                .lineLimit(1)
                .foregroundColor(isSelected ? .primary : .secondary)
            
            Spacer()
            
            // 设为主窗口按钮 (用于截图)
            if isSelected {
                if isPrimary {
                    Image(systemName: "camera.fill")
                        .foregroundColor(.blue)
                        .help("当前用于截图的窗口")
                } else {
                    Button(action: { state.selectedWindow = window }) {
                        Image(systemName: "camera")
                            .foregroundColor(.gray)
                    }
                    .buttonStyle(.borderless)
                    .help("设为截图目标窗口")
                }
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .onTapGesture {
            state.toggleWindowMonitoring(window)
        }
    }
}

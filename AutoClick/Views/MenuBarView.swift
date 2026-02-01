import SwiftUI

/// 用于打开设置窗口的通知
extension Notification.Name {
    static let openSettings = Notification.Name("openSettings")
}

/// 菜单栏视图 - 下拉菜单内容
struct MenuBarView: View {
    @EnvironmentObject var state: MonitoringState
    @EnvironmentObject var engine: MonitoringEngine
    
    var body: some View {
        VStack(spacing: 0) {
            // 状态显示
            statusSection
            
            Divider()
                .padding(.vertical, 4)
            
            // 控制按钮
            controlSection
            
            Divider()
                .padding(.vertical, 4)
            
            // 统计信息
            statsSection
            
            Divider()
                .padding(.vertical, 4)
            
            // 底部按钮
            bottomSection
        }
        .padding(8)
        .frame(width: 280)
    }
    
    // MARK: - Status Section
    
    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(state.status.rawValue)
                    .font(.headline)
                Spacer()
            }
            
            if let app = state.selectedApp {
                HStack {
                    if let icon = app.icon {
                        Image(nsImage: icon)
                            .resizable()
                            .frame(width: 16, height: 16)
                    }
                    Text(app.name)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                
                // 显示监控的窗口数量
                if !state.monitoringWindows.isEmpty {
                    Text("监控 \(state.monitoringWindows.count) 个窗口")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("未选择目标应用")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            if let error = state.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }
    
    private var statusColor: Color {
        switch state.status {
        case .idle:
            return .gray
        case .monitoring:
            return .green
        case .paused:
            return .yellow
        case .error:
            return .red
        }
    }
    
    // MARK: - Control Section
    
    private var controlSection: some View {
        VStack(spacing: 8) {
            Button(action: toggleMonitoring) {
                HStack {
                    Image(systemName: engine.isMonitoring ? "stop.fill" : "play.fill")
                    Text(engine.isMonitoring ? "停止监控" : "开始监控")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(engine.isMonitoring ? .red : .green)
            .disabled(
                (state.monitoringWindows.isEmpty && !state.monitorAllAppWindows) ||
                state.templates.isEmpty ||
                (state.monitorAllAppWindows && state.selectedApp == nil)
            )
            
            if state.monitoringWindows.isEmpty && !state.monitorAllAppWindows {
                Text("请先选择要监控的窗口")
                    .font(.caption)
                    .foregroundColor(.orange)
            } else if state.templates.isEmpty {
                Text("请先添加按钮模板")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
    }
    
    // MARK: - Stats Section
    
    private var statsSection: some View {
        HStack {
            VStack {
                Text("\(state.matchCount)")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("匹配次数")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            
            Divider()
                .frame(height: 40)
            
            VStack {
                Text("\(state.clickCount)")
                    .font(.title2)
                    .fontWeight(.bold)
                Text("点击次数")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
        }
    }
    
    // MARK: - Bottom Section
    
    private var bottomSection: some View {
        VStack(spacing: 8) {
            Button(action: openSettings) {
                HStack {
                    Image(systemName: "gear")
                    Text("打开设置")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            
            Button(action: { NSApplication.shared.terminate(nil) }) {
                HStack {
                    Image(systemName: "power")
                    Text("退出 AutoClick")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }
    
    // MARK: - Actions
    
    private func openSettings() {
        NotificationCenter.default.post(name: .openSettings, object: nil)
    }
    
    private func toggleMonitoring() {
        // 验证
        if !state.monitorAllAppWindows && state.monitoringWindows.isEmpty { return }
        if state.monitorAllAppWindows && state.selectedApp == nil { return }
        
        if engine.isMonitoring {
            engine.stopMonitoring()
            state.status = .idle
        } else {
            state.status = .monitoring
            engine.startMonitoring(
                app: state.selectedApp,
                monitorAllWindows: state.monitorAllAppWindows,
                windows: state.monitoringWindows,
                templates: state.templates,
                scanInterval: state.config.scanInterval,
                onMatch: { result in
                    state.recordMatch(result)
                },
                onClick: { log in
                    state.recordClick(log: log)
                }
            )
        }
    }
}

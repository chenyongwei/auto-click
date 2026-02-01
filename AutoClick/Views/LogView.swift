import SwiftUI

struct LogView: View {
    @EnvironmentObject var state: MonitoringState
    
    var body: some View {
        VStack {
            if state.clickLogs.isEmpty {
                ContentUnavailableView(
                    "暂无点击记录",
                    systemImage: "clock",
                    description: Text("开始监控后，点击记录将显示在这里")
                )
            } else {
                List {
                    ForEach(state.clickLogs) { log in
                        LogRow(log: log)
                    }
                }
                .listStyle(.inset)
                
                HStack {
                    Text("共 \(state.clickLogs.count) 条记录")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button("清除日志") {
                        state.clickLogs.removeAll()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding()
            }
        }
    }
}

struct LogRow: View {
    let log: ClickLog
    
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(log.templateName)
                    .font(.headline)
                
                Text("\(log.appName) - \(log.windowTitle)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(log.timestamp, style: .time)
                    .font(.subheadline)
                    .monospacedDigit()
                
                Text(String(format: "置信度: %.2f", log.matchConfidence))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

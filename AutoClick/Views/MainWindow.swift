import SwiftUI
import ScreenCaptureKit

/// 主设置窗口
struct MainWindow: View {
    @EnvironmentObject var state: MonitoringState
    @EnvironmentObject var engine: MonitoringEngine
    
    @State private var showingTemplateCapture = false
    @State private var permissionStatus: (screenCapture: Bool, accessibility: Bool) = (false, false)
    @State private var selection: SidebarItem? = .settings
    @State private var importingError: String?
    @State private var showingImporter = false
    @State private var showingExporter = false
    
    enum SidebarItem: Hashable {
        case settings
        case logs
    }
    
    var body: some View {
        NavigationSplitView {
            // 左侧边栏
            sidebarView
        } detail: {
            // 右侧详情
            switch selection {
            case .settings:
                settingsDetailView
            case .logs:
                LogView()
            case .none:
                Text("请选择")
            }
        }
        .frame(minWidth: 800, minHeight: 600)
        .task {
            await checkPermissions()
        }
        .sheet(isPresented: $showingTemplateCapture) {
            TemplateCaptureView()
        }
        .fileImporter(
            isPresented: $showingImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            handleImport(result)
        }
        .fileExporter(
            isPresented: $showingExporter,
            document: TemplatesDocument(templates: state.templates),
            contentType: .json,
            defaultFilename: "AutoClick_Templates"
        ) { result in
            if case .failure(let error) = result {
                importingError = error.localizedDescription
            }
        }
        // 错误提示
        .alert("错误", isPresented: Binding(
            get: { importingError != nil },
            set: { if !$0 { importingError = nil } }
        )) {
            Button("确定", role: .cancel) { }
        } message: {
            if let error = importingError {
                Text(error)
            }
        }
    }
    
    // MARK: - Sidebar
    
    private var sidebarView: some View {
        List(selection: $selection) {
            // 权限状态
            Section("系统权限") {
                permissionRow(
                    title: "屏幕录制",
                    isGranted: permissionStatus.screenCapture,
                    action: {
                        Task { await checkPermissions() }
                    }
                )
                
                permissionRow(
                    title: "辅助功能",
                    isGranted: permissionStatus.accessibility,
                    action: {
                        engine.requestAccessibilityPermission()
                    }
                )
            }
            
            Section("功能") {
                NavigationLink(value: SidebarItem.settings) {
                    Label("设置与监控", systemImage: "gear")
                }
                
                NavigationLink(value: SidebarItem.logs) {
                    Label("点击日志", systemImage: "list.bullet")
                }
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 250)
    }
    
    // MARK: - Settings View
    
    private var settingsDetailView: some View {
        Form {
            Section("目标应用") {
                AppSelectorView()
            }
            
            Section("按钮模板 (\(state.templates.count))") {
                TemplateListView()
                
                HStack {
                    Button(action: { showingTemplateCapture = true }) {
                        Label("添加模板", systemImage: "plus.circle")
                    }
                    .disabled(state.selectedWindow == nil)
                    
                    Spacer()
                    
                    Button("导入") {
                        showingImporter = true
                    }
                    
                    Button("导出") {
                        showingExporter = true
                    }
                    .disabled(state.templates.isEmpty)
                }
            }
            
            Section("监控设置") {
                configView
                
                LabeledContent("全局快捷键") {
                    Text("Cmd + Ctrl + S")
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            
            if let window = state.selectedWindow {
                 Section("预览 - \(window.title)") {
                    PreviewView(windowID: window.id)
                        .frame(height: 200)
                }
            }
        }
        .padding()
    }
    
    // MARK: - Permission Row
    
    private func permissionRow(title: String, isGranted: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: isGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(isGranted ? .green : .red)
            Text(title)
            Spacer()
            if !isGranted {
                Button("授权") {
                    action()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
    }
    
    // MARK: - Config View
    
    private var configView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("扫描间隔")
                Spacer()
                Text("\(Int(state.config.scanInterval * 1000)) ms")
                    .foregroundColor(.secondary)
            }
            Slider(value: $state.config.scanInterval, in: 0.05...1.0, step: 0.05)
            
            HStack {
                Text("点击冷却")
                Spacer()
                Text("\(String(format: "%.1f", state.config.clickCooldown)) s")
                    .foregroundColor(.secondary)
            }
            Slider(value: $state.config.clickCooldown, in: 0.5...5.0, step: 0.5)
        }
    }
    
    // MARK: - Actions
    
    private func checkPermissions() async {
        permissionStatus = await engine.checkPermissions()
    }
    
    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            if state.importTemplates(from: url) {
                // Success
            } else {
                importingError = "导入失败：文件格式错误"
            }
        case .failure(let error):
            importingError = error.localizedDescription
        }
    }
}

/// 模板导出文档
import UniformTypeIdentifiers

struct TemplatesDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    
    var templates: [ButtonTemplate]
    
    init(templates: [ButtonTemplate]) {
        self.templates = templates
    }
    
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let templates = try? JSONDecoder().decode([ButtonTemplate].self, from: data)
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.templates = templates
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try JSONEncoder().encode(templates)
        return FileWrapper(regularFileWithContents: data)
    }
}

/// 窗口预览视图
struct PreviewView: View {
    let windowID: CGWindowID
    @EnvironmentObject var engine: MonitoringEngine
    @State private var previewImage: NSImage?
    
    var body: some View {
        VStack {
            if let image = previewImage {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .border(Color.gray.opacity(0.3), width: 1)
            } else {
                ProgressView("加载预览...")
            }
            
            HStack {
                Button("刷新预览") {
                    Task { await refreshPreview() }
                }
                .buttonStyle(.bordered)
                
                if engine.isMonitoring {
                    Text("监控中...")
                        .foregroundColor(.green)
                }
            }
            .padding()
        }
        .task {
            await refreshPreview()
        }
        .onChange(of: windowID) { _, _ in
            Task { await refreshPreview() }
        }
    }
    
    private func refreshPreview() async {
        let captureService = ScreenCaptureService()
        do {
            let (cgImage, _) = try await captureService.captureWindow(windowID)
            previewImage = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        } catch {
            print("预览失败: \(error)")
        }
    }
}

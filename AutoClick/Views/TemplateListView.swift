import SwiftUI

/// 模板列表视图
struct TemplateListView: View {
    @EnvironmentObject var state: MonitoringState
    
    var body: some View {
        if state.templates.isEmpty {
            Text("暂无模板")
                .foregroundColor(.secondary)
                .font(.caption)
        } else {
            ForEach(state.templates) { template in
                TemplateRow(template: template)
            }
            .onDelete(perform: deleteTemplates)
        }
    }
    
    private func deleteTemplates(at offsets: IndexSet) {
        for index in offsets {
            state.removeTemplate(state.templates[index])
        }
    }
}

/// 单个模板行
struct TemplateRow: View {
    let template: ButtonTemplate
    @EnvironmentObject var state: MonitoringState
    @State private var isEditing = false
    
    var body: some View {
        HStack(spacing: 12) {
            // 缩略图
            if let image = template.image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 40, height: 40)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(4)
            } else {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Image(systemName: "photo")
                            .foregroundColor(.gray)
                    )
            }
            
            // 名称和信息
            VStack(alignment: .leading, spacing: 2) {
                Text(template.name)
                    .font(.subheadline)
                    .lineLimit(1)
                
                Text("阈值: \(String(format: "%.2f", template.matchThreshold))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // 启用开关
            Toggle("", isOn: Binding(
                get: { template.isEnabled },
                set: { newValue in
                    var updated = template
                    updated.isEnabled = newValue
                    state.updateTemplate(updated)
                }
            ))
            .toggleStyle(.switch)
            .labelsHidden()
            
            // 编辑按钮
            Button(action: { isEditing = true }) {
                Image(systemName: "pencil")
            }
            .buttonStyle(.borderless)
            
            // 删除按钮
            Button(action: { state.removeTemplate(template) }) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
        .sheet(isPresented: $isEditing) {
            TemplateEditView(template: template)
        }
    }
}

/// 模板编辑视图
struct TemplateEditView: View {
    let template: ButtonTemplate
    @EnvironmentObject var state: MonitoringState
    @Environment(\.dismiss) private var dismiss
    
    @State private var name: String = ""
    @State private var matchThreshold: Float = 0.1
    @State private var clickDelay: TimeInterval = 1.0
    
    var body: some View {
        VStack(spacing: 20) {
            Text("编辑模板")
                .font(.headline)
            
            // 预览图
            if let image = template.image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: 200, maxHeight: 200)
                    .border(Color.gray.opacity(0.3), width: 1)
            }
            
            Form {
                TextField("名称", text: $name)
                
                HStack {
                    Text("匹配阈值")
                    Slider(value: $matchThreshold, in: 0.01...1.0, step: 0.01)
                    Text(String(format: "%.2f", matchThreshold))
                        .frame(width: 40)
                }
                
                HStack {
                    Text("点击延迟")
                    Slider(value: $clickDelay, in: 0.5...10.0, step: 0.5)
                    Text(String(format: "%.1fs", clickDelay))
                        .frame(width: 40)
                }
            }
            .padding()
            
            HStack {
                Button("取消") {
                    dismiss()
                }
                .keyboardShortcut(.escape)
                
                Spacer()
                
                Button("保存") {
                    var updated = template
                    updated.name = name
                    updated.matchThreshold = matchThreshold
                    updated.clickDelay = clickDelay
                    state.updateTemplate(updated)
                    dismiss()
                }
                .keyboardShortcut(.return)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(width: 400, height: 400)
        .onAppear {
            name = template.name
            matchThreshold = template.matchThreshold
            clickDelay = template.clickDelay
        }
    }
}

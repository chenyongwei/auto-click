import SwiftUI
import ScreenCaptureKit

/// 模板截图捕获视图
struct TemplateCaptureView: View {
    @EnvironmentObject var state: MonitoringState
    @Environment(\.dismiss) private var dismiss
    
    @State private var capturedImage: NSImage?
    @State private var selectionRect: CGRect = .zero
    @State private var isSelecting = false
    @State private var startPoint: CGPoint = .zero
    @State private var templateName: String = "新按钮"
    @State private var matchThreshold: Float = 0.1
    @State private var captureError: String?
    @State private var isCapturing = false
    
    // 图像在 View 中的显示区域
    @State private var imageDisplayRect: CGRect = .zero
    
    private let captureService = ScreenCaptureService()
    
    var body: some View {
        VStack(spacing: 16) {
            Text("截取按钮模板")
                .font(.headline)
            
            Text("在下方图像中框选要点击的按钮区域")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // 图像显示和选择区域
            imageSelectionArea
            
            // 配置区域
            configArea
            
            // 错误信息
            if let error = captureError {
                Text(error)
                    .foregroundColor(.red)
                    .font(.caption)
            }
            
            // 按钮区域
            buttonArea
        }
        .padding()
        .frame(width: 700, height: 600)
        .task {
            await captureWindow()
        }
    }
    
    // MARK: - Image Selection Area
    
    private var imageSelectionArea: some View {
        GeometryReader { geometry in
            ZStack {
                // 背景
                Color.secondary.opacity(0.1)
                
                if isCapturing {
                    ProgressView("正在截取窗口...")
                } else if let image = capturedImage {
                    // 1. 显示图像
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        // 获取图像实际显示位置
                        .onAppear {
                            calculateImageRect(imageSize: image.size, containerSize: geometry.size)
                        }
                        .onChange(of: geometry.size) { _, newSize in
                            calculateImageRect(imageSize: image.size, containerSize: newSize)
                        }
                        .onChange(of: image) { _, newImage in
                               calculateImageRect(imageSize: newImage.size, containerSize: geometry.size)
                        }

                    // 2. 选择框层 (覆盖在整个区域)
                    SelectionLayer(
                        selectionRect: selectionRect, // 这是相对于 Image 的坐标
                        imageDisplayRect: imageDisplayRect, // 比如 (10, 10, 500, 300)
                        containerSize: geometry.size
                    )
                    .contentShape(Rectangle()) // 确保整个区域可点击
                    .gesture(
                        DragGesture(minimumDistance: 1)
                            .onChanged { value in
                                if !isSelecting {
                                    isSelecting = true
                                    // 记录起始点 (转换为相对于 Image 的坐标)
                                    startPoint = convertToImageCoordinates(value.startLocation)
                                }
                                
                                let currentPoint = convertToImageCoordinates(value.location)
                                
                                // 计算相对于 Image 的矩形
                                selectionRect = CGRect(
                                    x: min(startPoint.x, currentPoint.x),
                                    y: min(startPoint.y, currentPoint.y),
                                    width: abs(currentPoint.x - startPoint.x),
                                    height: abs(currentPoint.y - startPoint.y)
                                )
                            }
                            .onEnded { _ in
                                isSelecting = false
                            }
                    )
                } else {
                    ContentUnavailableView(
                        "无法截取窗口",
                        systemImage: "photo",
                        description: Text(captureError ?? "请选择一个有效的窗口")
                    )
                }
            }
        }
        .frame(maxHeight: 400)
        .cornerRadius(8)
        .clipped()
    }
    
    // MARK: - Logic
    
    /// 将 View 坐标转换为 Image 内部相对坐标
    private func convertToImageCoordinates(_ point: CGPoint) -> CGPoint {
        // point 是相对于 Container (GeometryReader) 的
        // 我们要减去 imageDisplayRect.origin
        // 并限制在 0...width 范围内
        
        let x = point.x - imageDisplayRect.origin.x
        let y = point.y - imageDisplayRect.origin.y
        
        return CGPoint(
            x: max(0, min(x, imageDisplayRect.width)),
            y: max(0, min(y, imageDisplayRect.height))
        )
    }
    
    private func calculateImageRect(imageSize: CGSize, containerSize: CGSize) {
        let widthRatio = containerSize.width / imageSize.width
        let heightRatio = containerSize.height / imageSize.height
        let scale = min(widthRatio, heightRatio)
        
        let displayedWidth = imageSize.width * scale
        let displayedHeight = imageSize.height * scale
        
        let offsetX = (containerSize.width - displayedWidth) / 2
        let offsetY = (containerSize.height - displayedHeight) / 2
        
        imageDisplayRect = CGRect(
            x: offsetX,
            y: offsetY,
            width: displayedWidth,
            height: displayedHeight
        )
    }
    
    // MARK: - Config Area
    
    private var configArea: some View {
        HStack(spacing: 20) {
            TextField("模板名称", text: $templateName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 150)
            
            HStack {
                Text("阈值:")
                Slider(value: $matchThreshold, in: 0.01...1.0, step: 0.01)
                    .frame(width: 100)
                Text(String(format: "%.2f", matchThreshold))
                    .frame(width: 35)
            }
            
            if selectionRect.width > 5 && selectionRect.height > 5 {
                Text("选区已就绪")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
    }
    
    // MARK: - Button Area
    
    private var buttonArea: some View {
        HStack {
            Button("重新截图") {
                Task { await captureWindow() }
            }
            .buttonStyle(.bordered)
            
            Button("取消") {
                dismiss()
            }
            .keyboardShortcut(.escape)
            
            Spacer()
            
            Button("保存模板") {
                saveTemplate()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.return)
            .disabled(capturedImage == nil || selectionRect.width < 5 || selectionRect.height < 5)
        }
    }
    
    // MARK: - Actions
    
    private func captureWindow() async {
        guard let window = state.selectedWindow else {
            captureError = "请先选择目标窗口"
            return
        }
        
        isCapturing = true
        captureError = nil
        selectionRect = .zero
        
        do {
            let (cgImage, _) = try await captureService.captureWindow(window.id)
            await MainActor.run {
                capturedImage = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
                isCapturing = false
            }
        } catch {
            await MainActor.run {
                captureError = "截图失败: \(error.localizedDescription)"
                isCapturing = false
            }
        }
    }
    
    private func saveTemplate() {
        guard let image = capturedImage,
              selectionRect.width > 5 && selectionRect.height > 5 else {
            return
        }
        
        guard let croppedImage = cropImage(image, from: selectionRect, displayRect: imageDisplayRect) else {
            captureError = "裁剪图像失败"
            return
        }
        
        // 转换为 PNG 数据
        guard let tiffData = croppedImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            captureError = "转换图像格式失败"
            return
        }
        
        // 创建模板
        let template = ButtonTemplate(
            name: templateName.isEmpty ? "按钮 \(state.templates.count + 1)" : templateName,
            imageData: pngData,
            matchThreshold: matchThreshold
        )
        
        state.addTemplate(template)
        dismiss()
    }
    
    private func cropImage(_ image: NSImage, from rect: CGRect, displayRect: CGRect) -> NSImage? {
        // rect 是相对于 Image 显示区域的 (0...displayRect.width)
        // 我们需要将其映射回原图像素坐标
        
        let scaleX = image.size.width / displayRect.width
        let scaleY = image.size.height / displayRect.height
        
        let cropX = rect.origin.x * scaleX
        let cropY = rect.origin.y * scaleY
        let cropW = rect.width * scaleX
        let cropH = rect.height * scaleY
        
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        
        let cropRect = CGRect(x: cropX, y: cropY, width: cropW, height: cropH)
        
        // 确保在边界内
        let imageRect = CGRect(origin: .zero, size: image.size)
        let finalRect = cropRect.intersection(imageRect)
        
        guard finalRect.width > 0 && finalRect.height > 0 else { return nil }
        
        guard let croppedCG = cgImage.cropping(to: finalRect) else { return nil }
        
        return NSImage(cgImage: croppedCG, size: NSSize(width: finalRect.width, height: finalRect.height))
    }
}

struct SelectionLayer: View {
    let selectionRect: CGRect // Relative to Image
    let imageDisplayRect: CGRect // Position of image in container
    let containerSize: CGSize
    
    var body: some View {
        ZStack {
            // 透明层捕获点击
            Color.white.opacity(0.001)
            
            // 绘制选区
            if selectionRect.width > 0 {
                Rectangle()
                    .stroke(Color.blue, lineWidth: 2)
                    .background(Color.blue.opacity(0.2))
                    .frame(width: selectionRect.width, height: selectionRect.height)
                    .position(
                        x: imageDisplayRect.minX + selectionRect.midX,
                        y: imageDisplayRect.minY + selectionRect.midY
                    )
            }
        }
    }
}

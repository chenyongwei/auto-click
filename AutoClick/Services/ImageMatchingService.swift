import Foundation
import Vision
import CoreGraphics
import AppKit

import Foundation
import CoreGraphics
import Accelerate

/// 图像匹配服务 - 使用像素级匹配 (MSE)
class ImageMatchingService {
    
    enum MatchError: Error, LocalizedError {
        case invalidTemplate
        case invalidSourceImage
        case dataAccessFailed
        
        var errorDescription: String? {
            switch self {
            case .invalidTemplate:
                return "无效的模板图像"
            case .invalidSourceImage:
                return "无效的源图像"
            case .dataAccessFailed:
                return "无法访问图像数据"
            }
        }
    }
    
    /// 匹配位置结果
    struct MatchLocation {
        let rect: CGRect           // 在原图中的矩形位置
        let center: CGPoint        // 中心点
        let score: Float           // 匹配分数 (0.0 = 完美匹配)
    }
    
    // MARK: - Pixel Matching
    
    /// 获取图像的像素数据 (RGBA8888)
    private func getPixelData(from image: CGImage) -> [UInt8]? {
        let width = image.width
        let height = image.height
        let bytesPerPixel = 4
        let bytesPerRow = width * bytesPerPixel
        let totalBytes = height * bytesPerRow
        
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        
        var pixelData = [UInt8](repeating: 0, count: totalBytes)
        
        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        return pixelData
    }
    
    /// 计算两个像素块的均方误差 (MSE)
    /// 返回值: 0.0 ~ 1.0 (归一化), 0.0 表示完全相同
    private func calculateMSE(
        sourcePixels: [UInt8],
        sourceWidth: Int,
        templatePixels: [UInt8],
        templateWidth: Int,
        templateHeight: Int,
        startX: Int,
        startY: Int,
        bytesPerPixel: Int = 4,
        earlyExitThreshold: Float = 1.0
    ) -> Float {
        var totalDiff: Float = 0
        let maxDiff: Float = 255.0 * 255.0 * 3.0 // 单个像素最大平方差 (R,G,B)
        let pixelCount = Float(templateWidth * templateHeight)
        
        // 遍历模板的每一行
        for y in 0..<templateHeight {
            let sourceRowStart = (startY + y) * sourceWidth * bytesPerPixel + (startX * bytesPerPixel)
            let templateRowStart = y * templateWidth * bytesPerPixel
            
            // 遍历行中的每个像素
            for x in 0..<templateWidth {
                let pixelOffset = x * bytesPerPixel
                
                let sIdx = sourceRowStart + pixelOffset
                let tIdx = templateRowStart + pixelOffset
                
                // 计算 RGB 差异 (忽略 Alpha)
                // 注意: 假设是 RGBA 或 BGRA，前3个字节是颜色
                // 简单起见，我们计算前3个通道的差异
                let rDiff = Float(sourcePixels[sIdx]) - Float(templatePixels[tIdx])
                let gDiff = Float(sourcePixels[sIdx+1]) - Float(templatePixels[tIdx+1])
                let bDiff = Float(sourcePixels[sIdx+2]) - Float(templatePixels[tIdx+2])
                
                totalDiff += (rDiff * rDiff + gDiff * gDiff + bDiff * bDiff)
            }
            
            // Early Exit: 如果当前累计误差已经超过阈值，提前返回
            // 将当前 totalDiff 转换为当前进度的 MSE 估算进行检查
            // 简单优化：如果 totalDiff / pixelCount 已经超过 threshold * maxDiff，则停止
            if (totalDiff / pixelCount) / maxDiff > earlyExitThreshold {
                 return 1.0 // 标记为不匹配
            }
        }
        
        // 归一化 MSE: (TotalDiff / PixelCount) / MaxPossibleDiffPerPixel
        return (totalDiff / pixelCount) / maxDiff
    }
    
    /// 在源图像中查找模板 (Pixel-Based)
    func findTemplate(
        _ template: CGImage,
        in source: CGImage,
        threshold: Float = 0.1, // 0.1 表示允许 10% 的平均颜色差异
        step: Int = 2 // 像素搜索步长，越小越精确但越慢
    ) throws -> MatchLocation? {
        
        let templateWidth = template.width
        let templateHeight = template.height
        let sourceWidth = source.width
        let sourceHeight = source.height
        
        print("[Pixel Matching] T: \(templateWidth)x\(templateHeight), S: \(sourceWidth)x\(sourceHeight), Thr: \(threshold)")
        
        guard templateWidth <= sourceWidth && templateHeight <= sourceHeight else {
            throw MatchError.invalidTemplate
        }
        
        // 1. 获取像素数据
        guard let sourcePixels = getPixelData(from: source),
              let templatePixels = getPixelData(from: template) else {
            throw MatchError.dataAccessFailed
        }
        
        var bestMatch: MatchLocation?
        var bestScore: Float = Float.infinity
        
        // 2. 滑动窗口搜索
        // 限制搜索范围，确保不做无用功
        let endY = sourceHeight - templateHeight
        let endX = sourceWidth - templateWidth
        
        var y = 0
        while y <= endY {
            var x = 0
            while x <= endX {
                
                // 计算当前位置的匹配度
                // 传入 bestScore 作为 earlyExitThreshold，加速搜索
                let score = calculateMSE(
                    sourcePixels: sourcePixels,
                    sourceWidth: sourceWidth,
                    templatePixels: templatePixels,
                    templateWidth: templateWidth,
                    templateHeight: templateHeight,
                    startX: x,
                    startY: y,
                    earlyExitThreshold: min(threshold, bestScore)
                )
                
                if score < bestScore && score <= threshold {
                    bestScore = score
                    bestMatch = MatchLocation(
                        rect: CGRect(x: x, y: y, width: templateWidth, height: templateHeight),
                        center: CGPoint(
                            x: CGFloat(x) + CGFloat(templateWidth) / 2,
                            y: CGFloat(y) + CGFloat(templateHeight) / 2
                        ),
                        score: score
                    )
                }
                
                x += step
            }
            y += step
        }
        
        if let match = bestMatch {
            print("[Pixel Matching] Found match! Score: \(match.score) at \(match.rect)")
        } else {
            print("[Pixel Matching] No match found. Best score: \(bestScore)")
        }
        
        return bestMatch
    }
    
    // MARK: - Multi-Template Matching Interface
    
    struct TemplateMatch {
        let template: ButtonTemplate
        let location: CGPoint
        let score: Float // 0.0 = perfect
        let timestamp: Date
    }
    
    /// 在源图像中查找多个模板
    func findTemplates(
        _ templates: [ButtonTemplate],
        in source: CGImage
    ) -> [TemplateMatch] {
        
        var results: [TemplateMatch] = []
        
        // 这是一个计算密集型操作，在此处应该尽量并行化，或者逐个处理
        // 为了简单起见，目前通过 loop 处理
        
        print("[findTemplates] Scanning \(templates.count) templates...")
        
        for template in templates where template.isEnabled {
            guard let templateImage = template.cgImage else { continue }
            
            do {
                // 使用模板自身的阈值，如果没有设置则默认 0.1
                // 注意：旧数据可能是 0.5 (for Vision)，对于像素匹配来说 0.1 比较合适
                // 我们在 logic 中做个映射或者宽容处理
                let threshold = template.matchThreshold
                
                if let match = try findTemplate(
                    templateImage,
                    in: source,
                    threshold: threshold,
                    step: 4 // 为了性能，默认步长设为 4，可以根据需要调整
                ) {
                    let result = TemplateMatch(
                        template: template,
                        location: match.center,
                        score: match.score,
                        timestamp: Date()
                    )
                    results.append(result)
                }
            } catch {
                print("Error matching template \(template.name): \(error.localizedDescription)")
            }
        }
        
        return results
    }
}

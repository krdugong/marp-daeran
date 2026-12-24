import Foundation
import CoreImage
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// usage: retouch <in> <out_full> <out_landscape> <cropTopY> <cropH>
let a = CommandLine.arguments
let inURL = URL(fileURLWithPath: a[1])
let outFull = URL(fileURLWithPath: a[2])
let outLand = URL(fileURLWithPath: a[3])
let cropTop = CGFloat(Double(a[4])!)
let cropH = CGFloat(Double(a[5])!)

guard var img = CIImage(contentsOf: inURL) else { fatalError("load") }
let ext = img.extent
let H = ext.height

// 위쪽 기준 좌표(x, y)를 받아 타원 영역만 부드럽게 바꾼다
func retouch(_ src: CIImage, cx: CGFloat, cyTop: CGFloat, rx: CGFloat, ry: CGFloat,
             inner: CGFloat, blur: Double, median: Bool) -> CIImage {
    var soft = src.clampedToExtent()
    if median {
        let m = CIFilter(name: "CIMedianFilter")!
        m.setValue(soft, forKey: kCIInputImageKey)
        soft = m.outputImage!
        let m2 = CIFilter(name: "CIMedianFilter")!
        m2.setValue(soft, forKey: kCIInputImageKey)
        soft = m2.outputImage!
    }
    if blur > 0 { soft = soft.applyingGaussianBlur(sigma: blur) }
    soft = soft.cropped(to: ext)
    let g = CIFilter(name: "CIRadialGradient")!
    g.setValue(CIVector(x: 0, y: 0), forKey: "inputCenter")
    g.setValue(ry * inner, forKey: "inputRadius0")
    g.setValue(ry, forKey: "inputRadius1")
    g.setValue(CIColor(red: 1, green: 1, blue: 1), forKey: "inputColor0")
    g.setValue(CIColor(red: 0, green: 0, blue: 0), forKey: "inputColor1")
    let mask = g.outputImage!
        .transformed(by: CGAffineTransform(scaleX: rx / ry, y: 1))
        .transformed(by: CGAffineTransform(translationX: cx, y: H - cyTop))
        .cropped(to: ext)
    return soft.applyingFilter("CIBlendWithMask", parameters: [
        kCIInputBackgroundImageKey: src, kCIInputMaskImageKey: mask])
}

// 1) 신부 오른쪽 턱 아래 깨진 윤곽
img = retouch(img, cx: Double(a[6])!, cyTop: Double(a[7])!, rx: Double(a[8])!, ry: Double(a[9])!, inner: 0.35, blur: 1.6, median: true)
// 2) 신부 왼쪽 옆구리 드레스 주름
img = retouch(img, cx: Double(a[10])!, cyTop: Double(a[11])!, rx: Double(a[12])!, ry: Double(a[13])!, inner: 0.45, blur: 5.0, median: false)

// 3) 전체 노이즈·압축 깨짐 줄이기
img = img.applyingFilter("CINoiseReduction", parameters: ["inputNoiseLevel": 0.012, "inputSharpness": 0.5])

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CIContext(options: [.workingColorSpace: cs])
try! ctx.writeJPEGRepresentation(of: img, to: outFull, colorSpace: cs,
    options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.95])

// 4) 가로로 자르기 (175:115) 후 인쇄용 크기로 키우고 선명하게
let crop = CGRect(x: 0, y: H - cropTop - cropH, width: ext.width, height: cropH)
var land = img.cropped(to: crop).transformed(by: CGAffineTransform(translationX: 0, y: -crop.minY))
let targetW: CGFloat = 2100
let scale = targetW / ext.width
land = land.applyingFilter("CILanczosScaleTransform", parameters: ["inputScale": scale, "inputAspectRatio": 1.0])
land = land.applyingFilter("CIUnsharpMask", parameters: ["inputRadius": 2.0, "inputIntensity": 0.45])
land = land.cropped(to: CGRect(x: 0, y: 0, width: floor(ext.width * scale), height: floor(cropH * scale)))
try! ctx.writeJPEGRepresentation(of: land, to: outLand, colorSpace: cs,
    options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.93])
print("ok", land.extent)

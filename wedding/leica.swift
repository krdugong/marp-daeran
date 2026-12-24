import Foundation
import CoreImage
// 라이카 모노크롬 느낌: 노란 필터 흑백 변환 + 섀도 내린 S커브 + 하이라이트 롤오프 + 로컬 대비 + 고운 그레인
let a = CommandLine.arguments
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let src = CIImage(contentsOf: URL(fileURLWithPath: a[1]))!
let ext = src.extent
// 1) 흑백 (노란 필터처럼 빨강·초록 비중을 높여 피부·드레스를 맑게)
var img = src.applyingFilter("CIColorMatrix", parameters: [
  "inputRVector": CIVector(x: 0.36, y: 0.52, z: 0.12, w: 0),
  "inputGVector": CIVector(x: 0.36, y: 0.52, z: 0.12, w: 0),
  "inputBVector": CIVector(x: 0.36, y: 0.52, z: 0.12, w: 0),
  "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1)])
// 2) 톤 커브: 어두운 쪽을 깊게, 밝은 쪽은 부드럽게 눌러 날아가지 않게
img = img.applyingFilter("CIToneCurve", parameters: [
  "inputPoint0": CIVector(x: 0.0, y: 0.0),
  "inputPoint1": CIVector(x: 0.2, y: 0.15),
  "inputPoint2": CIVector(x: 0.5, y: 0.5),
  "inputPoint3": CIVector(x: 0.8, y: 0.84),
  "inputPoint4": CIVector(x: 1.0, y: 0.97)])
// 3) 로컬 대비(마이크로 콘트라스트)
img = img.clampedToExtent().applyingFilter("CIUnsharpMask", parameters: ["inputRadius": 24.0, "inputIntensity": 0.22]).cropped(to: ext)
// 4) 필름 같은 고운 그레인
var noise = CIFilter(name: "CIRandomGenerator")!.outputImage!.cropped(to: ext)
noise = noise.applyingFilter("CIColorMatrix", parameters: [
  "inputRVector": CIVector(x: 0.09, y: 0, z: 0, w: 0),
  "inputGVector": CIVector(x: 0.09, y: 0, z: 0, w: 0),
  "inputBVector": CIVector(x: 0.09, y: 0, z: 0, w: 0),
  "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
  "inputBiasVector": CIVector(x: 0.465, y: 0.465, z: 0.465, w: 0)])
noise = noise.clampedToExtent().applyingGaussianBlur(sigma: 0.6).cropped(to: ext)
img = noise.applyingFilter("CISoftLightBlendMode", parameters: [kCIInputBackgroundImageKey: img]).cropped(to: ext)
try! CIContext(options: [.workingColorSpace: cs]).writeJPEGRepresentation(of: img, to: URL(fileURLWithPath: a[2]), colorSpace: cs,
  options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.93])

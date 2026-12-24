import Foundation
import CoreImage
import CoreGraphics

// 신부만 발끝 기준으로 세로를 살짝 줄인다: 머리가 내려온다.
// usage: taller <in> <out> <scale> <maskOut>
let a = CommandLine.arguments
let src = CIImage(contentsOf: URL(fileURLWithPath: a[1]))!
let ext = src.extent
let W = Int(ext.width), H = Int(ext.height)
let s = CGFloat(Double(a[3])!)
let anchorTop: CGFloat = 1640   // 신부 발끝 기준 y

// 1) 신랑 영역 마스크 (위쪽 기준 좌표로 다각형 → 흐리게)
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
ctx.setFillColor(gray: 0, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
ctx.setFillColor(gray: 1, alpha: 1)
func P(_ x: CGFloat, _ yTop: CGFloat) -> CGPoint { CGPoint(x: x, y: CGFloat(H) - yTop) }
let poly: [CGPoint] = [
  P(500, 0), P(688, 0), P(688, 900), P(670, 930), P(658, 965), P(642, 1010), P(626, 1060), P(612, 1120), P(590, 1280),
  P(672, 1300), P(672, 1700), P(470, 1700), P(470, 900), P(500, 700)
]
ctx.addLines(between: poly); ctx.closePath(); ctx.fillPath()
var mask = CIImage(cgImage: ctx.makeImage()!)
mask = mask.clampedToExtent().applyingGaussianBlur(sigma: 7).cropped(to: ext)
if a.count > 4 {
  try! CIContext().writeJPEGRepresentation(of: mask, to: URL(fileURLWithPath: a[4]), colorSpace: cs, options: [:])
}

// 2) 마스크 세기만큼 세로로 늘리기
let kernel = CIKernel(source: """
kernel vec4 stretch(sampler img, sampler m, float anchorY, float s) {
  vec2 d = destCoord();
  float w = sample(m, samplerTransform(m, d)).r;
  float k = 1.0 + (s - 1.0) * w;
  float sy = anchorY + (d.y - anchorY) / k;
  return sample(img, samplerTransform(img, vec2(d.x, sy)));
}
""")!
let anchorY = CGFloat(H) - anchorTop
let out = kernel.apply(extent: ext, roiCallback: { _, r in r.insetBy(dx: -10, dy: -200) },
                       arguments: [src.clampedToExtent(), mask, anchorY, s])!.cropped(to: ext)
try! CIContext(options: [.workingColorSpace: cs]).writeJPEGRepresentation(of: out, to: URL(fileURLWithPath: a[2]), colorSpace: cs,
  options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.95])
print("ok")

import Foundation
import CoreImage
import CoreGraphics

// 신랑만 허리(anchorTop) 기준으로 위아래로 늘린다: 머리는 위로, 다리는 아래로.
// usage: taller <in> <out> <scale> <maskOut>
let a = CommandLine.arguments
let src = CIImage(contentsOf: URL(fileURLWithPath: a[1]))!
let ext = src.extent
let W = Int(ext.width), H = Int(ext.height)
let s = CGFloat(Double(a[3])!)
let anchorTop: CGFloat = 1267   // 신랑 재킷 끝(허리) 위쪽 기준 y

// 1) 신랑 영역 마스크 (위쪽 기준 좌표로 다각형 → 흐리게)
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
ctx.setFillColor(gray: 0, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
ctx.setFillColor(gray: 1, alpha: 1)
func P(_ x: CGFloat, _ yTop: CGFloat) -> CGPoint { CGPoint(x: x, y: CGFloat(H) - yTop) }
let poly: [CGPoint] = [
  P(668, 0), P(950, 0),            // 머리 위 배경 (신부 머리 x≤625 제외)
  P(950, 1290),                    // 오른쪽 팔꿈치 바깥
  P(880, 1290), P(880, CGFloat(H)), // 오른쪽 다리 바깥
  P(705, CGFloat(H)), P(705, 1290), // 왼쪽 다리 바깥 (신부 드레스 x≤670 제외)
  P(640, 1275), P(640, 1120),       // 신랑 왼팔 (신부 허리 앞)
  P(668, 960)
]
ctx.addLines(between: poly); ctx.closePath(); ctx.fillPath()
var mask = CIImage(cgImage: ctx.makeImage()!)
mask = mask.clampedToExtent().applyingGaussianBlur(sigma: 10).cropped(to: ext)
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

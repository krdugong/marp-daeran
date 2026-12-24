import Foundation
import CoreImage
// usage: cropup <in> <out> <cropTopY> <cropH> <targetW>
let a = CommandLine.arguments
let img = CIImage(contentsOf: URL(fileURLWithPath: a[1]))!
let ext = img.extent, H = ext.height
let top = CGFloat(Double(a[3])!), ch = CGFloat(Double(a[4])!), tw = CGFloat(Double(a[5])!)
let crop = CGRect(x: 0, y: H - top - ch, width: ext.width, height: ch)
var land = img.cropped(to: crop).transformed(by: CGAffineTransform(translationX: 0, y: -crop.minY))
let sc = tw / ext.width
land = land.applyingFilter("CILanczosScaleTransform", parameters: ["inputScale": sc, "inputAspectRatio": 1.0])
land = land.applyingFilter("CIUnsharpMask", parameters: ["inputRadius": 2.0, "inputIntensity": 0.45])
land = land.cropped(to: CGRect(x: 0, y: 0, width: floor(ext.width * sc), height: floor(ch * sc)))
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
try! CIContext(options: [.workingColorSpace: cs]).writeJPEGRepresentation(of: land, to: URL(fileURLWithPath: a[2]), colorSpace: cs,
  options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.95])

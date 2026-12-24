import Foundation
import CoreImage
let a = CommandLine.arguments
let img = CIImage(contentsOf: URL(fileURLWithPath: a[1]))!
let out = img.applyingFilter("CIColorControls", parameters: ["inputSaturation": 0.0, "inputContrast": 0.97, "inputBrightness": 0.03]).cropped(to: img.extent)
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
try! CIContext().writeJPEGRepresentation(of: out, to: URL(fileURLWithPath: a[2]), colorSpace: cs, options: [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.93])

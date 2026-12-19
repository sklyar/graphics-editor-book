// Chapter 1 figures and checks.
// 1. A one-pixel line drawn by Core Graphics into a 16 × 8 bitmap, magnified with a pixel grid:
//    the platform picks the gray levels, not us (figure 1.2).
// 2. The gradient with a wrong row length (width - 1), for the "break bytesPerRow" exercise.
// Usage: tools/harness/run.sh ch01 tools/harness/ch01-cgline.swift <outdir>
import AppKit
import CoreGraphics
import ImageIO
import Raster
import UniformTypeIdentifiers

let out = URL(fileURLWithPath: CommandLine.arguments[1])
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func writePNG(_ image: CGImage, _ name: String) {
    let url = out.appendingPathComponent(name) as CFURL
    let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    precondition(CGImageDestinationFinalize(dest))
}

// 1. Line drawn by Core Graphics.
let w = 16, h = 8
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                    space: srgb, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
// Flip so that y goes down, like in our bitmap.
ctx.translateBy(x: 0, y: CGFloat(h))
ctx.scaleBy(x: 1, y: -1)
ctx.setStrokeColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
ctx.setLineWidth(1)
ctx.move(to: CGPoint(x: 1, y: 1.5))
ctx.addLine(to: CGPoint(x: 15, y: 6.5))
ctx.strokePath()
let small = ctx.makeImage()!
let data = ctx.data!.assumingMemoryBound(to: UInt8.self)
// Gray levels of the line itself, without the white background (the book quotes this count).
var levels = Set<UInt8>()
for i in 0..<(w * h) where data[i * 4] != 255 { levels.insert(data[i * 4]) }
print("gray levels in the line:", levels.count, "darkest:", levels.min()!)

// Magnify with a grid: each pixel becomes a cell of `cell` pixels.
let cell = 40
let bw = w * cell + 1, bh = h * cell + 1
let big = CGContext(data: nil, width: bw, height: bh, bitsPerComponent: 8, bytesPerRow: bw * 4,
                    space: srgb, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
big.interpolationQuality = .none
big.draw(small, in: CGRect(x: 0, y: 0, width: w * cell, height: h * cell).offsetBy(dx: 0, dy: 1))
big.setStrokeColor(CGColor(red: 0.6, green: 0.6, blue: 0.6, alpha: 1))
big.setLineWidth(1)
for i in 0...w { big.move(to: CGPoint(x: CGFloat(i * cell) + 0.5, y: 0)); big.addLine(to: CGPoint(x: CGFloat(i * cell) + 0.5, y: CGFloat(bh))) }
for j in 0...h { big.move(to: CGPoint(x: 0, y: CGFloat(j * cell) + 0.5)); big.addLine(to: CGPoint(x: CGFloat(bw), y: CGFloat(j * cell) + 0.5)) }
big.strokePath()
writePNG(big.makeImage()!, "cg-line.png")

// 2. Gradient with a wrong row length.
let gradient = makeGradient()
let bytes = gradient.rgba8()
let provider = CGDataProvider(data: Data(bytes) as CFData)!
let skewed = CGImage(width: gradient.width - 1, height: gradient.height, bitsPerComponent: 8,
                     bitsPerPixel: 32, bytesPerRow: (gradient.width - 1) * 4, space: srgb,
                     bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                     provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
writePNG(skewed, "skewed.png")
writePNG(gradient.makeCGImage()!, "gradient-check.png")

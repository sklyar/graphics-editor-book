// Prints the coverage bits of every pixel for a set of dabs: stamped in black on a clear bitmap,
// the alpha of a pixel is exactly its coverage.
let diameters: [Float] = [1, 2.5, 7, 12.25]
let hardnesses: [Float] = [0, 0.3, 0.8, 1]
var out = ""
for (di, d) in diameters.enumerated() { for (hi, h) in hardnesses.enumerated() { for i in 0..<5 { for j in 0..<5 {
    let center = Point(x: 8 + Double(i) * 0.23, y: 8 + Double(j) * 0.31)
    var bitmap = Bitmap(width: 16, height: 16, fill: .clear)
    bitmap.stamp(Brush(diameter: d, hardness: h), at: center, color: .black)
    var line = "\(di) \(hi) \(i) \(j)"
    for y in 0..<16 { for x in 0..<16 { line += " " + String(bitmap[x, y].a.bitPattern, radix: 16) } }
    out += line + "\n"
}}}}
print(out, terminator: "")

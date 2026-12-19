// Prints pixels of every line inside a 24x16 grid for both algorithms.
var out = ""
for y0 in 0..<16 { for x0 in 0..<24 { for y1 in 0..<16 { for x1 in 0..<24 {
    var a = Bitmap(width: 24, height: 16)
    a.drawLine(x0: x0, y0: y0, x1: x1, y1: y1, color: .black)
    var b = Bitmap(width: 24, height: 16)
    b.drawLineDDA(x0: x0, y0: y0, x1: x1, y1: y1, color: .black)
    var sa = "", sb = ""
    for y in 0..<16 { for x in 0..<24 { sa += a[x, y] == .black ? "1" : "0"; sb += b[x, y] == .black ? "1" : "0" } }
    out += "\(x0),\(y0),\(x1),\(y1) \(sa) \(sb)\n"
}}}}
print(out, terminator: "")

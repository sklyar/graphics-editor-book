//> content-view
import SwiftUI
import Raster

struct ContentView: View {
    private let image = makeGradient().makeCGImage()

    var body: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
        } else {
            Text("Не удалось создать изображение")
                .padding()
        }
    }
}
//< content-view

//> gradient
/// Рисует градиент: красный растёт слева направо, зелёный — сверху вниз.
func makeGradient() -> Bitmap {
    var bitmap = Bitmap(width: 512, height: 384)
    for y in 0..<bitmap.height {
        for x in 0..<bitmap.width {
            let r = Float(x) / Float(bitmap.width - 1)
            let g = Float(y) / Float(bitmap.height - 1)
            bitmap[x, y] = Color(r: r, g: g, b: 0.25)
        }
    }
    return bitmap
}
//< gradient

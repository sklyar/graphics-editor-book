import { pixelCoverage } from '../../../book/.vitepress/theme/lib/brush.mjs'
const bits = (v) => { const b = new DataView(new ArrayBuffer(4)); b.setFloat32(0, v); return b.getUint32(0).toString(16) }
const out = []
const ds = [1, 2.5, 7, 12.25], hs = [0, 0.3, 0.8, 1]
for (let di = 0; di < 4; di++) for (let hi = 0; hi < 4; hi++) for (let i = 0; i < 5; i++) for (let j = 0; j < 5; j++) {
  const d = ds[di], h = hs[hi], cx = 8 + i * 0.23, cy = 8 + j * 0.31
  let line = `${di} ${hi} ${i} ${j}`
  for (let y = 0; y < 16; y++) for (let x = 0; x < 16; x++) line += ' ' + bits(pixelCoverage(x, y, cx, cy, d, h))
  out.push(line)
}
process.stdout.write(out.join('\n') + '\n')

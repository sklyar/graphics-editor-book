import { ddaLine, bresenhamLine } from '../../../book/.vitepress/theme/lib/lines.mjs'
const W = 24, H = 16
const mask = (pts) => { const m = new Array(W * H).fill('0'); for (const [x, y] of pts) if (x >= 0 && x < W && y >= 0 && y < H) m[y * W + x] = '1'; return m.join('') }
let out = []
for (let y0 = 0; y0 < H; y0++) for (let x0 = 0; x0 < W; x0++) for (let y1 = 0; y1 < H; y1++) for (let x1 = 0; x1 < W; x1++)
  out.push(`${x0},${y0},${x1},${y1} ${mask(bresenhamLine(x0, y0, x1, y1))} ${mask(ddaLine(x0, y0, x1, y1))}`)
process.stdout.write(out.join('\n') + '\n')

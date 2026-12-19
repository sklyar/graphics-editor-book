// Line rasterization for the book's widgets. Must give exactly the same pixels as
// code/ch03/KraskaEngine/Sources/Raster/Line.swift (checked by tools/harness/ch03-lines-crosscheck/run.sh).

const f = Math.fround

// Swift `Float.rounded()`: to nearest, halves away from zero.
export function swiftRound(v) {
  const r = Math.sign(v) * Math.floor(Math.abs(v) + 0.5)
  return r === 0 ? 0 : r // no -0
}

// DDA with Float32 arithmetic, as in drawLineDDA.
export function ddaLine(x0, y0, x1, y1) {
  const steps = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))
  if (steps === 0) return [[x0, y0]]
  const stepX = f(f(x1 - x0) / f(steps))
  const stepY = f(f(y1 - y0) / f(steps))
  let x = f(x0)
  let y = f(y0)
  const pts = []
  for (let i = 0; i <= steps; i++) {
    pts.push([swiftRound(x), swiftRound(y)])
    x = f(x + stepX)
    y = f(y + stepY)
  }
  return pts
}

// Bresenham, as in drawLine. Also returns the steps: pixel, error before the decision, decision.
export function bresenhamSteps(x0, y0, x1, y1) {
  const dx = Math.abs(x1 - x0)
  const dy = Math.abs(y1 - y0)
  const stepX = x1 >= x0 ? 1 : -1
  const stepY = y1 >= y0 ? 1 : -1
  let x = x0
  let y = y0
  const steps = []
  if (dx >= dy) {
    let error = 2 * dy - dx
    for (let i = 0; i <= dx; i++) {
      const move = error > 0
      steps.push({ x, y, error, move, last: i === dx })
      if (move) {
        y += stepY
        error -= 2 * dx
      }
      error += 2 * dy
      x += stepX
    }
  } else {
    let error = 2 * dx - dy
    for (let i = 0; i <= dy; i++) {
      const move = error > 0
      steps.push({ x, y, error, move, last: i === dy })
      if (move) {
        x += stepX
        error -= 2 * dy
      }
      error += 2 * dx
      y += stepY
    }
  }
  return { steep: dy > dx, steps }
}

export function bresenhamLine(x0, y0, x1, y1) {
  return bresenhamSteps(x0, y0, x1, y1).steps.map((s) => [s.x, s.y])
}

// A 4-connected line: every step moves along x or along y, whichever keeps the pixel center closer
// to the ideal segment. Used only for the figure that compares 4- and 8-connectivity.
export function fourConnectedLine(x0, y0, x1, y1) {
  const dx = x1 - x0
  const dy = y1 - y0
  const sx = Math.sign(dx)
  const sy = Math.sign(dy)
  const dist = (x, y) => Math.abs(dy * (x - x0) - dx * (y - y0))
  let x = x0
  let y = y0
  const pts = [[x, y]]
  while (x !== x1 || y !== y1) {
    const canX = x !== x1
    const canY = y !== y1
    if (canX && (!canY || dist(x + sx, y) <= dist(x, y + sy))) x += sx
    else y += sy
    pts.push([x, y])
  }
  return pts
}

// One picture for the table: the score written by hand on the left, four brass name plates on the right.
const ctx = document.getElementById('c').getContext('2d')
const PAPER = 737, INK = '#23336e', arabic = !location.search.includes('latin')
const load = src => { const i = new Image(); i.src = src; i.onload = () => draw(1); return i }
const us = load('us.png'), them = load('them.png')

// Every digit as the strokes of a pen, in a box of 1 x 1 (y goes down).
const arc = (x, y, rx, ry, from, to, n = 14) => Array.from({ length: n + 1 }, (_, i) => { const a = (from + (to - from) * i / n) * Math.PI / 180; return [x + Math.cos(a) * rx, y + Math.sin(a) * ry] })
const AR = {
  0: [[[.44, .52], [.54, .50], [.56, .60], [.46, .62], [.44, .53], [.52, .56]]],
  1: [[[.42, .08], [.50, .34], [.54, .64], [.56, .96]]],
  2: [[[.22, .06], [.27, .22], [.38, .28], [.54, .24], [.64, .10]], [[.24, .10], [.36, .40], [.42, .68], [.45, .96]]],
  3: [[[.14, .06], [.18, .22], [.28, .27], [.40, .22], [.44, .08], [.48, .22], [.58, .27], [.70, .22], [.76, .06]], [[.16, .10], [.28, .40], [.35, .68], [.38, .96]]],
  4: [[[.68, .08], [.44, .16], [.34, .28], [.48, .42], [.60, .46], [.36, .56], [.28, .74], [.42, .90], [.72, .92]]],
  5: [arc(.5, .56, .25, .34, -100, 268, 20)],
  6: [[[.24, .14], [.42, .20], [.62, .10], [.64, .40], [.66, .70], [.70, .96]]],
  7: [[[.18, .08], [.34, .44], [.48, .94], [.62, .46], [.80, .06]]],
  8: [[[.18, .94], [.36, .52], [.50, .08], [.64, .52], [.82, .94]]],
  9: [[...arc(.44, .28, .19, .18, 10, -330, 16), [.62, .40], [.66, .70], [.70, .96]]],
}
const LA = {
  0: [arc(.5, .5, .24, .42, -80, 285, 20)], 1: [[[.36, .24], [.54, .08], [.53, .50], [.52, .94]]],
  2: [[...arc(.48, .30, .24, .22, -160, 30, 10), [.44, .70], [.24, .92], [.78, .90]]],
  3: [[...arc(.46, .28, .24, .20, -150, 85, 10), ...arc(.46, .70, .27, .22, -80, 150, 12)]],
  4: [[[.60, .08], [.22, .64], [.82, .62]], [[.62, .38], [.60, .96]]],
  5: [[[.74, .08], [.34, .10], [.30, .44], ...arc(.48, .66, .27, .25, -110, 150, 12)]],
  6: [[[.66, .08], [.38, .38], ...arc(.50, .68, .24, .24, 190, -170, 16)]],
  7: [[[.22, .10], [.78, .08], [.54, .48], [.44, .94]]],
  8: [[...arc(.5, .28, .20, .19, -60, -330, 12), ...arc(.5, .70, .25, .23, -110, 250, 16)]],
  9: [[...arc(.48, .30, .22, .21, 0, -350, 14), [.70, .60], [.58, .94]]],
}
const seeded = n => () => (n = (n * 16807 + 11) % 2147483647) / 2147483647

// Soft line through the points, up to `part` (0..1) of its length.
function pen(points, part) {
  const line = []
  for (let i = 0; i < points.length - 1; i++) {
    const a = points[Math.max(0, i - 1)], b = points[i], c = points[i + 1], d = points[Math.min(points.length - 1, i + 2)]
    for (let k = 0; k < 6; k++) { const t = k / 6; line.push([0, 1].map(q => .5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t * t * t))) }
  }
  line.push(points[points.length - 1])
  const until = Math.max(2, Math.ceil(line.length * part))
  ctx.beginPath()
  line.slice(0, until).forEach(([x, y], i) => i ? ctx.lineTo(x, y) : ctx.moveTo(x, y))
  ctx.stroke()
}
function number(value, x, y, size, part, seed) {
  const text = String(value), set = arabic ? AR : LA, random = seeded(seed * 97 + value * 13 + 5), wide = size * .62
  const strokes = []
  ;[...text].forEach((digit, i) => {
    const left = x - text.length * wide / 2 + i * wide + (random() - .5) * 3, top = y - size / 2 + (random() - .5) * 4, lean = (random() - .5) * .10
    for (const s of set[digit]) strokes.push(s.map(([a, b]) => [left + (a + (b - .5) * lean) * size * .74 + (random() - .5) * 1.5, top + b * size + (random() - .5) * 1.5]))
  })
  strokes.forEach((s, i) => { const p = Math.min(1, Math.max(0, part * strokes.length - i)); if (p > 0) pen(s, p) })
}
const rowY = n => 276 + 55 * n

let now = { rows: [], total: [0, 0], plates: [], hint: '' }
function draw(part) {
  ctx.setTransform(1, 0, 0, 1, 0, 0)
  ctx.fillStyle = '#f5efdf'
  ctx.fillRect(0, 0, 1024, 1024)
  ctx.strokeStyle = 'rgba(70, 110, 170, .20)'
  ctx.lineWidth = 1.5
  for (let y = 249; y < 920; y += 55) { ctx.beginPath(); ctx.moveTo(26, y + 55); ctx.lineTo(PAPER - 26, y + 55); ctx.stroke() }
  ctx.strokeStyle = ctx.fillStyle = INK
  ctx.lineCap = ctx.lineJoin = 'round'
  ctx.lineWidth = 5
  pen([[60, 246], [220, 240], [430, 249], [676, 241]], 1)
  pen([[368, 92], [371, 380], [366, 640], [369, 930]], 1)
  if (us.width) ctx.drawImage(us, 535 - 182, 40, 364, 210)
  if (them.width) ctx.drawImage(them, 201 - 182, 26, 364, 210)

  const rows = now.rows.slice(-10), first = now.rows.length - rows.length
  rows.forEach((row, i) => {
    const fresh = i === rows.length - 1 ? part : 1
    ctx.lineWidth = 5.5
    number(row[0], 535, rowY(i + 1) - 4, 43, Math.min(1, fresh * 2.4), first + i + 1)
    number(row[1], 201, rowY(i + 1) - 4, 43, Math.min(1, Math.max(0, fresh * 2.4 - 1)), first + i + 40)
  })
  if (rows.length) {
    const y = rowY(rows.length) + 30, p = Math.max(0, part * 2.4 - 1.9)
    ctx.lineWidth = 5
    if (p > 0) pen([[70, y + 3], [300, y - 2], [660, y + 2]], Math.min(1, p * 4))
    ctx.lineWidth = 7
    number(now.total[0], 535, y + 46, 62, Math.min(1, p * 2), now.rows.length + 80)
    number(now.total[1], 201, y + 46, 62, Math.min(1, p * 2), now.rows.length + 90)
  }
  ctx.fillStyle = 'rgba(40, 40, 50, .62)'
  ctx.textAlign = 'center'
  ctx.direction = 'rtl'
  ctx.font = '27px Tajawal'
  ctx.fillText(now.hint || '', PAPER / 2, 1000)
  ctx.font = '19px Tajawal'
  ctx.fillStyle = 'rgba(40, 40, 50, .38)'
  ctx.fillText('ILYAS', 54, 1000)

  // the plates are three times wider than their part of the picture
  for (let k = 0; k < 4; k++) {
    const one = now.plates[k] || { name: '', title: '' }
    ctx.setTransform(287 / 860, 0, 0, 1, PAPER, k * 256)
    const shine = ctx.createLinearGradient(0, 0, 860, 256)
    for (const [at, c] of [[0, '#a87a34'], [.22, '#e9c67c'], [.45, '#c4954a'], [.7, '#f0d391'], [1, '#a4762f']]) shine.addColorStop(at, c)
    ctx.fillStyle = shine
    ctx.fillRect(0, 0, 861, 256)
    ctx.strokeStyle = 'rgba(60, 36, 8, .55)'
    ctx.lineWidth = 6
    ctx.strokeRect(18, 18, 824, 220)
    let size = 112
    do { ctx.font = `${size}px Tajawal`; size -= 6 } while (size > 40 && ctx.measureText(one.name).width > 760)
    const y = one.title ? 132 : 164
    ctx.fillStyle = 'rgba(255, 240, 200, .55)'
    ctx.fillText(one.name, 430, y + 3)
    ctx.fillStyle = '#2a1a08'
    ctx.fillText(one.name, 430, y)
    if (one.title) { ctx.font = '62px Tajawal'; ctx.fillStyle = '#5b3a10'; ctx.fillText(one.title, 430, 212) }
  }
}
let run = 0
addEventListener('message', ({ data }) => {
  if (data.type !== 'all') return
  now = data
  const mine = ++run
  if (!data.animate) return draw(1)
  const start = performance.now()
  const step = () => {
    if (mine !== run) return
    const t = Math.min(1, (performance.now() - start) / 1950)
    draw(t)
    if (t < 1) requestAnimationFrame(step)
  }
  step()
})
document.fonts.load('30px Tajawal').then(() => draw(1))
draw(1)
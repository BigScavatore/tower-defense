"""Piccola libreria per comporre pixel art a 4 toni (k nero, d scuro, l chiaro, w bianco)
con primitive a pixel interi. Usata dagli script in tools/ che generano assets/pixelart/*.txt."""
import math


class Canvas:
    def __init__(self, w, h, bg='.'):
        self.w, self.h = w, h
        self.g = [[bg] * w for _ in range(h)]

    def copy(self):
        c = Canvas(self.w, self.h)
        c.g = [r[:] for r in self.g]
        return c

    def px(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.g[y][x] = c

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.g[y][x]
        return '.'

    # --- forme piene ---------------------------------------------------------------
    def ellipse(self, cx, cy, rx, ry, c, dither=None):
        for y in range(max(0, int(cy - ry - 1)), min(self.h, int(cy + ry + 2))):
            for x in range(max(0, int(cx - rx - 1)), min(self.w, int(cx + rx + 2))):
                if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1:
                    self._put(x, y, c, dither)

    def poly(self, pts, c, dither=None):
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
        n = len(pts)
        for y in range(max(0, int(min(ys)) - 1), min(self.h, int(max(ys)) + 2)):
            for x in range(max(0, int(min(xs)) - 1), min(self.w, int(max(xs)) + 2)):
                X, Y = x + .5, y + .5
                ins = False
                j = n - 1
                for i in range(n):
                    xi, yi = pts[i]; xj, yj = pts[j]
                    if (yi > Y) != (yj > Y) and X < (xj - xi) * (Y - yi) / (yj - yi) + xi:
                        ins = not ins
                    j = i
                if ins:
                    self._put(x, y, c, dither)

    def rect(self, x, y, w, h, c, dither=None):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                if 0 <= xx < self.w and 0 <= yy < self.h:
                    self._put(xx, yy, c, dither)

    def line(self, x0, y0, x1, y1, c, width=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            t = i / n
            x = x0 + (x1 - x0) * t; y = y0 + (y1 - y0) * t
            if width <= 1:
                self.px(x, y, c)
            else:
                r = width / 2
                for yy in range(int(y - r), int(y + r) + 1):
                    for xx in range(int(x - r), int(x + r) + 1):
                        if (xx + .5 - x) ** 2 + (yy + .5 - y) ** 2 <= r * r:
                            self.px(xx, yy, c)

    def path(self, pts, c, width=1):
        for a, b in zip(pts, pts[1:]):
            self.line(a[0], a[1], b[0], b[1], c, width)

    def _put(self, x, y, c, dither):
        # dither: secondo tono a scacchiera (mezzitoni da sala giochi)
        if dither and (x + y) % 2 == 1:
            self.g[y][x] = dither
        else:
            self.g[y][x] = c

    # --- rifiniture --------------------------------------------------------------------
    def outline(self, c='k'):
        """Contorno di 1 pixel attorno alla sagoma."""
        src = [r[:] for r in self.g]
        for y in range(self.h):
            for x in range(self.w):
                if src[y][x] != '.':
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < self.w and 0 <= yy < self.h and src[yy][xx] != '.':
                        self.g[y][x] = c
                        break

    def recolor(self, frm, to, region=None):
        for y in range(self.h):
            for x in range(self.w):
                if region and not region(x, y):
                    continue
                if self.g[y][x] == frm:
                    self.g[y][x] = to

    def stamp(self, rows, x0, y0, mirror=False):
        for j, r in enumerate(rows):
            r = r[::-1] if mirror else r
            for i, ch in enumerate(r):
                if ch != '.':
                    self.px(x0 + i, y0 + j, ch)

    def rows(self):
        return [''.join(r) for r in self.g]


def write(path, title, canvas, hurt=None, scale=1):
    """Scrive il disegno; se c'è una variante 'ferito', salva solo il riquadro che cambia."""
    out = ['; ' + title, '@scale %d' % scale] + canvas.rows()
    if hurt is not None:
        diff = [(x, y) for y in range(canvas.h) for x in range(canvas.w) if hurt.g[y][x] != canvas.g[y][x]]
        if diff:
            x0 = min(d[0] for d in diff); x1 = max(d[0] for d in diff)
            y0 = min(d[1] for d in diff); y1 = max(d[1] for d in diff)
            out.append('')
            out.append('@hurt %d %d' % (x0, y0))
            for y in range(y0, y1 + 1):
                out.append(''.join(hurt.g[y][x] if hurt.g[y][x] != canvas.g[y][x] else '.' for x in range(x0, x1 + 1)))
    with open(path, 'w') as f:
        f.write('\n'.join(out) + '\n')


# --- chiaroscuro a toni pieni (luce da in alto a sinistra) -------------------------------
def _tone(base, lit, x, y):
    chk = (x + y) % 2 == 0
    if base == 'l':
        if lit > 0.78: return 'w'
        if lit > 0.25: return 'l'
        if lit > -0.15: return 'l' if chk else 'd'
        return 'd'
    if base == 'w':
        if lit > 0.1: return 'w'
        if lit > -0.3: return 'w' if chk else 'l'
        return 'l'
    # base 'd'
    if lit > 0.8: return 'l'
    if lit > 0.45: return 'l' if chk else 'd'
    if lit > -0.25: return 'd'
    if lit > -0.55: return 'd' if chk else 'k'
    return 'k'


def sphere(c, cx, cy, rx, ry, base='l'):
    for y in range(max(0, int(cy - ry - 1)), min(c.h, int(cy + ry + 2))):
        for x in range(max(0, int(cx - rx - 1)), min(c.w, int(cx + rx + 2))):
            dx = (x + .5 - cx) / rx; dy = (y + .5 - cy) / ry
            d2 = dx * dx + dy * dy
            if d2 > 1:
                continue
            nz = (1 - d2) ** 0.5
            lit = -dx * 0.6 - dy * 0.7 + nz * 0.45 - 0.1
            c.g[y][x] = _tone(base, lit, x, y)


def cyl_v(c, x0, y0, w, h, base='l'):
    """Cilindro verticale (canne, tubi, ciminiere): chiaro a sinistra, scuro a destra."""
    for y in range(int(y0), int(y0 + h)):
        for x in range(int(x0), int(x0 + w)):
            t = (x + .5 - x0) / w
            lit = 0.9 - 2.2 * abs(t - 0.3) - (0.3 if t > 0.75 else 0)
            if 0 <= x < c.w and 0 <= y < c.h:
                c.g[y][x] = _tone(base, lit, x, y)


def box(c, x0, y0, w, h, base='l'):
    """Blocco con faccia superiore chiara e lato destro in ombra."""
    for y in range(int(y0), int(y0 + h)):
        for x in range(int(x0), int(x0 + w)):
            t = (x + .5 - x0) / w; s = (y + .5 - y0) / h
            lit = 0.6 - t * 0.9 - s * 0.5
            if 0 <= x < c.w and 0 <= y < c.h:
                c.g[y][x] = _tone(base, lit, x, y)


def rivets(c, pts):
    for x, y in pts:
        c.px(x, y, 'k'); c.px(x - 1, y - 1, 'w')

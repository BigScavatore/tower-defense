"""Compone il ritratto di Kira (64x64) con primitive a pixel interi e lo salva in
assets/pixelart/portrait_engineer.txt. Il file di testo resta la fonte modificabile a mano."""
import math
W = H = 64
g = [['d'] * W for _ in range(H)]

def px(x, y, c):
    if 0 <= x < W and 0 <= y < H:
        g[y][x] = c

def ellipse(cx, cy, rx, ry, c):
    for y in range(H):
        for x in range(W):
            if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 <= 1:
                g[y][x] = c

def poly(pts, c):
    n = len(pts)
    for y in range(H):
        for x in range(W):
            X, Y = x + .5, y + .5
            ins = False
            j = n - 1
            for i in range(n):
                xi, yi = pts[i]; xj, yj = pts[j]
                if (yi > Y) != (yj > Y) and X < (xj - xi) * (Y - yi) / (yj - yi) + xi:
                    ins = not ins
                j = i
            if ins:
                g[y][x] = c

def line(x0, y0, x1, y1, c):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n + 1):
        t = i / n
        px(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)

# sfondo: retino puntinato
for y in range(H):
    for x in range(W):
        if (x + y * 3) % 7 == 0 and (x * y) % 3 == 0:
            g[y][x] = 'k'
# capelli dietro: lunghi fin oltre le spalle
poly([(14, 14), (50, 14), (56, 40), (58, 64), (6, 64), (8, 40)], 'l')
# giacca da meccanica e sciarpa
poly([(4, 64), (10, 56), (24, 52), (40, 52), (54, 56), (60, 64)], 'k')
poly([(6, 64), (11, 57), (24, 54), (32, 60), (40, 54), (53, 57), (58, 64)], 'd')
poly([(22, 53), (32, 59), (42, 53), (40, 57), (32, 63), (24, 57)], 'w')
line(22, 53, 32, 59, 'k'); line(42, 53, 32, 59, 'k')
for x, y in ((13, 60), (51, 60)):
    px(x, y, 'l')
# collo
poly([(27, 44), (37, 44), (37, 53), (32, 56), (27, 53)], 'w')
line(28, 49, 36, 49, 'l')
# viso: guance tonde e mento piccolo
poly([(18, 22), (46, 22), (46, 33), (44, 40), (39, 46), (34, 50), (30, 50), (25, 46), (20, 40), (18, 33)], 'w')
# frangia a ciocche irregolari
poly([(15, 12), (49, 12), (50, 22), (47, 29), (45, 23), (42, 27), (39, 22), (35, 26), (32, 21),
      (29, 26), (25, 22), (22, 27), (19, 23), (17, 29), (14, 22)], 'l')
ellipse(32, 14, 19, 9, 'l')
# ciocche laterali che incorniciano il viso
poly([(14, 20), (19, 24), (19, 44), (17, 56), (13, 60), (12, 40)], 'l')
poly([(50, 20), (45, 24), (45, 44), (47, 56), (51, 60), (52, 40)], 'l')
# riflesso "anello d'angelo" e linee delle ciocche
for x in range(20, 45):
    if x % 5 != 0:
        px(x, 11 + (abs(x - 32) // 6), 'w')
for (a, b) in ((22, 27), (29, 26), (35, 26), (42, 27), (17, 29), (47, 29)):
    line(a, b, a + (1 if a < 32 else -1) * 2, 15, 'd')
line(15, 30, 15, 56, 'd'); line(49, 30, 49, 56, 'd')
# ciuffo ribelle (ahoge)
line(33, 6, 36, 2, 'l'); line(36, 2, 40, 1, 'l'); line(34, 6, 37, 3, 'l')
# fermaglio a forma di ingranaggio
ellipse(46.5, 19.5, 2.6, 2.6, 'w'); px(46, 19, 'k'); px(47, 19, 'k')
for d in ((-3, 0), (3, 0), (0, -3), (0, 3)):
    px(46 + d[0] + (1 if d[0] > 0 else 0), 19 + d[1] + (1 if d[1] > 0 else 0), 'w')

# Occhio destro disegnato a mano (12x12): ciglia folte che si allungano all'esterno,
# iride grande e scura con pupilla, luce riflessa in basso. Il sinistro è lo specchio.
EYE = [
    "....kkkkkk..",
    "..kkkkkkkkkk",
    ".kkkkkkkkkk.",
    "..kddddddk..",
    "..dkkkkkkd..",
    ".ddkkkkkkdd.",
    ".dddkkkkddd.",
    ".dddkkkkddd.",
    ".ddddkkdddd.",
    ".lddddddddl.",
    "..llllllll..",
    "...dddddd...",
    ".......ll...",
]


def eye(x0, y0, mirror):
    for j, row in enumerate(EYE):
        r = row[::-1] if mirror else row
        for i, c in enumerate(r):
            if c != '.':
                px(x0 + i, y0 + j, c)
    # riflessi: grande in alto a sinistra, piccolo in basso a destra (stessa luce per entrambi)
    for d in ((3, 4), (4, 4), (3, 5), (4, 5), (3, 6)):
        px(x0 + d[0], y0 + d[1], 'w')
    px(x0 + 8, y0 + 8, 'w')
    px(x0 + 7, y0 + 9, 'w')
    # sopracciglio sottile
    for i in range(5):
        px(x0 + 3 + i, y0 - 4 + (0 if 1 <= i <= 3 else 1), 'd')


eye(19, 29, True)
eye(33, 29, False)
# naso, bocca sorridente, guance arrossate
px(32, 41, 'l'); px(32, 42, 'l')
for x in (30, 31, 32, 33):
    px(x, 46, 'd')
px(29, 45, 'd'); px(34, 45, 'd')
for i in range(3):
    px(20 + i * 2, 44 - i, 'l'); px(40 + i * 2, 42 + i, 'l')
# cornice
for i in range(W):
    px(i, 0, 'k'); px(i, H - 1, 'k'); px(0, i, 'k'); px(W - 1, i, 'k')

with open('assets/pixelart/portrait_engineer.txt', 'w') as f:
    f.write('; Kira, ingegnera capo (64x64). Generato da tools/make_portrait.py, ritoccabile a mano.\n')
    f.write('\n'.join(''.join(r) for r in g) + '\n')

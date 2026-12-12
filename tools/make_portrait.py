"""Ritratto di Kira, ingegnera capo (128x128), stile anime da visual novel anni 2000.
Salva assets/pixelart/portrait_engineer.txt (ritoccabile a mano)."""
import os
from pixlib import Canvas, write

S = 128
c = Canvas(S, S, 'd')

# sfondo: retino a puntini e cerchio tecnico
for y in range(S):
    for x in range(S):
        if (x % 4 == 0 and y % 4 == 0) or ((x + 2) % 4 == 0 and (y + 2) % 4 == 0 and (x * y) % 3 == 0):
            c.g[y][x] = 'k'
for r, t in ((58, 'k'), (54, 'l')):
    for a in range(360):
        import math
        if t == 'l' and a % 6 > 2:
            continue
        c.px(64 + math.cos(math.radians(a)) * r, 58 + math.sin(math.radians(a)) * r, t)

# capelli dietro, lunghi oltre le spalle
c.poly([(28, 26), (100, 26), (112, 80), (118, 128), (10, 128), (16, 80)], 'l')
c.poly([(16, 80), (26, 70), (22, 128), (10, 128)], 'l', 'd')
c.poly([(112, 80), (102, 70), (106, 128), (118, 128)], 'l', 'd')

# giacca da meccanica con colletto alto, sciarpa chiara e stemma
c.poly([(6, 128), (20, 112), (48, 104), (80, 104), (108, 112), (122, 128)], 'k')
c.poly([(10, 128), (22, 114), (48, 107), (64, 120), (80, 107), (106, 114), (118, 128)], 'd')
c.poly([(44, 106), (64, 118), (84, 106), (80, 114), (64, 126), (48, 114)], 'w')
c.path([(44, 106), (64, 118), (84, 106)], 'k')
c.path([(52, 112), (64, 122), (76, 112)], 'l')
for x in (26, 102):
    c.ellipse(x, 120, 3, 3, 'l'); c.px(x, 120, 'k')
c.line(14, 124, 40, 112, 'l'); c.line(114, 124, 88, 112, 'l')

# collo con ombra sotto il mento
c.poly([(54, 86), (74, 86), (74, 106), (64, 112), (54, 106)], 'w')
c.poly([(54, 92), (74, 92), (74, 98), (54, 98)], 'l', 'w')

# viso ovale con mento piccolo
c.poly([(36, 44), (92, 44), (92, 66), (88, 80), (78, 92), (68, 100), (60, 100), (50, 92), (40, 80), (36, 66)], 'w')

# frangia a ciocche
c.ellipse(64, 30, 38, 20, 'l')
c.poly([(28, 24), (100, 24), (102, 44), (95, 58), (91, 46), (85, 54), (79, 44), (71, 52), (65, 42),
        (59, 52), (51, 44), (45, 54), (39, 46), (33, 58), (27, 44)], 'l')
# ciocche laterali che incorniciano il viso
c.poly([(28, 40), (38, 48), (38, 88), (34, 110), (26, 120), (24, 80)], 'l')
c.poly([(100, 40), (90, 48), (90, 88), (94, 110), (102, 120), (104, 80)], 'l')
# linee delle ciocche
for (x0, y0, x1, y1) in ((45, 54, 49, 30), (59, 52, 61, 28), (71, 52, 69, 28), (85, 54, 81, 30),
                         (33, 58, 37, 32), (95, 58, 91, 32), (30, 60, 30, 112), (98, 60, 98, 112),
                         (34, 70, 33, 104), (94, 70, 95, 104), (52, 30, 50, 40), (78, 30, 80, 40)):
    c.line(x0, y0, x1, y1, 'd')
# riflesso lucido sui capelli ("anello d'angelo")
for x in range(38, 92):
    dy = abs(x - 64) // 9
    if (x // 3) % 3 != 0:
        c.px(x, 20 + dy, 'w')
        if (x // 3) % 3 == 1:
            c.px(x, 21 + dy, 'w')
# ciuffo ribelle
c.path([(66, 12), (70, 4), (78, 1), (82, 4)], 'l', 2)
c.path([(68, 12), (72, 6), (78, 4)], 'd')
# fermaglio a ingranaggio
c.ellipse(92, 38, 5.5, 5.5, 'w')
for dx, dy in ((0, -7), (0, 7), (-7, 0), (7, 0), (-5, -5), (5, 5), (-5, 5), (5, -5)):
    c.rect(92 + dx - 1, 38 + dy - 1, 3, 3, 'w')
c.ellipse(92, 38, 2.2, 2.2, 'k')

# occhi: grandi, verticali, ciglia folte ad arco, iride sfumata a retino, tre riflessi
EYE = [
    ".......kkkkkkkk.........",
    ".....kkkkkkkkkkkkk......",
    "...kkkkkkkkkkkkkkkkkk...",
    "..kkkkkkkkkkkkkkkkkkkkk.",
    ".kkkk.kkdddddddkk..kkkkk",
    ".kk...kddddddddddk....kk",
    "......kdddddddddddk.....",
    ".....kdkkkkkkkkkkdk.....",
    ".....kdkkkkkkkkkkkdk....",
    ".....kddkkkkkkkkkkdk....",
    ".....kdddkkkkkkkkddk....",
    ".....kddddkkkkkkdddk....",
    ".....kddddkkkkkkdddk....",
    ".....kddddkkkkkkdddk....",
    ".....kdddddkkkkddddk....",
    ".....kdddddddddddddk....",
    ".....kldldldldldldlk....",
    "......kllllllllllllk....",
    "......klllllllllllk.....",
    ".......kkllllllkk.......",
    ".........kkkkkk.........",
    "........................",
    "..................dd....",
    "...........dddddd.......",
]
# retino nella metà bassa dell'iride
for i, row in enumerate(EYE):
    if 10 <= i <= 15:
        EYE[i] = ''.join(('l' if ch == 'd' and (j + i) % 2 == 0 else ch) for j, ch in enumerate(row))


def eye(x0, y0, mirror):
    c.stamp(EYE, x0, y0, mirror)
    ox = (lambda i: x0 + (len(EYE[0]) - 1 - i)) if mirror else (lambda i: x0 + i)
    # riflessi: grande in alto (verso la luce), medio a lato, piccolo in basso
    for dx in range(4):
        for dy in range(5):
            if not (dx in (0, 3) and dy in (0, 4)):
                c.px(x0 + 8 + dx, y0 + 7 + dy, 'w')
    c.rect(x0 + 15, y0 + 9, 2, 2, 'w')
    c.px(x0 + 14, y0 + 16, 'w'); c.px(x0 + 15, y0 + 16, 'w')
    # sopracciglio sottile, mezzo nascosto dalla frangia
    for i in range(10):
        c.px(ox(6 + i), y0 - 6 - (1 if 2 <= i <= 6 else 0), 'd')


eye(38, 58, False)
eye(66, 58, True)

# naso, bocca dolce, guance arrossate a tratteggio
c.line(64, 80, 65, 83, 'l')
c.path([(58, 90), (61, 91), (67, 91), (70, 90)], 'd')
c.px(63, 92, 'l'); c.px(64, 92, 'l'); c.px(65, 92, 'l')
for i in range(4):
    c.line(42 + i * 3, 86, 44 + i * 3, 83, 'l')
    c.line(78 + i * 3, 86, 80 + i * 3, 83, 'l')

# cornice
for i in range(S):
    for t in (0, 1):
        c.px(i, t, 'k'); c.px(i, S - 1 - t, 'k'); c.px(t, i, 'k'); c.px(S - 1 - t, i, 'k')

os.chdir(os.path.join(os.path.dirname(__file__), '..'))
write('assets/pixelart/portrait_engineer.txt', 'Kira, ingegnera capo (128x128). Generato da tools/make_portrait.py, ritoccabile a mano.', c, None, scale=1)

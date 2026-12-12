"""Disegna i nemici (demoni, 64x96 pixel) e li salva in assets/pixelart/enemy_*.txt.
Design originali in stile sparatutto infernale anni '90. Luce da in alto a sinistra."""
from pixlib import Canvas, write

W, H = 64, 96


def mirror_x(pts):
    return [(W - x, y) for x, y in pts]


def shade_right(c, x_from, tone_from='d', to='k'):
    """Ombra a retino sul lato destro (lontano dalla luce)."""
    for y in range(c.h):
        for x in range(x_from, c.w):
            if c.g[y][x] == tone_from and (x + y) % 2 == 0:
                c.g[y][x] = to


# --- FANTE: diavoletto con corna, zanne e artigli -------------------------------------------
def imp():
    c = Canvas(W, H)
    # coda
    c.path([(38, 62), (48, 70), (54, 66), (56, 58)], 'd', 3)
    c.poly([(53, 58), (60, 54), (57, 62)], 'l')
    # gambe digitigrade
    for side in (0, 1):
        f = (lambda p: p) if side == 0 else mirror_x
        c.poly(f([(21, 60), (31, 60), (29, 73), (20, 77)]), 'd')
        c.poly(f([(20, 74), (27, 73), (29, 85), (24, 88)]), 'd')
        c.poly(f([(17, 87), (30, 86), (31, 92), (15, 93)]), 'd')
        for tx in (16, 20, 24):
            x = tx if side == 0 else W - tx
            c.poly([(x - 1, 92), (x + 2, 92), (x, 95)], 'w')
        c.line(*(f([(23, 63)])[0]), *(f([(22, 72)])[0]), 'l')
    # torace muscoloso
    c.poly([(19, 30), (45, 30), (47, 40), (43, 56), (37, 62), (27, 62), (21, 56), (17, 40)], 'd')
    c.ellipse(26.5, 38, 6, 3.5, 'l')
    c.ellipse(37.5, 38, 6, 3.5, 'd', 'l')
    for y in (46, 51, 56):
        c.line(27, y, 37, y, 'k')
    c.line(32, 42, 32, 60, 'k')
    for y in (45, 50):
        c.line(28, y, 31, y, 'l')
    # costole ai fianchi
    for i, y in enumerate((42, 46, 50)):
        c.line(19 + i, y, 23, y + 2, 'k')
        c.line(45 - i, y, 41, y + 2, 'k')
    # spalle con spuntoni
    c.ellipse(17, 33, 7, 6, 'd'); c.ellipse(16, 31, 4, 3, 'l')
    c.ellipse(47, 33, 7, 6, 'd'); c.ellipse(46, 31, 3, 2, 'l')
    c.poly([(11, 30), (12, 19), (17, 28)], 'l'); c.poly([(12, 22), (12, 19), (14, 24)], 'w')
    c.poly([(53, 30), (52, 19), (47, 28)], 'l')
    # braccia lunghe con artigli
    c.line(13, 36, 9, 52, 'd', 7); c.line(9, 52, 8, 66, 'd', 6)
    c.line(51, 36, 55, 52, 'd', 7); c.line(55, 52, 56, 66, 'd', 6)
    c.line(11, 38, 8, 50, 'l')
    for dx in (-4, -1, 2):
        c.line(8 + dx * 0.5, 67, 8 + dx, 74, 'w', 2)
        c.line(56 - dx * 0.5, 67, 56 - dx, 74, 'w', 2)
    # testa
    c.ellipse(32, 22, 12, 11, 'd')
    c.poly([(20, 16), (44, 16), (41, 21), (23, 21)], 'l')
    c.poly([(22, 15), (32, 13), (42, 15)], 'l')
    # corna ricurve
    for side in (0, 1):
        f = (lambda p: p) if side == 0 else mirror_x
        p = f([(24, 14), (18, 9), (15, 3), (17, -1)])
        c.line(*p[0], *p[1], 'l', 5); c.line(*p[1], *p[2], 'l', 4); c.line(*p[2], *p[3], 'w', 2)
        q = f([(21, 12), (17, 6)])
        c.line(*q[0], *q[1], 'd')
    # occhi incandescenti obliqui
    c.poly([(23, 21), (30, 23), (29, 25), (23, 24)], 'w')
    c.poly(mirror_x([(23, 21), (30, 23), (29, 25), (23, 24)]), 'w')
    c.px(27, 23, 'k'); c.px(37, 23, 'k')
    # narici
    c.px(31, 26, 'k'); c.px(33, 26, 'k')
    # bocca larga con zanne
    c.poly([(22, 28), (42, 28), (39, 33), (25, 33)], 'k')
    for x in (24, 28, 32, 36, 40):
        c.poly([(x - 1, 28), (x + 1.5, 28), (x, 31)], 'w')
    for x in (27, 37):
        c.poly([(x - 1, 33), (x + 1.5, 33), (x, 30)], 'w')
    shade_right(c, 40)
    c.outline('k')
    hurt = c.copy()
    # ferito: occhi spalancati e bocca urlante
    for cx in (26, 38):
        hurt.ellipse(cx, 22.5, 3.2, 3.2, 'w'); hurt.px(cx, 23, 'k')
    hurt.poly([(24, 28), (40, 28), (37, 36), (27, 36)], 'k')
    for x in (26, 30, 34, 38):
        hurt.poly([(x - 1, 28), (x + 1.5, 28), (x, 30)], 'w')
    return c, hurt


# --- VELOCE: segugio infernale scheletrico -------------------------------------------------
def hound():
    c = Canvas(W, H)
    # coda ossuta
    c.path([(48, 62), (56, 56), (60, 60), (62, 52)], 'l', 2)
    # zampe posteriori
    c.path([(44, 70), (50, 80), (46, 92)], 'd', 4)
    c.path([(40, 70), (42, 82), (38, 92)], 'd', 4)
    # zampe anteriori
    c.path([(22, 70), (18, 82), (20, 92)], 'd', 4)
    c.path([(28, 70), (28, 82), (26, 92)], 'l', 3)
    for x in (16, 20, 24, 36, 40, 44, 48):
        c.poly([(x, 92), (x + 3, 92), (x + 1, 95)], 'w')
    # gabbia toracica
    c.ellipse(34, 64, 16, 9, 'd')
    for x in range(24, 46, 4):
        c.line(x, 58, x - 1, 70, 'l')
    c.line(20, 60, 48, 60, 'k')
    # spine sul dorso
    for i, x in enumerate(range(22, 50, 5)):
        h = 9 if i % 2 == 0 else 6
        c.poly([(x - 2, 57), (x + 2, 57), (x + 1, 57 - h)], 'l')
        c.px(x + 1, 57 - h, 'w')
    # collo
    c.poly([(16, 56), (24, 56), (26, 66), (18, 68)], 'd')
    # cranio
    c.poly([(2, 54), (12, 48), (22, 50), (24, 58), (18, 64), (4, 62)], 'l')
    c.poly([(12, 48), (22, 50), (20, 54), (12, 52)], 'w')
    # orbita con occhio rovente
    c.ellipse(15, 55, 3.5, 3, 'k'); c.px(15, 55, 'w'); c.px(14, 54, 'w')
    # mascella e zanne
    c.poly([(2, 62), (16, 64), (14, 70), (4, 68)], 'd')
    for x in (4, 7, 10, 13):
        c.poly([(x, 62), (x + 2, 62), (x + 1, 65)], 'w')
        c.poly([(x, 68), (x + 2, 68), (x + 1, 65)], 'w')
    c.line(2, 58, 8, 58, 'k')
    shade_right(c, 40)
    c.outline('k')
    hurt = c.copy()
    hurt.ellipse(15, 55, 3.5, 3.5, 'w'); hurt.px(15, 55, 'k')
    hurt.poly([(2, 63), (16, 64), (14, 73), (3, 71)], 'k')
    for x in (4, 8, 12):
        hurt.poly([(x, 63), (x + 2, 63), (x + 1, 66)], 'w')
    return c, hurt


# --- CORAZZATO: bruto con piastre di metallo imbullonate -------------------------------------
def brute():
    c = Canvas(W, H)
    # gambe massicce
    for side in (0, 1):
        f = (lambda p: p) if side == 0 else mirror_x
        c.poly(f([(16, 64), (30, 64), (29, 80), (17, 82)]), 'd')
        c.poly(f([(14, 80), (30, 80), (31, 94), (11, 95)]), 'l')
        c.rect(*(f([(15, 84)])[0] if side == 0 else (W - 30, 84)), 15, 2, 'd')
    # bacino
    c.poly([(16, 58), (48, 58), (46, 68), (18, 68)], 'd')
    c.rect(18, 60, 28, 3, 'l')
    # busto enorme
    c.poly([(10, 26), (54, 26), (52, 46), (44, 60), (20, 60), (12, 46)], 'd')
    # piastra pettorale con rivetti
    c.poly([(20, 30), (44, 30), (42, 46), (32, 50), (22, 46)], 'l')
    c.poly([(22, 31), (31, 31), (31, 47), (23, 45)], 'w', 'l')
    c.line(32, 30, 32, 50, 'd')
    for x, y in ((23, 33), (41, 33), (24, 44), (40, 44), (32, 48)):
        c.px(x, y, 'k')
    # carne con cuciture
    for y in (52, 56):
        c.line(22, y, 42, y, 'k')
    for x in range(24, 42, 4):
        c.line(x, 51, x + 1, 53, 'l')
    # spallacci
    for side in (0, 1):
        f = (lambda p: p) if side == 0 else mirror_x
        c.poly(f([(2, 30), (8, 20), (22, 22), (22, 34), (6, 38)]), 'l')
        c.poly(f([(6, 24), (10, 21), (18, 23), (8, 28)]), 'w')
        for x, y in f([(6, 33), (12, 35), (18, 31)]):
            c.px(x, y, 'k')
    # braccia e pugni enormi
    c.line(8, 38, 6, 58, 'd', 9); c.line(56, 38, 58, 58, 'd', 9)
    c.ellipse(6, 63, 7, 7, 'l'); c.ellipse(58, 63, 7, 7, 'l')
    for y in (60, 64):
        c.line(1, y, 11, y, 'd'); c.line(53, y, 63, y, 'd')
    c.rect(2, 48, 9, 4, 'l'); c.rect(53, 48, 9, 4, 'l')
    # testa infossata con corna e placca sul cranio
    c.ellipse(32, 18, 10, 9, 'd')
    c.poly([(22, 10), (42, 10), (42, 18), (22, 18)], 'l')
    c.line(22, 14, 42, 14, 'd')
    for x in (24, 32, 40):
        c.px(x, 12, 'k'); c.px(x, 16, 'k')
    c.path([(22, 12), (14, 8), (10, 0)], 'l', 4)
    c.path([(42, 12), (50, 8), (54, 0)], 'l', 4)
    c.px(10, 0, 'w'); c.px(54, 0, 'w')
    # occhi rossi... bianchi, sotto la placca; bocca con zanne inferiori
    c.rect(24, 19, 5, 2, 'w'); c.rect(35, 19, 5, 2, 'w')
    c.poly([(25, 23), (39, 23), (37, 27), (27, 27)], 'k')
    c.poly([(26, 27), (28, 27), (27, 23)], 'w'); c.poly([(36, 27), (38, 27), (37, 23)], 'w')
    shade_right(c, 44)
    c.outline('k')
    hurt = c.copy()
    hurt.rect(24, 18, 5, 4, 'w'); hurt.rect(35, 18, 5, 4, 'w')
    hurt.px(26, 19, 'k'); hurt.px(37, 19, 'k')
    hurt.poly([(25, 23), (39, 23), (38, 29), (26, 29)], 'k')
    return c, hurt


# --- VOLANTE: gargoyle alato ------------------------------------------------------------
def gargoyle():
    c = Canvas(W, H)
    # ali membranose con nervature
    for side in (0, 1):
        f = (lambda p: p) if side == 0 else mirror_x
        c.poly(f([(24, 34), (10, 14), (0, 8), (2, 22), (0, 36), (6, 34), (6, 46), (12, 42), (16, 52), (22, 44)]), 'd')
        for a, b in (((24, 34), (2, 10)), ((22, 36), (2, 24)), ((22, 38), (4, 38)), ((22, 40), (12, 46))):
            p = f([a, b])
            c.line(*p[0], *p[1], 'l')
        q = f([(10, 14), (0, 8)])
        c.line(*q[0], *q[1], 'w', 2)
    # coda
    c.path([(34, 62), (40, 72), (36, 80), (40, 86)], 'd', 3)
    c.poly([(37, 85), (44, 84), (40, 91)], 'l')
    # gambe raccolte con artigli
    c.path([(26, 58), (24, 66), (28, 72)], 'd', 5)
    c.path([(38, 58), (40, 66), (36, 72)], 'd', 5)
    for x in (25, 28, 31, 33, 36, 39):
        c.line(x, 72, x - (1 if x < 32 else -1), 76, 'w')
    # corpo
    c.ellipse(32, 46, 10, 14, 'd')
    c.ellipse(29, 42, 5, 6, 'l')
    for y in (48, 52, 56):
        c.line(28, y, 36, y, 'k')
    # testa cornuta
    c.ellipse(32, 26, 9, 8, 'd')
    c.poly([(23, 22), (41, 22), (39, 25), (25, 25)], 'l')
    c.path([(26, 20), (22, 12), (24, 6)], 'l', 3)
    c.path([(38, 20), (42, 12), (40, 6)], 'l', 3)
    # orecchie a punta
    c.poly([(23, 26), (16, 22), (24, 30)], 'd'); c.poly([(41, 26), (48, 22), (40, 30)], 'd')
    # occhi e bocca
    c.poly([(26, 25), (30, 26), (29, 28), (26, 27)], 'w')
    c.poly(mirror_x([(26, 25), (30, 26), (29, 28), (26, 27)]), 'w')
    c.poly([(27, 30), (37, 30), (35, 33), (29, 33)], 'k')
    for x in (28, 31, 34):
        c.poly([(x, 30), (x + 2, 30), (x + 1, 32)], 'w')
    shade_right(c, 40)
    c.outline('k')
    hurt = c.copy()
    for cx in (28, 36):
        hurt.ellipse(cx, 26.5, 2.6, 2.6, 'w'); hurt.px(cx, 27, 'k')
    hurt.poly([(27, 30), (37, 30), (36, 35), (28, 35)], 'k')
    return c, hurt


if __name__ == '__main__':
    import os
    os.chdir(os.path.join(os.path.dirname(__file__), '..'))
    for name, title, fn in (("enemy_basic", "Fante: diavoletto con corna, zanne e artigli", imp),
                            ("enemy_fast", "Veloce: segugio infernale scheletrico", hound),
                            ("enemy_armored", "Corazzato: bruto con piastre di metallo imbullonate", brute),
                            ("enemy_flying", "Volante: gargoyle alato", gargoyle)):
        c, h = fn()
        write('assets/pixelart/%s.txt' % name, title + ' (generato da tools/make_monsters.py)', c, h, scale=1)

"""Disegna torri, edifici, Base, icone e lucchetto a piena risoluzione (64x64 per casella)
e li salva in assets/pixelart/*.txt. Stesse silhouette dei disegni 32x32 originali,
con più dettaglio. Luce da in alto a sinistra."""
import math
import os
from pixlib import Canvas, write, sphere, cyl_v, box, rivets

T = 64


def sandbags(c, y0, rows=2, x0=6, x1=58):
    for r in range(rows):
        y = y0 + r * 8
        off = 0 if r % 2 == 0 else 5
        x = x0 + off
        while x + 10 <= x1 + 1:
            sphere(c, x + 5, y + 4, 5.5, 4, 'l')
            c.line(x + 2, y + 4, x + 8, y + 4, 'd')
            x += 11


def plate(c, y=50, h=10):
    c.poly([(8, y), (56, y), (60, y + h / 2), (56, y + h), (8, y + h), (4, y + h / 2)], 'd')
    c.line(8, y, 56, y, 'l')
    rivets(c, [(12, y + 5), (52, y + 5), (32, y + 7)])


def barrel(c, x, y0, y1, w=6):
    cyl_v(c, x, y0, w, y1 - y0, 'l')
    for yy in range(y0 + 6, y1 - 2, 7):
        c.line(x, yy, x + w - 1, yy, 'd')
    c.rect(x - 1, y0, w + 2, 3, 'd')
    c.rect(x + 1, y0, w - 2, 1, 'k')


# --- torri ----------------------------------------------------------------------------------
def machinegun():
    c = Canvas(T, T)
    barrel(c, 21, 2, 28)
    barrel(c, 37, 2, 28)
    sphere(c, 32, 30, 17, 12, 'l')
    c.ellipse(32, 31, 9, 3.5, 'k'); c.ellipse(31, 30.5, 6, 1.5, 'd')
    c.px(27, 30, 'w'); c.px(28, 30, 'w')
    rivets(c, [(19, 30), (45, 30), (32, 39)])
    sandbags(c, 42)
    c.outline()
    return c


def cannon():
    c = Canvas(T, T)
    cyl_v(c, 25, 6, 14, 24, 'l')
    for yy in (12, 19):
        c.rect(24, yy, 16, 3, 'd'); c.line(24, yy, 39, yy, 'l')
    box(c, 21, 1, 22, 7, 'l'); c.rect(25, 2, 14, 2, 'k')
    sphere(c, 32, 36, 21, 15, 'l')
    c.poly([(14, 36), (22, 26), (26, 38)], 'd')
    c.poly([(50, 36), (42, 26), (38, 38)], 'd')
    c.ellipse(32, 38, 10, 3.5, 'k'); c.ellipse(31, 37.5, 7, 1.5, 'd')
    rivets(c, [(17, 38), (47, 38), (24, 46), (40, 46)])
    c.rect(10, 50, 44, 8, 'd'); c.line(10, 50, 53, 50, 'l')
    box(c, 6, 54, 52, 6, 'l')
    rivets(c, [(12, 57), (32, 57), (52, 57)])
    c.outline()
    return c


def laser():
    c = Canvas(T, T)
    # anello runico a terra
    for a in range(0, 360, 3):
        x = 32 + math.cos(math.radians(a)) * 27; y = 55 + math.sin(math.radians(a)) * 6.5
        c.px(x, y, 'w' if a % 30 < 15 else 'l')
    for a in range(0, 360, 40):
        x = 32 + math.cos(math.radians(a)) * 22; y = 55 + math.sin(math.radians(a)) * 4.5
        c.px(x, y, 'w'); c.px(x + 1, y - 1, 'w')
    # treppiede
    for fx, fy in ((10, 60), (54, 60), (32, 62)):
        c.line(32, 42, fx, fy, 'k', 4); c.line(32, 42, fx, fy, 'd', 2)
    sphere(c, 32, 42, 7, 5, 'd')
    # cristallo focalizzatore
    top, bot = (32, 1), (32, 37)
    c.poly([top, (46, 19), bot, (18, 19)], 'l')
    c.poly([top, (32, 19), bot, (18, 19)], 'w')
    c.poly([top, (46, 19), (32, 19)], 'w')
    c.line(32, 19, 46, 19, 'd'); c.line(18, 19, 32, 19, 'l'); c.line(32, 2, 32, 36, 'l')
    c.outline()
    for x, y in ((8, 10), (56, 8), (52, 26), (12, 28)):
        c.px(x, y, 'w'); c.px(x - 1, y, 'l'); c.px(x + 1, y, 'l'); c.px(x, y - 1, 'l'); c.px(x, y + 1, 'l')
    return c


def antiair():
    c = Canvas(T, T)
    for x in (10, 19, 28):
        barrel(c, x, 2, 26, 5)
    sphere(c, 26, 30, 17, 11, 'l')
    c.ellipse(26, 31, 9, 3, 'k')
    # radar
    c.line(42, 34, 50, 18, 'd', 3)
    c.ellipse(52, 12, 10, 10, 'k')
    sphere(c, 52, 12, 9, 9, 'l')
    c.ellipse(52, 12, 5, 5, 'd'); c.ellipse(52, 12, 2, 2, 'w')
    c.line(52, 12, 58, 4, 'k'); c.px(58, 4, 'w')
    sandbags(c, 42)
    c.outline()
    return c


def slow():
    c = Canvas(T, T)
    # campo di stasi
    for r, t in ((28, 'l'), (22, 'w'), (16, 'l')):
        for a in range(0, 360, 4):
            if (a // 4) % 3 == 0:
                continue
            c.px(32 + math.cos(math.radians(a)) * r, 54 + math.sin(math.radians(a)) * r * 0.22, t)
    # obelisco
    ob = [(22, 54), (42, 54), (38, 10), (32, 2), (26, 10)]
    c.poly(ob, 'l')
    c.poly([(32, 2), (38, 10), (42, 54), (32, 54)], 'd')
    c.poly([(32, 2), (38, 10), (42, 54), (32, 54)], 'd', 'k')
    c.poly([(26, 10), (32, 2), (32, 54), (22, 54)], 'l')
    c.line(26, 10, 22, 54, 'w')
    # rune incise
    for y, kind in ((16, 0), (26, 1), (36, 2), (46, 0)):
        if kind == 0:
            c.path([(28, y), (31, y + 4), (34, y)], 'w')
        elif kind == 1:
            c.line(31, y - 1, 31, y + 5, 'w'); c.line(28, y + 2, 34, y + 2, 'w')
        else:
            c.path([(28, y + 4), (31, y), (34, y + 4)], 'w')
    c.rect(18, 52, 28, 6, 'd'); c.line(18, 52, 45, 52, 'l')
    c.outline()
    c.ellipse(32, 3, 2.5, 2.5, 'w')
    for d in ((-4, 0), (4, 0), (0, -4)):
        c.px(32 + d[0], 3 + d[1], 'l')
    return c


# --- logistica --------------------------------------------------------------------------------
def generator():
    c = Canvas(T, T)
    # tubi laterali
    for x in (3, 55):
        cyl_v(c, x, 14, 6, 26, 'l')
        c.rect(x - 1, 16, 8, 2, 'd'); c.rect(x - 1, 34, 8, 2, 'd')
    c.rect(9, 18, 6, 4, 'd'); c.rect(49, 18, 6, 4, 'd')
    # corpo del reattore
    box(c, 13, 2, 38, 40, 'l')
    c.rect(13, 2, 38, 3, 'w')
    c.rect(19, 9, 26, 28, 'k')
    c.rect(21, 11, 22, 24, 'w')
    for y in range(13, 34, 4):
        c.line(23, y, 41, y, 'l')
    c.rect(29, 15, 6, 16, 'w')
    rivets(c, [(16, 6), (48, 6), (16, 39), (48, 39)])
    # base con strisce di pericolo
    c.rect(6, 44, 52, 12, 'k')
    for x in range(4, 60, 8):
        c.poly([(x, 46), (x + 4, 46), (x + 1, 54), (x - 3, 54)], 'w')
    c.rect(4, 56, 56, 4, 'd'); c.line(4, 56, 59, 56, 'l')
    c.outline()
    return c


def pylon():
    c = Canvas(T, T)
    # scintilla sospesa
    for i in range(8):
        a = math.radians(i * 45)
        r = 7 if i % 2 == 0 else 3
        c.line(32, 6, 32 + math.cos(a) * r, 6 + math.sin(a) * r, 'w')
    # traversa con isolatori
    c.rect(4, 15, 56, 5, 'l'); c.line(4, 15, 59, 15, 'w'); c.line(4, 19, 59, 19, 'd')
    for x in (7, 54):
        for k in range(3):
            c.ellipse(x + 1.5, 23 + k * 4, 3, 1.6, 'w')
    c.line(32, 9, 32, 15, 'd', 2)
    # gambe a traliccio
    c.line(30, 20, 12, 60, 'l', 3); c.line(34, 20, 52, 60, 'd', 3)
    for k in range(5):
        y0 = 24 + k * 8; y1 = y0 + 8
        def xl(y): return 30 - (y - 20) * 18 / 40
        def xr(y): return 34 + (y - 20) * 18 / 40
        c.line(xl(y0), y0, xr(y1), y1, 'l')
        c.line(xr(y0), y0, xl(y1), y1, 'd')
        c.line(xl(y1), y1, xr(y1), y1, 'd')
    c.rect(8, 58, 10, 4, 'd'); c.rect(46, 58, 10, 4, 'd')
    c.outline()
    return c


def factory():
    c = Canvas(T, T)
    # fumo
    for i, (x, y, r) in enumerate(((50, 6, 4), (44, 3, 5), (36, 2, 4))):
        c.ellipse(x, y, r, r * 0.8, 'l', 'd' if i else None)
    # ciminiera
    cyl_v(c, 44, 6, 9, 22, 'l')
    c.rect(43, 6, 11, 3, 'd')
    # tetto a denti di sega
    for k in range(3):
        x = 4 + k * 13
        c.poly([(x, 26), (x + 13, 26), (x + 13, 12)], 'l')
        c.poly([(x + 10, 25), (x + 13, 25), (x + 13, 15)], 'w')
    # corpo
    box(c, 4, 26, 56, 30, 'd')
    c.line(4, 26, 59, 26, 'l')
    # serranda
    c.rect(8, 34, 24, 22, 'k')
    for y in range(36, 56, 3):
        c.line(9, y, 30, y, 'd')
    # ingranaggio
    for i in range(8):
        a = math.radians(i * 45)
        c.line(46, 42, 46 + math.cos(a) * 9, 42 + math.sin(a) * 9, 'l', 4)
    sphere(c, 46, 42, 6, 6, 'l')
    c.ellipse(46, 42, 2.5, 2.5, 'k')
    c.rect(2, 56, 60, 4, 'd'); c.line(2, 56, 61, 56, 'l')
    c.outline()
    return c


def depot():
    c = Canvas(T, T)
    def crate(x, y, w, h):
        box(c, x, y, w, h, 'l')
        c.rect(x, y, w, 2, 'w')
        for k in (1, 2, 3):
            c.line(x, y + h * k // 4, x + w - 1, y + h * k // 4, 'd')
        c.rect(x + w // 4, y, 3, h, 'd'); c.rect(x + 3 * w // 4 - 2, y, 3, h, 'd')
        cx = x + w // 2
        c.poly([(cx, y + 5), (cx + 4, y + 10), (cx + 4, y + h - 5), (cx - 3, y + h - 5), (cx - 3, y + 10)], 'w')
        c.line(cx - 3, y + 12, cx + 4, y + 12, 'k')
    crate(16, 6, 32, 22)
    crate(4, 30, 28, 24)
    crate(33, 30, 28, 24)
    c.rect(2, 55, 60, 4, 'd'); c.line(2, 55, 61, 55, 'l')
    c.outline()
    return c


def mine():
    c = Canvas(T, T)
    # cristalli alla base
    for bx, h, w in ((16, 16, 6), (26, 22, 7), (38, 18, 6), (46, 12, 5)):
        c.poly([(bx - w, 58), (bx, 58 - h), (bx + w, 58)], 'l')
        c.poly([(bx - w, 58), (bx, 58 - h), (bx, 58)], 'w')
    # castelletto
    c.line(8, 60, 32, 6, 'l', 4); c.line(56, 60, 32, 6, 'd', 4)
    for y in (24, 40):
        xl = 32 - (y - 6) * 24 / 54; xr = 32 + (y - 6) * 24 / 54
        c.line(xl, y, xr, y, 'd', 3)
    cyl_v(c, 30, 10, 5, 44, 'l')
    # ruota
    for a in range(0, 360, 6):
        c.px(32 + math.cos(math.radians(a)) * 7, 8 + math.sin(math.radians(a)) * 7, 'l')
    for a in range(0, 360, 60):
        c.line(32, 8, 32 + math.cos(math.radians(a)) * 6, 8 + math.sin(math.radians(a)) * 6, 'd')
    c.ellipse(32, 8, 2, 2, 'k')
    c.rect(4, 58, 56, 4, 'd'); c.line(4, 58, 59, 58, 'l')
    c.outline()
    return c


# --- Base: cittadella 128x128 ----------------------------------------------------------------
def base():
    c = Canvas(128, 128)
    # cristallo nucleo
    c.poly([(64, 4), (80, 26), (64, 46), (48, 26)], 'l')
    c.poly([(64, 4), (64, 26), (64, 46), (48, 26)], 'w')
    c.poly([(64, 4), (80, 26), (64, 26)], 'w')
    c.line(48, 26, 80, 26, 'd'); c.line(64, 5, 64, 45, 'l')
    # torre centrale
    box(c, 44, 40, 40, 50, 'l')
    c.rect(44, 40, 40, 3, 'w')
    for y in (50, 64):
        for x in (50, 70):
            c.rect(x, y, 8, 8, 'k'); c.rect(x + 1, y + 1, 6, 6, 'w'); c.line(x + 1, y + 4, x + 6, y + 4, 'l')
    # mura merlate
    box(c, 6, 60, 116, 44, 'l')
    for x in range(6, 122, 12):
        c.rect(x, 54, 7, 8, 'l'); c.rect(x, 54, 7, 2, 'w')
    box(c, 44, 40, 40, 50, 'l')   # la torre davanti alle mura
    c.rect(44, 40, 40, 3, 'w')
    for y in (50, 64):
        for x in (50, 70):
            c.rect(x, y, 8, 8, 'k'); c.rect(x + 1, y + 1, 6, 6, 'w'); c.line(x + 1, y + 4, x + 6, y + 4, 'l')
    # mattoni
    for y in range(66, 102, 6):
        c.line(7, y, 43, y, 'd'); c.line(85, y, 121, y, 'd')
        off = 0 if (y // 6) % 2 == 0 else 6
        for x in range(7 + off, 43, 12):
            c.line(x, y - 5, x, y - 1, 'd')
        for x in range(85 + off, 121, 12):
            c.line(x, y - 5, x, y - 1, 'd')
    # feritoie
    for x in (18, 104):
        c.rect(x, 72, 6, 10, 'k'); c.rect(x + 2, 74, 2, 6, 'd')
    # portone
    c.poly([(50, 104), (50, 88), (64, 80), (78, 88), (78, 104)], 'k')
    for x in range(53, 77, 4):
        c.line(x, 88, x, 103, 'd')
    # basamento
    c.rect(2, 104, 124, 12, 'd'); c.line(2, 104, 125, 104, 'l')
    rivets(c, [(10, 110), (40, 110), (88, 110), (118, 110)])
    # stendardi
    for px_, d in ((24, 1), (104, -1)):
        c.line(px_, 56, px_, 24, 'd', 2)
        c.poly([(px_ + d, 25), (px_ + d * 16, 30), (px_ + d, 36)], 'l')
        c.poly([(px_ + d, 25), (px_ + d * 16, 30), (px_ + d, 28)], 'w')
    c.outline()
    for x, y in ((40, 10), (90, 6), (96, 20), (34, 22)):
        c.px(x, y, 'w'); c.px(x - 1, y, 'l'); c.px(x + 1, y, 'l'); c.px(x, y - 1, 'l'); c.px(x, y + 1, 'l')
    return c


# --- icone 24x24 e lucchetto 64x64 -----------------------------------------------------------
def icon(kind):
    c = Canvas(24, 24)
    c.ellipse(12, 12, 11.5, 11.5, 'k')
    for a in range(0, 360, 5):
        c.px(12 + math.cos(math.radians(a)) * 10.5, 12 + math.sin(math.radians(a)) * 10.5, 'l')
    if kind == 'energy':
        c.poly([(14, 3), (6, 13), (11, 13), (9, 21), (18, 10), (13, 10)], 'w')
    elif kind == 'ammo':
        c.rect(6, 8, 12, 9, 'w'); c.rect(6, 8, 12, 2, 'l'); c.rect(11, 8, 2, 9, 'l')
        c.line(5, 19, 19, 5, 'k', 3); c.line(5, 19, 19, 5, 'w')
    elif kind == 'wrench':
        c.line(6, 18, 14, 10, 'w', 3)
        c.ellipse(16, 8, 4.5, 4.5, 'w'); c.rect(15, 3, 4, 5, 'k')
    elif kind == 'stop':
        c.rect(5, 10, 14, 4, 'w')
    elif kind == 'heat':
        # termometro: surriscaldata (manca l'acqua di raffreddamento)
        c.rect(10, 4, 5, 12, 'w'); c.rect(11, 5, 3, 10, 'k'); c.rect(12, 8, 1, 8, 'w')
        c.ellipse(12.5, 17, 3.6, 3.6, 'w')
        for y in (6, 9, 12):
            c.line(16, y, 17, y, 'l')
    return c


def lock():
    c = Canvas(T, T)
    for a in range(0, 360, 2):
        for r, t in ((30, 'd'), (26, 'l' if a % 30 < 4 else None)):
            if t:
                c.px(32 + math.cos(math.radians(a)) * r, 32 + math.sin(math.radians(a)) * r, t)
    for x0 in (22, 38):
        c.rect(x0, 14, 4, 16, 'l')
    c.rect(22, 12, 20, 4, 'l')
    box(c, 16, 28, 32, 22, 'l')
    c.rect(16, 28, 32, 3, 'w')
    c.ellipse(32, 37, 3, 3, 'k'); c.rect(31, 37, 2, 7, 'k')
    c.outline()
    return c


if __name__ == '__main__':
    os.chdir(os.path.join(os.path.dirname(__file__), '..'))
    items = [
        ("tower_machinegun", "Mitragliera", machinegun), ("tower_cannon", "Cannone", cannon),
        ("tower_laser", "Laser", laser), ("tower_antiair", "Antiaereo", antiair),
        ("tower_slow", "Rallentatore", slow), ("building_generator", "Generatore", generator),
        ("building_pylon", "Traliccio", pylon), ("building_factory", "Fabbrica di munizioni", factory),
        ("building_depot", "Deposito", depot), ("building_mine", "Miniera", mine),
        ("structure_base", "Base: cittadella con nucleo di cristallo", base), ("icon_lock", "Settore bloccato", lock),
    ]
    for name, title, fn in items:
        write('assets/pixelart/%s.txt' % name, title + ' (generato da tools/make_structures.py)', fn(), None, scale=1)
    for k, t in (("energy", "fulmine: niente energia"), ("ammo", "cassa barrata: niente munizioni"),
                 ("wrench", "chiave: usura sotto il 50%"), ("stop", "divieto: struttura ferma"),
                 ("heat", "termometro: surriscaldata, manca l'acqua")):
        write('assets/pixelart/icon_%s.txt' % k, t, icon(k), None, scale=1)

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


# --- torri: navicelle viste dall'alto, sospese su una piattaforma d'attracco -----------------
def pad(c, y=52):
    """Piattaforma d'attracco esagonale con luci e ombra della nave sospesa."""
    c.poly([(14, y), (50, y), (58, y + 5), (50, y + 10), (14, y + 10), (6, y + 5)], 'd')
    c.line(14, y, 49, y, 'l')
    for x in (10, 32, 54):
        c.px(x, y + 5, 'w')
    c.ellipse(32, y + 5, 14, 3, 'k')


def thrusters(c, xs, y):
    for x in xs:
        c.rect(x - 2, y, 5, 3, 'd')
        c.px(x, y + 3, 'w'); c.px(x, y + 4, 'l'); c.px(x - 1, y + 4, 'l'); c.px(x + 1, y + 4, 'l')


def machinegun():
    """Caccia: piccolo caccia a delta con due mitragliatrici sulle ali."""
    c = Canvas(T, T)
    pad(c)
    # ali a delta
    c.poly([(32, 14), (56, 38), (54, 44), (34, 40), (30, 40), (10, 44), (8, 38)], 'd')
    c.poly([(32, 14), (8, 38), (10, 44), (30, 40)], 'l')
    c.line(12, 40, 28, 38, 'd'); c.line(36, 38, 52, 40, 'd')
    # mitragliatrici sulle punte delle ali
    for x in (10, 53):
        cyl_v(c, x - 1, 20, 3, 20, 'l'); c.px(x, 19, 'k')
    # fusoliera
    c.poly([(32, 2), (38, 18), (38, 42), (26, 42), (26, 18)], 'l')
    c.poly([(32, 2), (38, 18), (38, 42), (32, 42)], 'd')
    c.poly([(32, 2), (38, 18), (38, 42), (32, 42)], 'd', 'l')
    # abitacolo
    c.ellipse(32, 20, 3.5, 6, 'k'); c.ellipse(31, 18, 1.5, 3, 'w')
    rivets(c, [(29, 32), (35, 32)])
    thrusters(c, (29, 35), 42)
    c.outline()
    return c


def cannon():
    """Cannoniera: nave tozza e corazzata con un grosso cannone a prua."""
    c = Canvas(T, T)
    pad(c)
    # scafo
    box(c, 14, 16, 36, 30, 'l')
    c.poly([(14, 16), (20, 10), (44, 10), (50, 16)], 'l')
    c.poly([(20, 10), (44, 10), (42, 12), (22, 12)], 'w')
    # piastre corazzate laterali
    for x in (8, 50):
        box(c, x, 20, 6, 22, 'd')
        rivets(c, [(x + 3, 24), (x + 3, 36)])
    # cannone
    cyl_v(c, 27, 0, 10, 16, 'l')
    c.rect(26, 0, 12, 3, 'd'); c.rect(28, 1, 8, 1, 'k')
    c.rect(26, 8, 12, 2, 'd')
    # torretta
    sphere(c, 32, 26, 9, 7, 'l')
    c.ellipse(32, 27, 4, 2, 'k')
    c.line(18, 40, 46, 40, 'd')
    thrusters(c, (20, 32, 44), 46)
    c.outline()
    return c


def laser():
    """Fregata laser: nave affusolata con un cristallo focalizzatore a prua."""
    c = Canvas(T, T)
    pad(c)
    # pinne
    c.poly([(26, 26), (12, 44), (16, 46), (28, 38)], 'd')
    c.poly([(38, 26), (52, 44), (48, 46), (36, 38)], 'd')
    c.line(14, 44, 26, 28, 'l')
    # scafo lungo
    c.poly([(32, 12), (37, 20), (37, 46), (27, 46), (27, 20)], 'l')
    c.poly([(32, 12), (37, 20), (37, 46), (32, 46)], 'd', 'l')
    for y in (26, 32, 38):
        c.line(28, y, 36, y, 'd')
    # cristallo focalizzatore
    c.poly([(32, 0), (38, 7), (32, 15), (26, 7)], 'l')
    c.poly([(32, 0), (32, 7), (32, 15), (26, 7)], 'w')
    c.line(26, 7, 38, 7, 'd')
    thrusters(c, (30, 34), 46)
    c.outline()
    for x, y in ((20, 4), (44, 6), (41, 14)):
        c.px(x, y, 'w'); c.px(x - 1, y, 'l'); c.px(x + 1, y, 'l'); c.px(x, y - 1, 'l'); c.px(x, y + 1, 'l')
    return c


def antiair():
    """Intercettore: ali a freccia invertita con quattro lanciamissili, radar dorsale."""
    c = Canvas(T, T)
    pad(c)
    c.poly([(26, 30), (6, 20), (4, 26), (24, 42)], 'l')
    c.poly([(38, 30), (58, 20), (60, 26), (40, 42)], 'd')
    c.line(6, 22, 24, 32, 'w')
    # lanciamissili
    for x in (8, 14, 50, 56):
        c.rect(x - 1, 14, 3, 10, 'l'); c.px(x, 13, 'w'); c.line(x - 1, 23, x + 1, 23, 'd')
    # fusoliera
    c.poly([(32, 4), (37, 14), (37, 44), (27, 44), (27, 14)], 'l')
    c.poly([(32, 4), (37, 14), (37, 44), (32, 44)], 'd', 'l')
    c.ellipse(32, 17, 3, 5, 'k'); c.ellipse(31, 15.5, 1.2, 2.2, 'w')
    # radar dorsale
    c.ellipse(32, 32, 5, 5, 'k'); c.ellipse(32, 32, 4, 4, 'l'); c.ellipse(32, 32, 1.5, 1.5, 'w')
    thrusters(c, (29, 35), 44)
    c.outline()
    return c


def slow():
    """Nave stasi: disco con orbe centrale e anello runico che rallenta i demoni."""
    c = Canvas(T, T)
    pad(c, 54)
    for r, t in ((29, 'l'), (25, 'w')):
        for a in range(0, 360, 3):
            if (a // 3) % 4 == 0:
                continue
            c.px(32 + math.cos(math.radians(a)) * r, 28 + math.sin(math.radians(a)) * r * 0.55, t)
    sphere(c, 32, 28, 20, 11, 'l')
    c.ellipse(32, 30, 20, 5, 'd')
    c.ellipse(32, 30, 20, 5, 'd', 'k')
    for i in range(8):
        a = math.radians(i * 45)
        c.px(32 + math.cos(a) * 16, 29 + math.sin(a) * 8, 'w')
    sphere(c, 32, 24, 7, 6, 'w')
    c.ellipse(32, 24, 3, 3, 'k'); c.px(32, 24, 'w')
    # rune sull'orlo
    for x in (16, 24, 40, 48):
        c.line(x, 33, x + 2, 35, 'w')
    c.outline()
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


# --- Base: stazione madre 128x128 ---------------------------------------------------------
def base():
    c = Canvas(128, 128)
    # pannelli solari sui bracci
    for x0, d in ((4, 1), (100, -1)):
        c.rect(x0, 40, 24, 40, 'k')
        for gx in range(x0 + 1, x0 + 23, 6):
            for gy in range(41, 79, 6):
                c.rect(gx, gy, 5, 5, 'd')
                c.px(gx, gy, 'l')
        c.line(x0, 40, x0 + 23, 40, 'l')
    c.rect(28, 58, 72, 6, 'd'); c.line(28, 58, 99, 58, 'l')
    # anello abitativo
    for a in range(360):
        for r in range(34, 41):
            t = 'l' if r < 37 else 'd'
            if r == 34:
                t = 'w'
            c.px(64 + math.cos(math.radians(a)) * r, 62 + math.sin(math.radians(a)) * r * 0.62, t)
    for a in range(0, 360, 30):
        c.rect(64 + math.cos(math.radians(a)) * 37 - 1, 62 + math.sin(math.radians(a)) * 23 - 1, 3, 2, 'k')
    # moduli sui raggi
    for a in (0, 90, 180, 270):
        x = 64 + math.cos(math.radians(a)) * 22; y = 62 + math.sin(math.radians(a)) * 14
        c.line(64, 62, x, y, 'd', 3)
    # mozzo centrale
    sphere(c, 64, 62, 18, 14, 'l')
    c.ellipse(64, 66, 18, 5, 'd', 'l')
    for a in range(0, 360, 45):
        c.px(64 + math.cos(math.radians(a)) * 12, 63 + math.sin(math.radians(a)) * 8, 'w')
    # guglia d'attracco con nucleo di cristallo
    cyl_v(c, 60, 18, 8, 34, 'l')
    for y in (26, 34, 42):
        c.rect(58, y, 12, 2, 'd')
    c.poly([(64, 0), (74, 12), (64, 24), (54, 12)], 'l')
    c.poly([(64, 0), (64, 12), (64, 24), (54, 12)], 'w')
    c.line(54, 12, 74, 12, 'd')
    # attracco inferiore
    box(c, 54, 84, 20, 22, 'l')
    c.rect(58, 100, 12, 6, 'k')
    for x in (58, 62, 66):
        c.px(x + 1, 103, 'w')
    c.outline()
    for x, y in ((40, 10), (90, 6), (96, 20), (30, 24), (110, 100), (16, 104)):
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
        ("tower_machinegun", "Caccia", machinegun), ("tower_cannon", "Cannoniera", cannon),
        ("tower_laser", "Fregata laser", laser), ("tower_antiair", "Intercettore", antiair),
        ("tower_slow", "Nave stasi", slow), ("building_generator", "Reattore", generator),
        ("building_pylon", "Ripetitore", pylon), ("building_factory", "Fonderia", factory),
        ("building_depot", "Hangar munizioni", depot), ("building_mine", "Trivella", mine),
        ("structure_base", "Stazione madre", base), ("icon_lock", "Asteroide bloccato", lock),
    ]
    for name, title, fn in items:
        write('assets/pixelart/%s.txt' % name, title + ' (generato da tools/make_structures.py)', fn(), None, scale=1)
    for k, t in (("energy", "fulmine: niente energia"), ("ammo", "cassa barrata: niente munizioni"),
                 ("wrench", "chiave: usura sotto il 50%"), ("stop", "divieto: struttura ferma"),
                 ("heat", "termometro: surriscaldata, manca l'acqua")):
        write('assets/pixelart/icon_%s.txt' % k, t, icon(k), None, scale=1)

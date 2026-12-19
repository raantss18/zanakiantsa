"""Dessins propres à Zanaka (ADR 0130), pour les leçons qu'aucune image Twemoji ne montre.

Même format que assets/art (feuille 36 × 36, formes pleines : path, circle, ellipse, rotation par forme) : l'app les
trace au crayon puis les colore (ADR 0127). L'ordre des formes est l'ordre du tracé : du fond vers les détails.
Usage (depuis la racine du dépôt) : python3 -I tool/dessins_zanaka.py  →  app/assets/art/zk-*.svg
"""
import math
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / 'app' / 'assets' / 'art'
INK = '#3A3F3C'


def rect(x, y, w, h, fill, r=0, rot=None):
    """Un rectangle (coins arrondis de rayon r) en chemin, avec rotation facultative (angle, cx, cy)."""
    if r:
        d = (f'M{x + r:g} {y:g}h{w - 2 * r:g}a{r:g} {r:g} 0 0 1 {r:g} {r:g}v{h - 2 * r:g}a{r:g} {r:g} 0 0 1 {-r:g} {r:g}'
             f'h{-(w - 2 * r):g}a{r:g} {r:g} 0 0 1 {-r:g} {-r:g}v{-(h - 2 * r):g}a{r:g} {r:g} 0 0 1 {r:g} {-r:g}z')
    else:
        d = f'M{x:g} {y:g}h{w:g}v{h:g}h{-w:g}z'
    return path(d, fill, rot)


def path(d, fill, rot=None):
    t = f' transform="rotate({rot[0]:g} {rot[1]:g} {rot[2]:g})"' if rot else ''
    return f'<path fill="{fill}" d="{d}"{t}/>'


def circle(cx, cy, r, fill):
    return f'<circle fill="{fill}" cx="{cx:g}" cy="{cy:g}" r="{r:g}"/>'


def ellipse(cx, cy, rx, ry, fill, rot=None):
    t = f' transform="rotate({rot[0]:g} {rot[1]:g} {rot[2]:g})"' if rot else ''
    return f'<ellipse fill="{fill}" cx="{cx:g}" cy="{cy:g}" rx="{rx:g}" ry="{ry:g}"{t}/>'


def svg(name, shapes):
    body = ''.join(shapes)
    (OUT / f'zk-{name}.svg').write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 36 36">{body}</svg>\n')


def pt(cx, cy, r, deg):
    a = math.radians(deg)
    return cx + r * math.cos(a), cy + r * math.sin(a)


def sector(cx, cy, r0, r1, a0, a1):
    """Une part d'anneau entre les rayons r0 et r1, des angles a0 à a1 (degrés, sens des aiguilles d'une montre)."""
    (x0, y0), (x1, y1) = pt(cx, cy, r1, a0), pt(cx, cy, r1, a1)
    (x2, y2), (x3, y3) = pt(cx, cy, r0, a1), pt(cx, cy, r0, a0)
    f = lambda v: f'{v:.2f}'.rstrip('0').rstrip('.')
    return (f'M{f(x0)} {f(y0)}A{r1:g} {r1:g} 0 0 1 {f(x1)} {f(y1)}L{f(x2)} {f(y2)}'
            f'A{r0:g} {r0:g} 0 0 0 {f(x3)} {f(y3)}z')


# Drapeau de Madagascar : bande blanche verticale côté mât, puis rouge en haut et vert en bas (Constitution de 2010,
# art. 4 ; proportions 2 : 3). Un liseré gris fait voir le blanc sur la feuille blanche.
svg('drapeau-mg', [
    rect(1, 6.5, 34, 23, '#99AAB5', r=1.2),
    rect(2, 7.5, 11, 21, '#FFFFFF'),
    rect(13, 7.5, 21, 10.5, '#FC3D32'),
    rect(13, 18, 21, 10.5, '#007E3A'),
])

# Valiha : un tube de bambou, des cordes tout autour sur de petits chevalets, des nœuds du bambou aux deux bouts.
R = (-35, 18, 18)
svg('valiha', [
    rect(13.5, 1, 9, 34, '#D9B26A', r=4.5, rot=R),
    rect(13.5, 4, 9, 1.4, '#A47A33', rot=R),
    rect(13.5, 30.6, 9, 1.4, '#A47A33', rot=R),
    *[rect(x, 6, 0.45, 24, '#5B4521', rot=R) for x in (15.2, 16.9, 18.6, 20.3)],
    *[rect(x - 0.5, 9 + (i % 3) * 5, 1.4, 1, '#8B5E2B', rot=R) for i, x in enumerate((15.2, 16.9, 18.6, 20.3))],
])

# Kabosy : une petite guitare à caisse en forme de boîte, un manche avec quelques frettes, des cordes pincées.
R = (-40, 18, 18)
svg('kabosy', [
    rect(16.6, 1, 4.4, 5, '#6B4423', r=1, rot=R),
    rect(17, 5, 3.6, 18, '#8B5A2B', rot=R),
    rect(11.5, 20, 14.6, 14, '#C68642', r=3, rot=R),
    circle(18.8, 25.5, 2.4, '#4A2C12'),
    *[rect(17, y, 3.6, 0.5, '#E6E7E8', rot=R) for y in (9, 12, 15, 18)],
    rect(15.5, 30.2, 6.6, 1.2, '#4A2C12', rot=R),
    *[rect(x, 3, 0.3, 28, '#F5F0E1', rot=R) for x in (17.6, 18.5, 19.4, 20.3)],
])

# Symbole de la radioactivité (trèfle) : disque jaune, rond central et trois pales noires.
svg('radioactivite', [
    circle(18, 18, 17, '#FFCC4D'),
    circle(18, 18, 2.6, '#292F33'),
    *[path(sector(18, 18, 4, 14, a - 30, a + 30), '#292F33') for a in (-150, -30, 90)],
])

# Neurone : corps cellulaire et son noyau, dendrites, axone entouré de gaines, terminaisons vers le neurone suivant.
svg('neurone', [
    *[rect(8.5, 9.4, 9, 1.4, '#E88AA4', r=0.7, rot=(a, 9, 10)) for a in (-160, -125, -90, -55, 135, 175)],
    ellipse(9, 10, 5.5, 5, '#F4A6B8'),
    circle(9, 10, 2.1, '#A0527A'),
    rect(12, 9.3, 23, 1.4, '#E88AA4', rot=(43, 12, 10)),
    *[ellipse(15.6 + i * 3.6, 13.4 + i * 3.4, 1.9, 1.2, '#FFE08A', rot=(43, 15.6 + i * 3.6, 13.4 + i * 3.4))
      for i in range(3)],
    *[rect(28.5, 25.8, 5.5, 1, '#E88AA4', rot=(a, 28.5, 26.3)) for a in (5, 45, 85)],
    *[circle(x, y, 1.2, '#C2185B') for x, y in (pt(28.5, 26.3, 5.8, 5), pt(28.5, 26.3, 5.8, 45), pt(28.5, 26.3, 5.8, 85))],
])

# Cerveau vu de côté : les deux grandes masses, quelques plis, le cervelet et le tronc cérébral vers la moelle.
svg('cerveau', [
    rect(18.5, 24, 3.4, 10, '#E3A3B0', r=1.5),
    ellipse(24, 24.5, 6, 4, '#E58FA3'),
    path('M4 17c0-8 6-13 14-13s15 5 15 12c0 5-3 8-8 8H11c-4 0-7-3-7-7z', '#F7B8C6'),
    *[rect(x, y, w, 0.9, '#D46A86', r=0.45, rot=(a, x, y)) for x, y, w, a in
      ((8, 12, 7, -20), (15, 8.5, 8, 10), (24, 11, 6, 30), (7, 18, 9, 5), (17, 15, 9, -10), (26, 18, 5, 40))],
])

# Urne de vote : une boîte transparente, une fente, un bulletin qu'on glisse (liseré gris : blanc sur blanc).
svg('urne', [
    rect(5, 14, 26, 19, '#BBDDF5', r=1.5),
    rect(5, 11, 26, 4, '#55ACEE', r=1),
    rect(12, 12.4, 12, 1.2, '#1C4D74'),
    rect(13, 2, 10, 10.8, '#99AAB5', r=0.6, rot=(-8, 18, 8)),
    rect(13.6, 2.6, 8.8, 9.9, '#FFFFFF', rot=(-8, 18, 8)),
    rect(15, 5, 6, 0.8, '#99AAB5', rot=(-8, 18, 8)),
    rect(15, 7.4, 4.5, 0.8, '#99AAB5', rot=(-8, 18, 8)),
    rect(9, 26, 18, 2.4, '#55ACEE', r=1.2),
])

# Fraction : un disque partagé en 4 parts égales, 3 colorées (trois quarts) ; liseré gris pour la part blanche.
def part(cx, cy, r, a0, a1):
    (x0, y0), (x1, y1) = pt(cx, cy, r, a0), pt(cx, cy, r, a1)
    return f'M{cx:g} {cy:g}L{x0:.2f} {y0:.2f}A{r:g} {r:g} 0 0 1 {x1:.2f} {y1:.2f}z'


svg('fraction', [
    circle(18, 18, 16, '#99AAB5'),
    circle(18, 18, 15, '#FFFFFF'),
    *[path(part(18, 18, 15, a, a + 90), '#F4900C') for a in (-90, 0, 90)],
    rect(17.5, 3, 1, 30, '#66757F'),
    rect(3, 17.5, 30, 1, '#66757F'),
])

# Motif qui grandit : 1, 3, puis 5 carrés ; en bleu ce qui était déjà là, en orange ce qui s'ajoute à chaque étape.
S, B, O = 5.2, '#55ACEE', '#F4900C'
cell = lambda x, y, c: rect(x + 0.25, y + 0.25, S - 0.5, S - 0.5, c, r=0.7)
Y = 20.6
svg('motif-grandit', [
    cell(1.5, Y, B),
    cell(8.5, Y, B), cell(8.5 + S, Y, O), cell(8.5, Y - S, O),
    cell(20.2, Y, B), cell(20.2 + S, Y, B), cell(20.2, Y - S, B),
    cell(20.2 + 2 * S, Y, O), cell(20.2, Y - 2 * S, O),
])

# Nombres premiers : 12 points se rangent en rectangle (3 × 4) ; 7 points ne se rangent qu'en une seule ligne.
svg('premiers', [
    *[circle(11.7 + c * 4.2, 5 + r * 4.2, 1.6, '#55ACEE') for r in range(3) for c in range(4)],
    *[circle(5.4 + i * 4.2, 27, 1.6, '#F4900C') for i in range(7)],
])

# Phrase complexe : une proposition principale (bleue) et une subordonnée (orange) accrochée dessous ; des mots.
words = lambda x, y, ws: [rect(x + sum(ws[:i]) + i * 1.2, y, w, 1.6, '#FFFFFF', r=0.8) for i, w in enumerate(ws)]
svg('propositions', [
    rect(2, 6, 32, 8, '#55ACEE', r=2),
    *words(4.5, 9.2, [6, 8, 5, 7]),
    rect(10, 13, 3, 10, '#1C6399'),
    rect(8, 22, 24, 8, '#F4900C', r=2),
    *words(10.5, 25.2, [5, 9, 5]),
])

# Connecteur logique : deux idées (deux blocs) reliées par un mot-pont qui dit le lien (flèche).
svg('connecteur', [
    rect(1, 10, 13, 16, '#55ACEE', r=2),
    *[rect(3, y, w, 1.6, '#FFFFFF', r=0.8) for y, w in ((14, 9), (17.6, 6), (21.2, 8))],
    rect(22, 10, 13, 16, '#77B255', r=2),
    *[rect(27, y, w, 1.6, '#FFFFFF', r=0.8) for y, w in ((14, 6), (17.6, 6), (21.2, 4))],
    rect(11, 16.3, 11, 3.4, '#F4900C', r=1),
    path('M20 12.5L27 18L20 23.5z', '#F4900C'),
])

# Droite graduée : graduations, une flèche vers la droite, un intervalle (vert) et un point repéré (rouge).
svg('droite-graduee', [
    rect(1.5, 17.4, 30, 1.2, INK),
    rect(14, 16.6, 10, 2.8, '#5C913B', r=1.4),
    path('M30 14.5L35 18L30 21.5z', INK),
    *[rect(x, 13.5, 1, 9, INK) for x in (4, 14, 24)],
    *[rect(x, 15.8, 0.7, 4.4, INK) for x in (6.15, 8.15, 10.15, 12.15, 16.15, 18.15, 20.15, 22.15, 26.15, 28.15)],
    circle(19, 18, 2.2, '#DD2E44'),
])

print('écrit', ', '.join(sorted(p.name for p in OUT.glob('zk-*.svg'))))

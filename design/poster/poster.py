"""Poster de la collaboration Zanaka × B-Fianarana (demande d'Antsa du 2026-12-12).

Format portrait des réseaux sociaux, 1080 × 1350, rendu aussi à ×2 pour l'impression. Images : captures de l'app
(émulateur au format SM-X135G, 2026-12-11 et 2026-12-12, dans img/), logo-texte de design/logo, code QR du site,
logo de B-Fianarana (photo de sa page Facebook, découpée, img/b-fianarana-logo.png ; ajouté à la demande d'Antsa).
Polices de l'app (SIL OFL). Usage (depuis design/poster/) : python3 -I poster.py
"""
import subprocess
import tempfile

from PIL import Image, ImageDraw, ImageFilter, ImageFont

FONTS = '../../app/assets/fonts/'
INK, VIOLET, TEAL, PINK, YELLOW, ORANGE = '#2A1F5C', '#5B4BA6', '#1FA3B2', '#E6337A', '#F7B42C', '#C77D00'
PAPER, LINE, MARGIN = '#FFFDF6', '#C9D6F0', '#E8A0A0'
BF_DARK, BF_TEAL = '#292929', '#5BE2E6'  # couleurs du logo de B-Fianarana


def svg(path, width):
    """Un SVG en image RGBA de [width] pixels de large (rsvg-convert)."""
    with tempfile.NamedTemporaryFile(suffix='.png') as f:
        subprocess.run(['rsvg-convert', '-w', str(width), path, '-o', f.name], check=True)
        return Image.open(f.name).convert('RGBA')


def poster(k):
    W, H = 1080 * k, 1350 * k
    font = lambda name, size: ImageFont.truetype(FONTS + name, size * k)
    fredoka = lambda s: font('Fredoka-Bold.ttf', s)
    andika = lambda s: font('Andika-Regular.ttf', s)
    script = lambda s: font('PlaywriteFR-Regular.ttf', s)

    im = Image.new('RGBA', (W, H), PAPER)
    d = ImageDraw.Draw(im)
    # Papier Seyès et marge rouge, comme les pages de cours de l'app et le site.
    for y in range(0, H, 32 * k):
        d.line([(0, y), (W, y)], fill=LINE, width=k)
    d.rectangle([86 * k, 0, 89 * k, H], fill=MARGIN)

    def paste(img, x, y, shadow=True, radius=22):
        mask = Image.new('L', img.size, 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.size[0] - 1, img.size[1] - 1], radius=radius * k, fill=255)
        if shadow:
            sh = Image.new('RGBA', (img.size[0] + 40 * k, img.size[1] + 40 * k), (0, 0, 0, 0))
            ImageDraw.Draw(sh).rounded_rectangle([20 * k, 26 * k, img.size[0] + 20 * k, img.size[1] + 26 * k], radius=radius * k, fill=(42, 31, 92, 60))
            sh = sh.filter(ImageFilter.GaussianBlur(9 * k))
            im.alpha_composite(sh, (x - 20 * k, y - 20 * k))
        im.paste(img, (x, y), mask)

    def text(xy, s, f, fill=INK, anchor='la', spacing=6, align='left'):
        d.multiline_text((xy[0] * k, xy[1] * k), s, font=f, fill=fill, anchor=anchor, spacing=spacing * k, align=align)

    # En-tête : Zanaka × B-Fianarana.
    logo = svg('../logo/wordmark.svg', 270 * k)
    im.alpha_composite(logo, (110 * k, 28 * k))
    text((402, 112), '×', fredoka(66), VIOLET)
    bf = Image.open('img/b-fianarana-logo.png').convert('RGBA')
    bw = 520
    bf = bf.resize((bw * k, round(bf.size[1] * bw * k / bf.size[0])), Image.LANCZOS)
    badge = Image.new('RGBA', (bf.size[0] + 36 * k, bf.size[1] + 28 * k), BF_DARK)
    badge.paste(bf, (18 * k, 14 * k))
    paste(badge, 462 * k, 50 * k, radius=20)

    # Titre et chapeau.
    text((120, 236), 'Chaque leçon commence', fredoka(72), INK)
    d.text((120 * k, 316 * k), 'par un dessin', font=fredoka(72), fill=PINK)
    text((120 + d.textlength('par un dessin', font=fredoka(72)) / k, 316), '.', fredoka(72), INK)
    # L'apport de B-Fianarana, mis en avant : un bandeau aux couleurs de son logo.
    bx0, by0, bx1, by1 = 110, 410, 1030, 612
    d.rounded_rectangle([bx0 * k, by0 * k, bx1 * k, by1 * k], radius=26 * k, fill=BF_DARK)
    text((bx0 + 34, by0 + 22), "Ce que B-Fianarana apporte à Zanaka", fredoka(34), BF_TEAL)
    cols = [('Sa méthode', "un objet du quotidien\nse dessine, puis la notion"),
            ('501 leçons', "de la maternelle au lycée,\ntoutes commencent ainsi"),
            ('Apprendre autrement', "voir, comprendre,\npuis essayer soi-même")]
    cw = (bx1 - bx0 - 68) / 3
    for i, (head, body) in enumerate(cols):
        cx = bx0 + 34 + i * cw
        if i:
            d.line([((cx - 14) * k, (by0 + 82) * k), ((cx - 14) * k, (by1 - 22) * k)], fill='#4A4A4A', width=2 * k)
        text((cx, by0 + 76), head, fredoka(30), 'white')
        text((cx, by0 + 118), body, andika(21), '#D8D8D8', spacing=4)

    # Les trois étapes du dessin (captures de la leçon « Les étapes de la vie »).
    labels = ['le crayon trace', 'la couleur arrive', "l'idée prend forme"]
    y, sw = 640, 330
    for i, label in enumerate(labels):
        step = Image.open(f'img/etape{i + 1}.png').convert('RGBA')
        step = step.resize((sw * k, round(step.size[1] * sw * k / step.size[0])), Image.LANCZOS)
        paste(step, 132 * k, y * k)
        h = step.size[1] // k
        # Pastille numérotée à cheval sur la marge.
        cx, cy = 132, y + h // 2
        d.ellipse([(cx - 34) * k, (cy - 34) * k, (cx + 34) * k, (cy + 34) * k], fill='white')
        d.ellipse([(cx - 29) * k, (cy - 29) * k, (cx + 29) * k, (cy + 29) * k], fill=YELLOW)
        text((cx, cy + 2), str(i + 1), fredoka(36), INK, anchor='mm')
        y += h + 14

    # Les légendes sous les cartes (posées sur les cartes, elles cachaient le poussin et la poule).
    text((120, y + 2), '  ·  '.join(f'{i + 1} {l}' for i, l in enumerate(labels)), fredoka(19), VIOLET)
    steps_end = y + 30

    # La tablette : la leçon, l'exemple résolu sous les yeux.
    shot = Image.open('img/lecon.png').convert('RGBA')
    tw = 262
    shot = shot.resize((tw * k, round(shot.size[1] * tw * k / shot.size[0])), Image.LANCZOS)
    mask = Image.new('L', shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, shot.size[0] - 1, shot.size[1] - 1], radius=26 * k, fill=255)
    frame = Image.new('RGBA', (shot.size[0] + 28 * k, shot.size[1] + 28 * k), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle([0, 0, frame.size[0] - 1, frame.size[1] - 1], radius=40 * k, fill=INK)
    frame.paste(shot, (14 * k, 14 * k), mask)
    frame = frame.rotate(-2.5, resample=Image.BICUBIC, expand=True)
    sh = Image.new('RGBA', (frame.size[0] + 60 * k, frame.size[1] + 60 * k), (0, 0, 0, 0))
    sh.paste((42, 31, 92, 90), (30 * k, 42 * k), frame.split()[3])
    sh = sh.filter(ImageFilter.GaussianBlur(14 * k))
    fx, fy = W - frame.size[0] - 70 * k, 636 * k
    im.alpha_composite(sh, (fx - 30 * k, fy - 30 * k))
    im.alpha_composite(frame, (fx, fy))
    text((fx / k + frame.size[0] / k / 2, fy / k + frame.size[1] / k + 6), "Puis l'enfant essaie à son tour,\nl'exemple sous les yeux.", script(19), VIOLET, anchor='ma', spacing=10, align='center')

    # Ce qu'il faut savoir.
    # Dans la colonne de gauche, sous les étapes : la droite est à la tablette.
    x, y = 120, steps_end + 8
    for label, color in [('Hors ligne', ORANGE), ('Gratuit, sans pub, sans compte', VIOLET)]:
        w = d.textlength(label, font=fredoka(24)) / k + 36
        if x + w > 700:
            x, y = 120, y + 56
        d.rounded_rectangle([x * k, y * k, (x + w) * k, (y + 46) * k], radius=23 * k, fill=color)
        text((x + w / 2, y + 24), label, fredoka(24), 'white', anchor='mm')
        x += w + 12

    # Pied : code QR du site, adresse, crédit.
    qr = svg('../../app/assets/logo/qr-site.svg', 100 * k)
    d.rounded_rectangle([118 * k, 1222 * k, 234 * k, 1338 * k], radius=16 * k, fill='white', outline='#D8D2EC', width=2 * k)
    im.alpha_composite(qr, (126 * k, 1230 * k))
    text((258, 1226), 'raantss18.github.io/zanakiantsa', fredoka(29), TEAL)
    text((258, 1268), "Zanaka, l'application pour apprendre un peu chaque jour, sur Android.\nMéthode des leçons dessinées : B-Fianarana, « Apprendre autrement ».", andika(22), INK, spacing=5)
    return im.convert('RGB')


for k, name in [(1, 'zanaka-b-fianarana.png'), (2, 'zanaka-b-fianarana-impression.png')]:
    poster(k).save(name, optimize=True)
    print('écrit', name)

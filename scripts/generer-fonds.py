#!/usr/bin/env python3
"""Fonds d'écran T2OS dessinés par programme (aucune IA) à partir du logo.

Usage : python3 generer-fonds.py <logo.png> <dossier de sortie>
Produit des fonds 1920x1080 (et 3840x2160 pour le premier) :
  t2os-fond.png        réseau de nœuds reliés, sans logo (fond par défaut)
  t2os-reseau.png      le même avec le logo
  t2os-hexagones.png   nid d'abeilles qui s'estompe, quelques cellules allumées
  t2os-ondes.png       hexagones concentriques autour du logo
  t2os-nuit.png        sobre : logo seul sur fond nuit
  t2os-topographie.png courbes de niveau
  t2os-circuit.png     pistes de circuit imprimé
  t2os-code.png        colonnes hexadécimales discrètes
  t2os-aurore.png      halos de couleur flous
Tout est déterministe (graine fixe) : même résultat à chaque construction.
"""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

NUIT = (18, 17, 16)
NUIT_CHAUDE = (31, 29, 26)
CREME = (240, 230, 212)
AMBRE = (245, 235, 218)
GRIS = (110, 102, 88)
SS = 2  # suréchantillonnage pour lisser les traits


def degrade(w, h, haut, bas, centre=None):
    """Dégradé vertical + vignettage radial."""
    img = Image.new("RGB", (w, h))
    px = img.load()
    cx, cy = centre or (w * 0.62, h * 0.45)
    rmax = math.hypot(w, h) * 0.7
    for y in range(h):
        t = y / (h - 1)
        base = [haut[i] + (bas[i] - haut[i]) * t for i in range(3)]
        for x in range(0, w):
            d = min(1.0, math.hypot(x - cx, y - cy) / rmax)
            v = 1.0 - 0.55 * d * d
            px[x, y] = tuple(int(c * v) for c in base)
    return img


def logo_alpha(logo, taille):
    """Masque du logo (traits noirs du PNG → opacité)."""
    g = logo.convert("L").resize((taille, taille), Image.LANCZOS)
    return g.point(lambda v: 0 if v > 200 else min(255, int((200 - v) * 1.4)))


def coller_logo(img, logo, taille, centre, couleur, opacite=1.0, lueur=0):
    a = logo_alpha(logo, taille)
    if opacite < 1:
        a = a.point(lambda v: int(v * opacite))
    x, y = int(centre[0] - taille / 2), int(centre[1] - taille / 2)
    if lueur:
        halo = Image.new("L", img.size, 0)
        halo.paste(a, (x, y))
        halo = halo.filter(ImageFilter.GaussianBlur(lueur))
        img.paste(Image.new("RGB", img.size, AMBRE), (0, 0), halo.point(lambda v: int(v * 0.55)))
    img.paste(Image.new("RGB", (taille, taille), couleur), (x, y), a)


def lueur(img, calque, rayon, force=1.0):
    """Ajoute un calque lumineux flouté (effet néon) en mode « éclaircir »."""
    flou = calque.filter(ImageFilter.GaussianBlur(rayon))
    if force != 1.0:
        flou = flou.point(lambda v: min(255, int(v * force)))
    return ImageChops.add(ImageChops.add(img, flou), calque)


def fond_reseau(logo, w, h, graine=7, avec_logo=True):
    rnd = random.Random(graine)
    img = degrade(w, h, NUIT_CHAUDE, NUIT)
    W, H = w * SS, h * SS
    lignes = Image.new("RGB", (W, H), (0, 0, 0))
    d = ImageDraw.Draw(lignes)
    pts = [(rnd.uniform(-0.05, 1.05) * W, rnd.uniform(-0.05, 1.05) * H) for _ in range(150)]
    seuil = 0.13 * W
    for i, (x1, y1) in enumerate(pts):
        for x2, y2 in pts[i + 1:]:
            dist = math.hypot(x2 - x1, y2 - y1)
            if dist < seuil:
                k = 1 - dist / seuil
                c = tuple(int(v * k * 0.45) for v in GRIS)
                d.line((x1, y1, x2, y2), fill=c, width=SS)
    noeuds = Image.new("RGB", (W, H), (0, 0, 0))
    dn = ImageDraw.Draw(noeuds)
    for x, y in pts:
        r = rnd.choice((2, 2, 3, 4)) * SS
        allume = rnd.random() < 0.12
        c = AMBRE if allume else tuple(int(v * 0.7) for v in CREME)
        if rnd.random() < 0.5:
            dn.ellipse((x - r, y - r, x + r, y + r), fill=c)
        else:
            dn.ellipse((x - r, y - r, x + r, y + r), outline=c, width=SS)
    lignes = lignes.resize((w, h), Image.LANCZOS)
    noeuds = noeuds.resize((w, h), Image.LANCZOS)
    img = ImageChops.add(img, lignes)
    img = lueur(img, noeuds, 6 * w / 1920, 1.3)
    if avec_logo:
        t = int(h * 0.42)
        coller_logo(img, logo, t, (w * 0.64, h * 0.47), CREME, lueur=int(18 * w / 1920))
    return img


def hexagone(cx, cy, r, rot=0.0):
    return [(cx + r * math.cos(math.radians(60 * k + rot)), cy + r * math.sin(math.radians(60 * k + rot))) for k in range(6)]


def fond_hexagones(logo, w, h, graine=11):
    rnd = random.Random(graine)
    img = degrade(w, h, (25, 23, 20), NUIT, centre=(w * 0.5, h * 0.5))
    W, H = w * SS, h * SS
    calque = Image.new("RGB", (W, H), (0, 0, 0))
    allume = Image.new("RGB", (W, H), (0, 0, 0))
    d, da = ImageDraw.Draw(calque), ImageDraw.Draw(allume)
    r = 46 * SS * w / 1920
    dx, dy = r * 1.5, r * math.sqrt(3)
    cx0, cy0 = W * 0.5, H * 0.5
    col = 0
    x = -r
    while x < W + r:
        y = -r + (dy / 2 if col % 2 else 0)
        while y < H + r:
            dist = math.hypot(x - cx0, y - cy0) / math.hypot(cx0, cy0)
            k = max(0.0, 1.0 - dist * 1.15)
            if k > 0.02:
                c = tuple(int(v * 0.5 * k) for v in GRIS)
                d.polygon(hexagone(x, y, r * 0.94), outline=c, width=SS)
                if rnd.random() < 0.045 * k + 0.004:
                    ca = tuple(int(v * (0.35 + 0.65 * k)) for v in AMBRE)
                    da.polygon(hexagone(x, y, r * 0.94), outline=ca, width=2 * SS)
            y += dy
        x += dx
        col += 1
    calque = calque.resize((w, h), Image.LANCZOS)
    allume = allume.resize((w, h), Image.LANCZOS)
    img = ImageChops.add(img, calque)
    img = lueur(img, allume, 8 * w / 1920, 1.4)
    coller_logo(img, logo, int(h * 0.36), (w * 0.5, h * 0.5), CREME, lueur=int(16 * w / 1920))
    return img


def fond_ondes(logo, w, h):
    img = degrade(w, h, (22, 20, 17), NUIT, centre=(w * 0.5, h * 0.52))
    W, H = w * SS, h * SS
    calque = Image.new("RGB", (W, H), (0, 0, 0))
    d = ImageDraw.Draw(calque)
    cx, cy = W * 0.5, H * 0.52
    for i in range(1, 26):
        r = (150 + i * i * 9) * SS * w / 1920
        k = max(0.0, 1 - i / 26)
        c = tuple(int(AMBRE[j] * k * 0.55 + GRIS[j] * (1 - k) * 0.25) for j in range(3))
        d.polygon(hexagone(cx, cy, r, rot=30 + i * 2.2), outline=c, width=max(1, int((3 - i / 10) * SS)))
    calque = calque.resize((w, h), Image.LANCZOS)
    img = lueur(img, calque, 5 * w / 1920, 1.1)
    coller_logo(img, logo, int(h * 0.30), (w * 0.5, h * 0.52), CREME, lueur=int(20 * w / 1920))
    return img


def fond_nuit(logo, w, h):
    img = degrade(w, h, (31, 29, 26), (16, 15, 13), centre=(w * 0.5, h * 0.5))
    coller_logo(img, logo, int(h * 0.30), (w * 0.5, h * 0.5), CREME, opacite=0.92, lueur=int(10 * w / 1920))
    return img


def bruit_lisse(w, h, cellules, graine):
    """Bruit doux : petite image aléatoire agrandie puis floutée (sans numpy)."""
    rnd = random.Random(graine)
    cw, ch = cellules, max(2, int(cellules * h / w))
    petit = Image.new("L", (cw, ch))
    petit.putdata([rnd.randint(0, 255) for _ in range(cw * ch)])
    return petit.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(w / 160))


def fond_topographie(logo, w, h, graine=23):
    """Courbes de niveau, comme une carte topographique."""
    img = degrade(w, h, (25, 23, 20), NUIT, centre=(w * 0.5, h * 0.5))
    pas = 14
    niveaux = bruit_lisse(w, h, 9, graine).point(lambda v: (v // pas) * pas)
    traits = niveaux.filter(ImageFilter.FIND_EDGES).point(lambda v: 255 if v > 0 else 0)
    traits = traits.filter(ImageFilter.GaussianBlur(0.6))
    gris = Image.new("RGB", (w, h), tuple(int(c * 0.55) for c in GRIS))
    img.paste(gris, (0, 0), traits)
    # une courbe sur cinq en ambre
    fortes = niveaux.point(lambda v: 255 if (v // pas) % 5 == 0 else 0).filter(ImageFilter.FIND_EDGES)
    fortes = fortes.point(lambda v: 255 if v > 0 else 0).filter(ImageFilter.GaussianBlur(0.8))
    ambre = Image.new("RGB", (w, h), tuple(int(c * 0.7) for c in AMBRE))
    img.paste(ambre, (0, 0), fortes)
    coller_logo(img, logo, int(h * 0.30), (w * 0.5, h * 0.5), CREME, lueur=int(18 * w / 1920))
    return img


def fond_circuit(logo, w, h, graine=31):
    """Pistes de circuit imprimé à 45°, pastilles aux extrémités."""
    rnd = random.Random(graine)
    img = degrade(w, h, (22, 20, 17), NUIT, centre=(w * 0.5, h * 0.5))
    W, H = w * SS, h * SS
    calque = Image.new("RGB", (W, H), (0, 0, 0))
    vives = Image.new("RGB", (W, H), (0, 0, 0))
    d, dv = ImageDraw.Draw(calque), ImageDraw.Draw(vives)
    g = 24 * SS * w / 1920
    dirs = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    cx, cy = W / 2, H / 2
    for _ in range(170):
        x = round(rnd.uniform(0, W) / g) * g
        y = round(rnd.uniform(0, H) / g) * g
        if math.hypot(x - cx, y - cy) < H * 0.22:
            continue
        k = rnd.randrange(8)
        pts = [(x, y)]
        for _ in range(rnd.randint(3, 9)):
            if rnd.random() < 0.35:
                k = (k + rnd.choice((1, -1))) % 8
            n = rnd.randint(1, 5)
            x, y = x + dirs[k][0] * g * n, y + dirs[k][1] * g * n
            pts.append((x, y))
        vive = rnd.random() < 0.1
        dd, c = (dv, AMBRE) if vive else (d, tuple(int(v * 0.5) for v in GRIS))
        dd.line(pts, fill=c, width=int(2 * SS), joint="curve")
        for px, py in (pts[0], pts[-1]):
            r = 4 * SS
            dd.ellipse((px - r, py - r, px + r, py + r), outline=c, width=SS * 2)
    calque = calque.resize((w, h), Image.LANCZOS)
    vives = vives.resize((w, h), Image.LANCZOS)
    img = ImageChops.add(img, calque)
    img = lueur(img, vives, 5 * w / 1920, 1.3)
    coller_logo(img, logo, int(h * 0.32), (w * 0.5, h * 0.5), CREME, lueur=int(18 * w / 1920))
    return img


def fond_code(logo, w, h, police, graine=41):
    """Colonnes de caractères hexadécimaux qui s'estompent (discret)."""
    from PIL import ImageFont
    rnd = random.Random(graine)
    img = degrade(w, h, (18, 17, 15), (10, 9, 8), centre=(w * 0.5, h * 0.5))
    taille = int(18 * w / 1920)
    f = ImageFont.truetype(police, taille)
    d = ImageDraw.Draw(img)
    pas_x, pas_y = int(taille * 1.25), int(taille * 1.35)
    for col in range(0, w, pas_x):
        debut = rnd.uniform(-0.3, 1.0) * h
        long = rnd.uniform(0.15, 0.6) * h
        for row in range(0, h, pas_y):
            t = (row - debut) / long
            if not 0 <= t <= 1:
                continue
            v = (1 - t) ** 2
            tete = t < 0.04
            base = AMBRE if (tete and rnd.random() < 0.6) else GRIS
            c = tuple(int(x * (1.0 if tete else 0.75 * v)) for x in base)
            d.text((col, row), rnd.choice("0123456789ABCDEF"), font=f, fill=c)
    halo = Image.new("L", (w, h), 0)
    ImageDraw.Draw(halo).ellipse((w * 0.5 - h * 0.32, h * 0.18, w * 0.5 + h * 0.32, h * 0.82), fill=210)
    img.paste(Image.new("RGB", (w, h), (10, 9, 8)), (0, 0), halo.filter(ImageFilter.GaussianBlur(h * 0.08)))
    coller_logo(img, logo, int(h * 0.30), (w * 0.5, h * 0.5), CREME, lueur=int(16 * w / 1920))
    return img


def fond_aurore(logo, w, h, graine=53):
    """Halos de couleur flous, style moderne et calme."""
    rnd = random.Random(graine)
    img = Image.new("RGB", (w, h), (14, 13, 12))
    couleurs = [(245, 235, 218), (120, 100, 70), (90, 70, 55), (140, 125, 100)]
    for i in range(7):
        calque = Image.new("L", (w, h), 0)
        cx, cy = rnd.uniform(0.1, 0.9) * w, rnd.uniform(0.2, 1.0) * h
        rx, ry = rnd.uniform(0.2, 0.45) * w, rnd.uniform(0.15, 0.35) * h
        ImageDraw.Draw(calque).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=rnd.randint(70, 130))
        calque = calque.filter(ImageFilter.GaussianBlur(w * 0.08))
        img.paste(Image.new("RGB", (w, h), couleurs[i % len(couleurs)]), (0, 0), calque)
    coller_logo(img, logo, int(h * 0.28), (w * 0.5, h * 0.48), CREME, opacite=0.95, lueur=int(8 * w / 1920))
    return img


def main():
    logo = Image.open(sys.argv[1])
    sortie = sys.argv[2].rstrip("/")
    police = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
    w, h = 1920, 1080
    # Fond par défaut : le réseau seul, sans logo (les autres fonds, avec logo, restent au choix)
    fond_reseau(logo, w, h, avec_logo=False).save(f"{sortie}/t2os-fond.png", optimize=True)
    fond_reseau(logo, 3840, 2160, avec_logo=False).save(f"{sortie}/t2os-fond-4k.png", optimize=True)
    fond_reseau(logo, w, h).save(f"{sortie}/t2os-reseau.png", optimize=True)
    fond_reseau(logo, 3840, 2160).save(f"{sortie}/t2os-reseau-4k.png", optimize=True)
    fond_hexagones(logo, w, h).save(f"{sortie}/t2os-hexagones.png", optimize=True)
    fond_ondes(logo, w, h).save(f"{sortie}/t2os-ondes.png", optimize=True)
    fond_nuit(logo, w, h).save(f"{sortie}/t2os-nuit.png", optimize=True)
    fond_topographie(logo, w, h).save(f"{sortie}/t2os-topographie.png", optimize=True)
    fond_circuit(logo, w, h).save(f"{sortie}/t2os-circuit.png", optimize=True)
    fond_code(logo, w, h, police).save(f"{sortie}/t2os-code.png", optimize=True)
    fond_aurore(logo, w, h).save(f"{sortie}/t2os-aurore.png", optimize=True)


if __name__ == "__main__":
    main()

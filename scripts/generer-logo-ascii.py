#!/usr/bin/env python3
"""Logo T2OS pour fastfetch, dessiné géométriquement (pas de rampe de densité).

Usage : python3 generer-logo-ascii.py <sortie.txt> [apercu.png]  (aperçu : Pillow + police Menlo, macOS)
Reprend la géométrie de assets/logo.png : hexagone pointe en haut, six nœuds
(haut, bas-gauche et bas-droite creux ; haut-gauche, haut-droite et bas pleins), disque central avec un petit
cercle et deux arcs. Couleurs fastfetch : $1 = hexagone (ambre), $2 = disque (crème).
Les traits obliques sont tracés avec  _ . - ' ` selon leur hauteur dans la case.
"""
import math
import sys

L, H = 41, 21                       # colonnes, lignes
SUB = 4                             # sous-lignes par caractère pour les obliques
cases = [[(" ", None)] * L for _ in range(H)]


def poser(x, y, c, coul):
    if 0 <= y < H and 0 <= x < L:
        cases[y][x] = (c, coul)


def oblique(x0, y0, x1, y1, coul):
    """Trait peu pentu : y en lignes (décimales), un caractère par colonne."""
    for x in range(min(x0, x1), max(x0, x1) + 1):
        t = (x - x0) / (x1 - x0)
        y = y0 + t * (y1 - y0)
        ligne, frac = int(y), y - int(y)
        c = "'" if frac < 0.25 else "-" if frac < 0.6 else "." if frac < 0.85 else "_"
        if c == "_":
            ligne, c = ligne, "_"
        poser(x, ligne, c, coul)


def vertical(x, y0, y1, coul):
    for y in range(y0, y1 + 1):
        poser(x, y, "|", coul)


def noeud(cx, cy, plein, coul):
    """Nœud de 7 × 3 : creux ( ) ou plein (███)."""
    motif = [" .---. ", "(     )", " '---' "] if not plein else [" .---. ", "(█████)", " '---' "]
    for dy, ligne in enumerate(motif):
        for dx, c in enumerate(ligne):
            if c != " ":
                poser(cx - 3 + dx, cy - 1 + dy, c, coul)


# Sommets de l'hexagone (colonne, ligne)
HAUT, BAS = (20, 1), (20, 19)
HG, HD = (4, 5.5), (36, 5.5)
BG, BD = (4, 14.5), (36, 14.5)
A = "$1"

oblique(7, 3.9, 16, 1.6, A)         # haut → haut-gauche
oblique(24, 1.6, 33, 3.9, A)        # haut → haut-droite
# Arêtes du bas : symétriques de celles du haut (tracées à la main, plus lisibles)
for y, ligne in ((16, "        '-._                 _.-'"),
                 (17, "           '-._           _.-'"),
                 (18, "               '-.     .-'")):
    for x, c in enumerate(ligne):
        if c != " ":
            poser(x, y, c, A)
vertical(4, 7, 13, A)
vertical(36, 7, 13, A)

# Nœuds : haut creux, haut-gauche plein, haut-droite plein, bas-gauche creux, bas-droite creux, bas plein
noeud(20, 1, False, A)
noeud(4, 5, True, A)
noeud(36, 5, True, A)
noeud(4, 15, False, A)
noeud(36, 15, False, A)
noeud(20, 19, True, A)

# Disque central (crème)
D = "$2"
disque = [
    "   .-----.   ",
    " .'   __  '. ",
    "/  .-.  '.  \\",
    "| (   )   ) |",
    "\\  '-'  .   /",
    " '. '--'  .' ",
    "   '-----'   ",
]
for dy, ligne in enumerate(disque):
    for dx, c in enumerate(ligne):
        if c != " ":
            poser(14 + dx, 7 + dy, c, D)


def texte():
    lignes = []
    for rang in cases:
        s, coul = "", None
        for c, k in rang:
            if c != " " and k != coul:
                s += k
                coul = k
            s += c
        lignes.append(s.rstrip())
    return "\n".join(lignes) + "\n"


def apercu(chemin):
    from PIL import Image, ImageDraw, ImageFont
    police = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 20)
    cw, ch = 12, 24
    img = Image.new("RGB", (L * cw + 40, H * ch + 40), (18, 17, 16))
    d = ImageDraw.Draw(img)
    couleurs = {"$1": (245, 235, 218), "$2": (240, 230, 212)}
    for y, rang in enumerate(cases):
        for x, (c, k) in enumerate(rang):
            if c != " ":
                d.text((20 + x * cw, 20 + y * ch), c, font=police, fill=couleurs[k])
    img.save(chemin)


if __name__ == "__main__":
    with open(sys.argv[1], "w", encoding="utf-8") as f:
        f.write(texte())
    if len(sys.argv) > 2:
        apercu(sys.argv[2])

#!/usr/bin/env python3
"""Logo T2OS en caractères ASCII (style neofetch/fastfetch) à partir de assets/logo.png.

Usage : python3 generer-logo-ascii.py <logo.png> <sortie.txt> [largeur]
Les traits sombres du PNG deviennent des caractères plus ou moins « pleins ».
Couleurs fastfetch : $1 = hexagone et nœuds (ambre), $2 = disque central (crème).
"""
import math
import sys

from PIL import Image, ImageOps

RAMPE = " .,:;cloxkdO0KXNWM"  # du plus clair au plus dense


def main():
    src, sortie = sys.argv[1], sys.argv[2]
    largeur = int(sys.argv[3]) if len(sys.argv) > 3 else 38
    img = ImageOps.invert(Image.open(src).convert("L"))  # traits = clair
    img = img.crop(img.point(lambda v: 255 if v > 60 else 0).getbbox())
    w, h = img.size
    hauteur = max(1, round(largeur * h / w * 0.5))  # un caractère est deux fois plus haut que large
    petit = img.resize((largeur, hauteur), Image.LANCZOS)
    px = petit.load()
    cx, cy = largeur / 2, hauteur / 2
    lignes = []
    for y in range(hauteur):
        ligne, couleur = "", None
        for x in range(largeur):
            v = px[x, y] / 255
            c = RAMPE[min(len(RAMPE) - 1, int(v ** 0.8 * len(RAMPE)))] if v > 0.08 else " "
            dist = math.hypot((x - cx) / largeur, (y - cy) * 2 / largeur)
            voulu = "$2" if dist < 0.24 else "$1"
            if c != " " and voulu != couleur:
                ligne += voulu
                couleur = voulu
            ligne += c
        lignes.append(ligne.rstrip())
    while lignes and not lignes[-1].strip():
        lignes.pop()
    with open(sortie, "w", encoding="utf-8") as f:
        f.write("\n".join(lignes) + "\n")


if __name__ == "__main__":
    main()

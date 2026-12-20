#!/usr/bin/env python3
"""Images de l'étape « Applis » de l'installeur : ce que contient chaque choix (✓ inclus, — non inclus).

Usage : python3 generer-cartes-applis.py <dossier> <police normale> <police grasse>
"""
import sys

from PIL import Image, ImageDraw, ImageFont

FOND, TEXTE, DOUX, TRAIT = (245, 235, 218), (22, 20, 15), (150, 141, 126), (217, 203, 178)
CHOIX = {
    "complete": ("Complète", [("+", "Bureau, Firefox, fichiers"), ("+", "T2DECODE, TDC Studio, T2C Phantom"),
                              ("+", "Outils du lab : nmap, Wireshark, tcpdump…"), ("+", "Machines virtuelles"),
                              ("+", "Tor Browser")]),
    "sans-lab": ("Sans les outils du lab", [("+", "Bureau, Firefox, fichiers"), ("+", "T2DECODE, TDC Studio, T2C Phantom"),
                                            ("-", "Outils du lab"), ("-", "Machines virtuelles"), ("+", "Tor Browser")]),
    "minimale": ("Minimale", [("+", "Bureau, Firefox, fichiers"), ("-", "Applis TUTODECODE"), ("-", "Outils du lab"),
                              ("-", "Machines virtuelles"), ("+", "Tor Browser")]),
}

dossier, normale, grasse = sys.argv[1:4]
titre_f = ImageFont.truetype(grasse, 34)
texte_f = ImageFont.truetype(normale, 25)
for cle, (titre, lignes) in CHOIX.items():
    img = Image.new("RGB", (720, 440), FOND)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((8, 8, 711, 431), radius=18, outline=TRAIT, width=2)
    d.text((44, 36), titre, font=titre_f, fill=TEXTE)
    y = 110
    for signe, texte in lignes:
        inclus = signe == "+"
        c = TEXTE if inclus else DOUX
        # coche dessinée (pas de caractère spécial : toutes les polices conviennent)
        if inclus:
            d.line((58, y + 15, 66, y + 23, 82, y + 5), fill=c, width=4)
        else:
            d.line((58, y + 14, 80, y + 14), fill=c, width=3)
        d.text((100, y), texte, font=texte_f, fill=c)
        y += 56
    img.save(f"{dossier}/applis-{cle}.png", optimize=True)

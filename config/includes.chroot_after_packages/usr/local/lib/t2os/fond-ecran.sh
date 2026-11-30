#!/bin/sh
# Applique le fond d'écran T2OS à tous les écrans XFCE, une seule fois par utilisateur
# (l'utilisateur peut le changer ensuite). Lancé par /etc/xdg/autostart/t2os-fond-ecran.desktop.
FOND=/usr/share/backgrounds/t2os/t2os-fond.png
MARQUE="${XDG_CONFIG_HOME:-$HOME/.config}/t2os/fond-applique"
[ -e "$MARQUE" ] && exit 0
command -v xfconf-query >/dev/null 2>&1 || exit 0
sleep 3 # laisser xfdesktop créer ses propriétés
FAIT=
for p in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep '/last-image$'); do
	xfconf-query -c xfce4-desktop -p "$p" -s "$FOND" && FAIT=1
done
[ -n "$FAIT" ] && mkdir -p "$(dirname "$MARQUE")" && touch "$MARQUE"
exit 0

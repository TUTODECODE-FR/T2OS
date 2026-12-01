#!/bin/sh
# Génère les visuels T2OS à partir de assets/logo.png (ImageMagick + police DejaVu) :
# fond d'écran, écrans GRUB/ISOLINUX, logo Plymouth, images Calamares, icônes des applis.
# Paquets Debian : imagemagick fonts-dejavu-core python3-pil
set -eu
cd "$(dirname "$0")/.."
IM=$(command -v magick || command -v convert)
GRAS=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
NORMAL=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
NUIT="#121110"   # fond sombre (démarrage)
CLAIR="#F0E6D4"  # texte clair
I=config/includes.chroot_after_packages
B=config/bootloaders
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT


# Logo en traits seuls, fond transparent (alpha = inverse de la luminosité)
$IM assets/logo.png -colorspace gray -negate -level 15%,80% "$T/alpha.png"
$IM -size 500x500 xc:black "$T/alpha.png" -alpha off -compose copy_opacity -composite "$T/trait.png"
$IM -size 500x500 xc:"$CLAIR" "$T/alpha.png" -alpha off -compose copy_opacity -composite "$T/clair.png"

mkdir -p "$I/usr/share/backgrounds/t2os" "$I/usr/share/t2os" "$B/grub-pc" "$B/syslinux_common"

# Fonds d'écran (dessinés par scripts/generer-fonds.py, sans IA) ; t2os-fond.png = fond par défaut
python3 scripts/generer-fonds.py assets/logo.png "$I/usr/share/backgrounds/t2os"

# GRUB (800x600 : le menu commence à 52 % de la hauteur)
$IM -size 800x600 xc:"$NUIT" \
	\( "$T/clair.png" -resize 190x190 \) -gravity north -geometry +0+40 -composite \
	-font "$GRAS" -pointsize 44 -fill "$CLAIR" -annotate +0+240 'T2OS' \
	-alpha off -depth 8 "PNG24:$B/grub-pc/splash.png"  # GRUB lit mal le PNG 16 bits RGBA (franges de couleur)

# ISOLINUX (640x480 : le menu commence vers 192 px)
$IM -size 640x480 xc:"$NUIT" \
	\( "$T/clair.png" -resize 110x110 \) -gravity north -geometry +0+12 -composite \
	-font "$GRAS" -pointsize 30 -fill "$CLAIR" -annotate +0+128 'T2OS' \
	-alpha off -depth 8 "PNG24:$B/syslinux_common/splash.png"

# Plymouth : logo clair + nom sur fond transparent (fond du thème = $NUIT)
$IM -size 320x340 xc:none \
	\( "$T/clair.png" -resize 240x240 \) -gravity north -composite \
	-font "$GRAS" -pointsize 44 -fill "$CLAIR" -gravity south -annotate +0+12 'T2OS' \
	"$I/usr/share/t2os/plymouth-logo.png"

# Calamares et LightDM
$IM assets/logo.png -resize 256x256 "$I/usr/share/t2os/logo-256.png"
$IM -size 320x300 xc:none \
	\( "$T/trait.png" -resize 120x120 \) -gravity north -geometry +0+60 -composite \
	-font "$GRAS" -pointsize 48 -fill "$NUIT" -gravity south -annotate +0+12 'T2OS' \
	"$I/usr/share/t2os/calamares-bienvenue.png"

# Calamares : logo discret dans la barre latérale (petit logo centré dans une grande zone transparente)
$IM -size 256x256 xc:none \( assets/logo.png -resize 96x96 \) -gravity center -composite \
	"$I/usr/share/t2os/calamares-logo.png"
# Calamares, étape « Applis » : ce que contient chaque choix (au lieu d'un logo en grand)
python3 scripts/generer-cartes-applis.py "$I/usr/share/t2os" "$NORMAL" "$GRAS"

# Icônes des applis
D="$I/usr/share/icons/hicolor/256x256/apps"
mkdir -p "$D"
$IM assets/logo.png -resize 256x256 "$D/t2os.png"
for a in t2decode tdc-studio t2c-phantom; do
	$IM "assets/icones/$a.png" -resize 256x256 "$D/$a.png"
done
echo "Visuels générés."

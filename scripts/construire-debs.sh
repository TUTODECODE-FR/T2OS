#!/bin/sh
# Construit les paquets .deb de T2OS dans config/packages.chroot/ (live-build les installe
# depuis un dépôt local, dépendances résolues par apt) :
#   t2decode, tdc-studio, t2c-phantom  à partir des archives vérifiées par recuperer-applis.sh
#   t2os-diag                          à partir de paquets/t2os-diag/
# Ainsi `dpkg -l t2decode`, `apt remove`, etc. fonctionnent sur T2OS.
# Paquets Debian requis : dpkg-dev (dpkg-deb), imagemagick (icônes).
set -eu
cd "$(dirname "$0")/.."
EXTRAIT=telechargements/extrait
SORTIE=config/packages.chroot
MAINTENEUR=${MAINTENEUR:-"Association TUTODECODE <t2os@tutodecode.org>"}
IM=$(command -v magick || command -v convert)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
mkdir -p "$SORTIE"

version_de() { # nom → version Debian (tag sans le « v »)
	awk -F'|' -v n="$1" '$1 == n { sub(/^v/, "", $3); print $3 }' applis.conf
}

appli() { # nom binaire commande dépendances description
	nom=$1 binaire=$2 commande=$3 deps=$4 desc=$5
	v=$(version_de "$nom")
	r="$T/$nom"
	mkdir -p "$r/DEBIAN" "$r/opt/tutodecode" "$r/usr/bin" "$r/usr/share/applications" \
		"$r/usr/share/icons/hicolor/256x256/apps"
	cp -a "$EXTRAIT/$nom" "$r/opt/tutodecode/$nom"
	chmod 0755 "$r/opt/tutodecode/$nom/$binaire"
	ln -s "/opt/tutodecode/$nom/$binaire" "$r/usr/bin/$commande"
	cp "paquets/applis/$nom.desktop" "$r/usr/share/applications/"
	$IM "assets/icones/$nom.png" -resize 256x256 "$r/usr/share/icons/hicolor/256x256/apps/$nom.png"
	cat > "$r/DEBIAN/control" <<FIN
Package: $nom
Version: $v
Architecture: amd64
Maintainer: $MAINTENEUR
Depends: $deps
Section: education
Priority: optional
Homepage: https://github.com/TUTODECODE-FR
Description: $desc
 Application de l'association TUTODECODE, empaquetée pour T2OS depuis la
 release GitHub officielle (empreinte SHA256 vérifiée à la construction).
FIN
	dpkg-deb --root-owner-group --build "$r" "$SORTIE/${nom}_${v}_amd64.deb" >/dev/null
	echo "OK ${nom}_${v}_amd64.deb"
}

appli t2decode T2DECODE t2decode "libgtk-3-0t64, libsecret-1-0, libepoxy0" \
	"apprendre les réseaux, Linux et la cybersécurité, hors ligne"
appli tdc-studio tdc_sdk tdc-studio "libgtk-3-0t64, libepoxy0" \
	"éditeur de cours au format .tdc (TDC Studio)"
appli t2c-phantom T2C-Phantom t2c-phantom "libgtk-3-0t64, libwebkit2gtk-4.1-0" \
	"client du réseau pair à pair T2C Phantom (version de test)"

# t2os-diag : script, architecture « all »
r="$T/t2os-diag"
cp -a paquets/t2os-diag "$r"
mkdir -p "$r/DEBIAN"
chmod 0755 "$r/usr/bin/t2os-diag"
cat > "$r/DEBIAN/control" <<FIN
Package: t2os-diag
Version: 1.0
Architecture: all
Maintainer: $MAINTENEUR
Depends: iproute2, iputils-ping, curl, xdg-user-dirs
Recommends: nftables
Section: net
Priority: optional
Description: diagnostic réseau T2OS avec rapport Markdown
 Vérifie interfaces, routage, passerelle, DNS, accès Internet, ports en
 écoute et pare-feu, puis écrit un rapport dans ~/Documents. Lecture seule.
FIN
dpkg-deb --root-owner-group --build "$r" "$SORTIE/t2os-diag_1.0_all.deb" >/dev/null
echo "OK t2os-diag_1.0_all.deb"

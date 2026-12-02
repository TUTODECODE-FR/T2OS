#!/bin/sh
# Contrôles du système construit (dossier chroot/ de live-build), lancés par build.sh après lb build.
# shellcheck disable=SC2016  # formats dpkg-query entre apostrophes, voulu
# Échoue si un paquet T2OS manque, si une appli a une bibliothèque introuvable ou si t2os-diag ne marche pas.
set -eu
cd "$(dirname "$0")/.."
C=chroot
[ -d "$C/usr" ] || { echo "Pas de chroot/ : lancer après lb build" >&2; exit 1; }
ECHEC=0
echec() { echo "ÉCHEC : $1"; ECHEC=1; }

echo "== Paquets T2OS"
for p in t2decode tdc-studio t2c-phantom t2os-diag; do
	if chroot "$C" dpkg-query -W -f='${Status} ${Version}\n' "$p" 2>/dev/null | grep -q '^install ok installed'; then
		echo "ok   $p $(chroot "$C" dpkg-query -W -f='${Version}' "$p")"
	else
		echec "paquet $p non installé"
	fi
done

echo "== Commandes et bibliothèques"
for b in t2decode tdc-studio t2c-phantom; do
	cible=$(chroot "$C" readlink -f "/usr/bin/$b") || { echec "/usr/bin/$b absent"; continue; }
	manque=$(chroot "$C" ldd "$cible" 2>&1 | grep 'not found' || true)
	if [ -n "$manque" ]; then echec "$b : $manque"; else echo "ok   $b → $cible"; fi
done

echo "== t2os-diag (hors ligne, dans le chroot)"
if chroot "$C" sh -c 'HOME=/tmp t2os-diag --hors-ligne --sortie /tmp/diag.md >/dev/null 2>&1; test -s /tmp/diag.md'; then
	echo "ok   rapport produit"
	rm -f "$C/tmp/diag.md"
else
	echec "t2os-diag n'a pas produit de rapport"
fi

echo "== Écran de démarrage (Plymouth)"
T=$C/usr/share/plymouth/themes/t2os
if grep -qx "ImageDir=/usr/share/plymouth/themes/t2os" "$T/t2os.plymouth" 2>/dev/null \
	&& grep -qx "Theme=t2os" "$C/etc/plymouth/plymouthd.conf" 2>/dev/null \
	&& [ ! -L "$T/watermark.png" ] && cmp -s "$T/watermark.png" "$C/usr/share/t2os/plymouth-logo.png"; then
	echo "ok   thème t2os, logo T2OS"
else
	echec "Plymouth : thème t2os incomplet (logo Debian affiché au démarrage)"
fi
# Ce que charge vraiment le démarrage : le watermark DANS l'initrd
X=/tmp/verif-initrd
I=$(cd "$C" && find boot -maxdepth 1 -name "initrd.img-*" | head -1)
rm -rf "$C$X"
if [ -n "$I" ] && chroot "$C" unmkinitramfs "/$I" "$X" 2>/dev/null \
	&& W=$(find "$C$X" -path '*/themes/t2os/watermark.png' | head -1) && [ -n "$W" ] \
	&& cmp -s "$W" "$C/usr/share/t2os/plymouth-logo.png"; then
	echo "ok   initrd : logo T2OS au démarrage"
else
	echec "initrd : le watermark Plymouth n'est pas le logo T2OS"
fi
# Persistance chiffrée : cryptsetup doit être dans l'initrd (live-boot ouvre la partition LUKS au démarrage)
if find "$C$X" -name cryptsetup -type f | grep -q .; then echo "ok   initrd : cryptsetup (persistance chiffrée)"; else echec "initrd : cryptsetup absent, la persistance chiffrée ne s'ouvrira pas"; fi
rm -rf "$C$X"

echo "== Photo de profil par défaut"
if cmp -s "$C/etc/skel/.face" "$C/usr/share/t2os/logo-256.png"; then echo "ok   /etc/skel/.face = logo T2OS"; else echec "/etc/skel/.face absent (logo Debian dans le menu)"; fi

echo "== Trousseau de clés"
if [ -x "$C/usr/lib/live/config/2010-t2os-trousseau" ] && chroot "$C" dpkg-query -W libpam-gnome-keyring >/dev/null 2>&1; then
	echo "ok   trousseau live sans mot de passe + pam_gnome_keyring"
else
	echec "trousseau : script live ou libpam-gnome-keyring absent"
fi


echo "== Vie privée"
if [ -f "$C/etc/NetworkManager/conf.d/91-t2os-vie-privee.conf" ]; then echo "ok   MAC aléatoire, nom de machine non envoyé"; else echec "réglages réseau vie privée absents"; fi
if [ -f "$C/etc/NetworkManager/system-connections/filaire.nmconnection" ]; then echo "ok   profil filaire sans nom de machine"; else echec "profil filaire absent"; fi
if [ -f "$C/usr/lib/firefox-esr/t2os.cfg" ] && [ -f "$C/usr/lib/firefox-esr/defaults/pref/t2os-autoconfig.js" ]; then echo "ok   Firefox : préférences verrouillées"; else echec "Firefox : autoconfig absent"; fi
if grep -q '"DuckDuckGo"' "$C/usr/lib/firefox-esr/distribution/policies.json" 2>/dev/null; then echo "ok   Firefox : politiques vie privée"; else echec "politiques Firefox absentes"; fi
if [ "$(cat "$C/etc/t2os/edition" 2>/dev/null)" = live ] || grep -q 'template: "pc"' "$C/etc/calamares/modules/users.conf" 2>/dev/null; then echo "ok   Calamares : nom de machine pc"; else echec "Calamares : modèle de nom de machine non fixé"; fi


echo "== Bacs à sable et durcissement"
for p in bubblewrap xdg-dbus-proxy zenity; do
	if chroot "$C" dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q "ok installed"; then echo "ok   $p"; else echec "$p non installé"; fi
done
for a in t2decode tdc-studio t2c-phantom firefox-esr; do
	if [ -x "$C/usr/local/bin/$a" ] && [ -f "$C/etc/t2os/applis/$a.conf" ]; then echo "ok   $a lancé dans son bac à sable"; else echec "$a : lanceur isolé ou /etc/t2os/applis/$a.conf absent"; fi
done
if [ -f "$C/usr/lib/t2os/libhardened_malloc-light.so" ]; then echo "ok   hardened_malloc"; else echec "hardened_malloc absent"; fi
if [ -f "$C/etc/sysctl.d/90-t2os-durcissement.conf" ] && [ -f "$C/etc/default/grub.d/90-t2os-durcissement.cfg" ]; then echo "ok   noyau durci (sysctl + options de démarrage)"; else echec "durcissement du noyau absent"; fi
if chroot "$C" sh -c 'command -v gcc' >/dev/null 2>&1; then echo "info gcc présent (installé par un autre paquet)"; fi


E=$(cat "$C/etc/t2os/edition" 2>/dev/null || echo installation)
echo "== Édition $E"
if [ "$E" = live ]; then
	if chroot "$C" dpkg-query -W -f='${Status}' calamares 2>/dev/null | grep -q "ok installed"; then echec "live : Calamares ne doit pas être installé"; else echo "ok   sans installeur"; fi
	if [ -x "$C/usr/local/bin/t2os-persistance" ] && [ -f "$C/usr/share/applications/t2os-persistance.desktop" ]; then echo "ok   « Garder mes fichiers sur la clé »"; else echec "live : t2os-persistance absent"; fi
	if grep -rqs "persistence-encryption=luks" binary/boot binary/isolinux 2>/dev/null; then echo "ok   démarrage avec persistance chiffrée (LUKS)"; else echec "live : option persistence absente du menu de démarrage"; fi
else
	if grep -q 'packagechooser@applis' "$C/etc/calamares/settings.conf" && grep -q 'contextualprocess@applis' "$C/etc/calamares/settings.conf"; then echo "ok   Calamares : choix des applis"; else echec "Calamares : étape Applis absente"; fi
	if [ -f "$C/usr/share/t2os/applis-complete.png" ] && [ -f "$C/usr/share/t2os/applis-minimale.png" ] && [ -f "$C/usr/share/t2os/calamares-logo.png" ]; then echo "ok   Calamares : images des choix d'applis"; else echec "Calamares : images des choix d'applis absentes"; fi
	if [ -x "$C/usr/local/lib/t2os/retirer-applis.sh" ] && [ -f "$C/etc/xdg/autostart/t2os-bienvenue.desktop" ]; then echo "ok   accueil Essayer / Installer"; else echec "installation : accueil ou retrait d'applis absent"; fi
fi


echo "== DNS chiffré, Tor, bloqueur"
if [ -f "$C/etc/systemd/resolved.conf.d/90-t2os-dns-chiffre.conf" ] && [ -L "$C/etc/systemd/system/sysinit.target.wants/t2os-dns-lien.service" ]; then echo "ok   DNS chiffré (DoT DNS4EU)"; else echec "DNS chiffré non configuré"; fi
for p in systemd-resolved webext-ublock-origin-firefox torbrowser-launcher riseup-vpn mat2 cryptsetup wireguard-tools dnsmasq-base; do
	if chroot "$C" dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q "ok installed"; then echo "ok   $p"; else echec "$p non installé"; fi
done
if [ -x "$C/usr/local/bin/t2os-lab" ]; then echo "ok   t2os-lab (TP réseau)"; else echec "t2os-lab absent"; fi
if [ -x "$C/usr/local/bin/torbrowser-launcher" ] && [ -f "$C/etc/t2os/applis/torbrowser.conf" ]; then echo "ok   Tor Browser dans son bac à sable"; else echec "Tor Browser : lanceur isolé absent"; fi


echo "== Menus de démarrage"
N="T2OS installation"
if [ "$E" = live ]; then N="T2OS live"; fi
if grep -q "$N" binary/boot/grub/grub.cfg 2>/dev/null && ! grep -q "Live system" binary/boot/grub/grub.cfg; then echo "ok   GRUB : « $N »"; else echec "GRUB : libellé « $N » absent"; fi
if [ ! -f binary/isolinux/live.cfg ] || ! grep -q "Live system" binary/isolinux/live.cfg; then echo "ok   ISOLINUX : sans « Live system »"; else echec "ISOLINUX : « Live system » encore affiché"; fi

[ "$ECHEC" -eq 0 ] && echo "Image vérifiée." || exit 1

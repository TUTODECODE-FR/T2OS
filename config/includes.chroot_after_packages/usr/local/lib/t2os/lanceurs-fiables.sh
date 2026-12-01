#!/bin/sh
# Retire le raccourci d'installation hors session live, puis marque comme fiables les raccourcis T2OS posés sur le bureau (copiés depuis /etc/skel).
# XFCE 4.20 demande sinon « Lanceur d'application non fiable » : il attend dans les
# métadonnées GIO l'empreinte SHA-256 du fichier (metadata::xfce-exe-checksum).
# Seuls les lanceurs identiques à ceux de /usr/share/applications sont marqués.
BUREAU=$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")
# Système installé (pas de session live) : le raccourci « Installer T2OS » n'a plus lieu d'être
if ! grep -qw 'boot=live' /proc/cmdline; then
	rm -f "$BUREAU"/*install-debian.desktop "$HOME"/Desktop/*install-debian.desktop
fi
for f in "$BUREAU"/*.desktop "$HOME"/Desktop/*.desktop; do
	[ -f "$f" ] || continue
	ref=/usr/share/applications/$(basename "$f")
	if [ ! -f "$ref" ] || ! cmp -s "$f" "$ref"; then continue; fi
	gio set -t string "$f" metadata::xfce-exe-checksum "$(sha256sum "$f" | cut -d' ' -f1)" 2>/dev/null || continue
	chmod +x "$f"
	touch "$f"   # xfdesktop relit le lanceur (déjà affiché à l'ouverture de session)
done

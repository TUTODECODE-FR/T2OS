#!/bin/sh
# Télécharge les applis TUTODECODE listées dans applis.conf, vérifie leurs empreintes
# (SHA256 épinglé + SHA256SUMS.txt de la release) et les extrait dans telechargements/extrait/<nom>/
# (scripts/construire-debs.sh en fait ensuite des paquets .deb).
# Option --afficher-sommes : affiche les SHA256 réels (pour mettre à jour applis.conf).
set -eu
cd "$(dirname "$0")/.."
DEST=telechargements/extrait
CACHE=telechargements
AFFICHER=false
[ "${1:-}" = "--afficher-sommes" ] && AFFICHER=true
mkdir -p "$CACHE" "$DEST"

grep -Ev '^[[:space:]]*(#|$)' applis.conf | while IFS='|' read -r nom depot tag fichier attendu; do
	url="https://github.com/$depot/releases/download/$tag"
	d="$CACHE/$nom-$tag"
	mkdir -p "$d"
	[ -s "$d/$fichier" ] || curl --proto =https --proto-redir =https --tlsv1.2 -fsSL --retry 3 -o "$d/$fichier" "$url/$fichier"
	curl --proto =https --proto-redir =https --tlsv1.2 -fsSL --retry 3 -o "$d/SHA256SUMS.txt" "$url/SHA256SUMS.txt"
	reel=$(sha256sum "$d/$fichier" | cut -d' ' -f1)
	publie=$(awk -v f="$fichier" '$2 == f || $2 == "*" f { print $1 }' "$d/SHA256SUMS.txt")
	if $AFFICHER; then
		echo "$nom $tag réel=$reel publié=$publie"
		continue
	fi
	if [ "$reel" != "$attendu" ]; then
		echo "ERREUR $nom : SHA256 $reel différent de celui épinglé dans applis.conf" >&2
		exit 1
	fi
	if [ "$reel" != "$publie" ]; then
		echo "ERREUR $nom : SHA256 absent ou différent dans SHA256SUMS.txt de la release" >&2
		exit 1
	fi
	rm -rf "${DEST:?}/$nom"
	mkdir -p "$DEST/$nom"
	tar -xzf "$d/$fichier" -C "$DEST/$nom" --no-same-owner
	echo "OK $nom $tag"
done

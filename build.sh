#!/bin/sh
# Construit l'ISO T2OS (amd64) dans sortie/ avec son fichier SHA256SUMS.
#
#   sh build.sh            dans un conteneur Debian trixie (Docker ou Podman) : macOS, CI, tout Linux
#   sh build.sh --local    directement sur une Debian (root requis, live-build installé ici)
#
# Variables : EDITION (installation | live, défaut installation), VERSION (défaut : git describe),
#             MOTEUR (docker|podman), ESPACE_MIN_GO (défaut 25).
#   installation : session live + installeur (comme Ubuntu), choix des applis pendant l'installation
#   live         : pour clé USB, toutes les applis, fichiers gardés sur la clé (persistance), sans installeur
set -eu
cd "$(dirname "$0")"
VERSION=${VERSION:-$(git describe --tags --always --dirty 2>/dev/null || echo dev)}
ESPACE_MIN_GO=${ESPACE_MIN_GO:-25}
EDITION=${EDITION:-installation}
case $EDITION in installation | live) ;; *) echo "ERREUR : EDITION=installation ou live" >&2; exit 1 ;; esac
IMAGE=debian:trixie

verifier_espace() {
	libre=$(df -Pk "$1" | awk 'NR == 2 { print int($4 / 1048576) }')
	if [ "$libre" -lt "$ESPACE_MIN_GO" ]; then
		echo "ERREUR : $libre Go libres sur $1, il en faut au moins $ESPACE_MIN_GO (ESPACE_MIN_GO pour forcer)." >&2
		exit 1
	fi
}

construire() { # en root, sur Debian
	[ "$(id -u)" = 0 ] || exec sudo env VERSION="$VERSION" ESPACE_MIN_GO="$ESPACE_MIN_GO" EDITION="$EDITION" sh "$0" --local
	verifier_espace .
	export DEBIAN_FRONTEND=noninteractive
	apt-get update -qq
	apt-get install -y -qq live-build curl ca-certificates imagemagick fonts-dejavu-core dpkg-dev python3-pil >/dev/null
	sh scripts/recuperer-applis.sh
	sh scripts/construire-debs.sh
	sh scripts/creer-lanceurs-lab.sh
	sh scripts/generer-visuels.sh
	# Les hooks lisent l'édition dans /etc/t2os/edition (fichier généré, ignoré par git)
	mkdir -p config/includes.chroot_after_packages/etc/t2os
	echo "$EDITION" > config/includes.chroot_after_packages/etc/t2os/edition
	lb clean
	lb config
	lb build
	sh scripts/verifier-image.sh
	mkdir -p sortie
	mv t2os-amd64.hybrid.iso "sortie/t2os-$EDITION-$VERSION-amd64.iso"
	(cd sortie && sha256sum ./*.iso > SHA256SUMS)
	echo "ISO : sortie/t2os-$EDITION-$VERSION-amd64.iso"
}

if [ "${1:-}" = "--local" ]; then
	construire
	exit 0
fi

MOTEUR=${MOTEUR:-$(command -v docker || command -v podman || true)}
[ -n "$MOTEUR" ] || { echo "ERREUR : ni docker ni podman (macOS : brew install colima docker && colima start)." >&2; exit 1; }
mkdir -p sortie

# Hôte non x86 (Mac Apple Silicon) : Rosetta ne fonctionne pas dans le chroot de debootstrap
# (« Unable to execute target architecture »). On la met de côté le temps du build pour que
# l'émulation QEMU (binfmt qemu-x86_64, désactivée par Colima quand Rosetta est active) prenne
# le relais, puis on rétablit l'état initial.
rosetta() { # 0 = désactiver, 1 = réactiver ; ne fait rien si Rosetta n'est pas enregistrée
	# shellcheck disable=SC2016
	"$MOTEUR" run --rm --privileged "$IMAGE" sh -c '
		d=/proc/sys/fs/binfmt_misc
		[ -e "$d/status" ] || mount -t binfmt_misc none "$d"
		[ -e "$d/rosetta" ] || exit 0
		echo "$1" > "$d/rosetta"
		[ -e "$d/qemu-x86_64" ] && echo "$((1 - $1))" > "$d/qemu-x86_64"
		true' sh "$1"
}
if [ "$(uname -m)" != x86_64 ]; then
	rosetta 0
	trap 'rosetta 1' EXIT
fi

# Le chroot est construit DANS le conteneur (un dossier partagé macOS ne supporte pas mknod/chown) ;
# le cache des paquets .deb est gardé dans le volume « t2os-cache », seule l'ISO revient dans sortie/.
"$MOTEUR" run --rm --privileged --platform linux/amd64 \
	-v "$PWD:/source:ro" \
	-v t2os-cache:/cache \
	-v "$PWD/sortie:/sortie" \
	-e VERSION="$VERSION" -e ESPACE_MIN_GO="$ESPACE_MIN_GO" -e EDITION="$EDITION" \
	"$IMAGE" sh -euc '
		mkdir /build
		cd /source
		tar --exclude=./sortie --exclude=./cache --exclude=./chroot --exclude=./binary -cf - . | tar -xf - -C /build
		cd /build
		ln -s /cache cache
		sh build.sh --local
		cp sortie/* /sortie/
	'
echo "Terminé : $(ls sortie/*.iso)"

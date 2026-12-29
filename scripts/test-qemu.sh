#!/bin/sh
# Démarre l'ISO T2OS dans QEMU pour un test.
#   sh scripts/test-qemu.sh [fichier.iso] [--uefi] [--capture]
#   --uefi     démarrage UEFI (OVMF/edk2) au lieu du BIOS
#   --capture  sans fenêtre : attend DELAI s (défaut 600), capture le bureau, lance pour de vrai
#              chaque appli (capture-<appli>.ppm), le terminal (capture-terminal.ppm), enregistre
#              tout le trafic réseau (trafic.pcap + chronologie.txt) puis arrête la VM
#   --usb      démarre l'ISO comme une clé USB (image disque + 4 Go libres) au lieu d'un CD ;
#              avec --capture : crée la persistance, redémarre et vérifie qu'un fichier est gardé
#              (capture-persistance.ppm). Automatique pour une ISO de l'édition live.
set -eu
cd "$(dirname "$0")/.."
ISO="" UEFI=false CAPTURE=false USB=false
for a in "$@"; do
	case "$a" in
		--uefi) UEFI=true ;;
		--usb) USB=true ;;
		--capture) CAPTURE=true ;;
		*) ISO=$a ;;
	esac
done
# shellcheck disable=SC2012
[ -n "$ISO" ] || ISO=$(ls -t sortie/*.iso 2>/dev/null | head -1)
[ -f "$ISO" ] || { echo "Aucune ISO (lancer d'abord sh build.sh)." >&2; exit 1; }
case $ISO in *t2os-live-*) USB=true ;; esac
EDITION=installation
$USB && EDITION=live
PHRASE=essai-persistance

ACCEL=tcg CPU=max
[ -w /dev/kvm ] && ACCEL=kvm CPU=host
# Processeur réaliste (x86-64-v2 au moins) : le modèle par défaut de QEMU est plus vieux que tout PC récent
if $USB; then
	# « Clé USB » : copie de l'ISO hybride dans une image disque avec de la place libre après
	CLE=sortie/cle-usb.img
	cp "$ISO" "$CLE"
	truncate -s +4G "$CLE"
	SUPPORT="-drive file=$CLE,format=raw,if=none,id=cle -device qemu-xhci -device usb-storage,drive=cle,bootindex=0"
else
	SUPPORT="-cdrom $ISO -boot d"
fi
# shellcheck disable=SC2086
set -- -m 4096 -smp 2 -accel "$ACCEL" -cpu "$CPU" $SUPPORT \
	-vga std -netdev user,id=n0 -device virtio-net-pci,netdev=n0
if $UEFI; then
	for f in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/ovmf/OVMF.fd \
		"$(brew --prefix qemu 2>/dev/null)/share/qemu/edk2-x86_64-code.fd"; do
		[ -f "$f" ] && { set -- "$@" -drive "if=pflash,format=raw,readonly=on,file=$f"; break; }
	done
fi

if $CAPTURE; then
	MON=$(mktemp -u)
	J=sortie/chronologie.txt
	: > "$J"
	evt() { echo "$(date +%s) $1" >> "$J"; }
	# Tout le trafic réseau de la VM est enregistré (analyse : scripts/analyser-trafic.py)
	evt demarrage
	qemu-system-x86_64 "$@" -display none -monitor "unix:$MON,server,nowait" \
		-object filter-dump,id=f0,netdev=n0,file=sortie/trafic.pcap &
	PID=$!
	mon() { printf '%s\n' "$@" | timeout 10 nc -N -U "$MON" >/dev/null 2>&1 || true; }
	# Tape une commande sur le clavier AZERTY de T2OS (sendkey envoie des touches QWERTY)
	touches() {
		s=$1
		while [ -n "$s" ]; do
			c=${s%"${s#?}"}; s=${s#?}
			maj=
			case $c in [A-Z]) maj=shift-; c=$(printf %s "$c" | tr '[:upper:]' '[:lower:]') ;; esac
			case $c in
				a) k=q ;; q) k=a ;; z) k=w ;; w) k=z ;; m) k=semicolon ;;
				' ') k=spc ;; -) k=6 ;; '&') k=1 ;; .) k=shift-comma ;; ,) k=m ;;
				[0-9]) k=shift-$c ;;
				*) k=$c ;;
			esac
			mon "sendkey $maj$k"
		done
	}
	taper() { touches "$1"; mon "sendkey ret"; }
	# Phrase de passe de la persistance chiffrée : saisie plusieurs fois pendant le démarrage
	# (l'invite apparaît après un délai variable ; les saisies en trop arrivent sur le bureau vide)
	deverrouiller() {
		for _ in 1 2 3 4 5 6; do sleep 30; taper "$PHRASE"; done
		sleep "${DELAI:-600}"
	}
	sleep "${DELAI:-600}"
	evt bureau
	mon "screendump sortie/capture-qemu.ppm"
	# Édition installation : fenêtre d'accueil « Essayer / Installer » → Essayer (Échap)
	if [ "$EDITION" = installation ]; then
		mon "sendkey esc"
		sleep 3
	fi
	# Chaque appli : lancée depuis un terminal (donc dans son bac à sable), réponse aux demandes de
	# permission, capture d'écran, puis fermée. Touches : ret = « Toujours autoriser », esc = « Refuser ».
	for ligne in "t2decode esc" "tdc-studio" "t2c-phantom ret" "firefox-esr ret esc esc"; do
		# shellcheck disable=SC2086
		set -- $ligne
		app=$1; shift
		mon "sendkey ctrl-alt-t"
		sleep 15
		evt "$app"
		# Fermeture par timeout (tue tout le groupe : bac à sable, demandes de permission) au lieu
		# d'alt-f4, qui dépend du focus : une fenêtre restée ouverte captait ensuite les saisies
		taper "timeout $((6 * $# + ${DELAI_APPLI:-45} + 10)) $app"
		n=0
		for k in "$@"; do
			sleep 6
			n=$((n + 1))
			[ "$n" = 1 ] && mon "screendump sortie/capture-$app-permission.ppm"
			mon "sendkey $k"
		done
		sleep "${DELAI_APPLI:-45}"
		mon "screendump sortie/capture-$app.ppm"
		sleep 15
		mon "sendkey ctrl-d"
		sleep 3
	done
	# Essai d'isolement dans les bacs à sable (réseau refusé pour T2DECODE, autorisé pour T2C Phantom)
	evt essai
	mon "sendkey ctrl-alt-t"
	sleep 15
	taper "t2os-lancer --essai t2decode"
	sleep 10
	taper "t2os-lancer --essai t2c-phantom"
	sleep 12
	mon "screendump sortie/capture-essai.ppm"
	# DNS du système (systemd-resolved, DNS chiffré) : une vraie résolution de nom
	evt dns
	taper "clear"
	taper "getent ahosts deb.debian.org"
	sleep 10
	taper "resolvectl query deb.debian.org"
	sleep 10
	mon "screendump sortie/capture-dns.ppm"
	# TP réseau hors ligne : panne injectée, vérification, correction, revérification
	evt lab
	taper "clear"
	# Les 5 TP : panne injectée (vérification en échec), correction, vérification réussie
	n=0
	for tp in passerelle dns pare-feu routeur adresse; do
		n=$((n + 1))
		taper "clear"
		taper "t2os-lab lancer $tp"
		sleep 8
		taper "t2os-lab verifier"
		sleep 6
		taper "t2os-lab solution"
		sleep 3
		# Preuve lisible dans le trafic : port 990<n> vers l'hôte QEMU seulement si le TP est réussi
		taper "t2os-lab verifier && nc -z -w2 10.0.2.2 990$n"
		sleep 6
		mon "screendump sortie/capture-lab-$tp.ppm"
	done
	taper "t2os-lab arreter"
	sleep 3
	mon "sendkey ctrl-d"
	sleep 3
	evt terminal
	mon "sendkey ctrl-alt-t"
	sleep 15
	taper "aide"
	sleep 8
	mon "screendump sortie/capture-terminal.ppm"
	# Édition live : « Garder mes fichiers sur la clé », redémarrage, le fichier doit être encore là
	if [ "$EDITION" = live ]; then
		evt persistance
		mon "sendkey ctrl-alt-t"
		sleep 15
		taper "t2os-persistance"
		sleep 8
		mon "screendump sortie/capture-persistance-demande.ppm"
		mon "sendkey ret"
		# Chaque fenêtre zenity met plus de 8 s à s'ouvrir dans la VM chargée : une saisie trop tôt
		# part dans le terminal et la partition n'est créée que plus tard, sans redémarrage.
		sleep 25
		# Phrase de passe (deux fenêtres) puis création de la partition chiffrée
		taper "$PHRASE"
		sleep 15
		taper "$PHRASE"
		sleep 60
		mon "screendump sortie/capture-persistance-chiffree.ppm"
		mon "sendkey ret"
		sleep 5
		# Redémarrage seulement si la partition existe : sinon le test échoue au lieu d'avancer à tort
		taper "sudo blkid -L T2OS-donnees && sudo reboot"
		deverrouiller
		# 2e démarrage : la persistance est active, on y écrit un fichier témoin
		mon "sendkey ctrl-alt-t"
		sleep 15
		taper "touch persistance-ok"
		sleep 2
		taper "sync"
		sleep 2
		# Preuve du 2e démarrage : la persistance doit être montée sous /run/live/persistence
		taper "clear && findmnt -t overlay,ext4 && ls -l persistance-ok"
		sleep 5
		mon "screendump sortie/capture-persistance-2e-demarrage.ppm"
		taper "sudo reboot"
		deverrouiller
		# 3e démarrage : le fichier doit être là
		mon "sendkey ctrl-alt-t"
		sleep 15
		taper "ls -l persistance-ok"
		sleep 5
		# Preuve lisible dans le trafic : connexion vers l'hôte QEMU (port 9999) seulement si le fichier est là
		taper "test -f persistance-ok && nc -z -w2 10.0.2.2 9999"
		sleep 5
		taper "findmnt -t overlay,ext4 && uptime -p"
		sleep 5
		mon "screendump sortie/capture-persistance.ppm"
	fi
	evt fin
	mon "quit"
	sleep 5; kill "$PID" 2>/dev/null || true; wait "$PID" || true
	echo "Captures et trafic : sortie/capture-*.ppm sortie/trafic.pcap sortie/chronologie.txt"
else
	qemu-system-x86_64 "$@"
fi

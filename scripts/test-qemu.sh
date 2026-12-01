#!/bin/sh
# Démarre l'ISO T2OS dans QEMU pour un test.
#   sh scripts/test-qemu.sh [fichier.iso] [--uefi] [--capture]
#   --uefi     démarrage UEFI (OVMF/edk2) au lieu du BIOS
#   --capture  sans fenêtre : attend DELAI s (défaut 600), capture le bureau, lance pour de vrai
#              chaque appli (capture-<appli>.ppm), le terminal (capture-terminal.ppm), enregistre
#              tout le trafic réseau (trafic.pcap + chronologie.txt) puis arrête la VM
set -eu
cd "$(dirname "$0")/.."
ISO="" UEFI=false CAPTURE=false
for a in "$@"; do
	case "$a" in
		--uefi) UEFI=true ;;
		--capture) CAPTURE=true ;;
		*) ISO=$a ;;
	esac
done
# shellcheck disable=SC2012
[ -n "$ISO" ] || ISO=$(ls -t sortie/*.iso 2>/dev/null | head -1)
[ -f "$ISO" ] || { echo "Aucune ISO (lancer d'abord sh build.sh)." >&2; exit 1; }

ACCEL=tcg CPU=max
[ -w /dev/kvm ] && ACCEL=kvm CPU=host
# Processeur réaliste (x86-64-v2 au moins) : le modèle par défaut de QEMU est plus vieux que tout PC récent
set -- -m 4096 -smp 2 -accel "$ACCEL" -cpu "$CPU" -cdrom "$ISO" -boot d \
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
	taper() {
		s=$1
		while [ -n "$s" ]; do
			c=${s%"${s#?}"}; s=${s#?}
			case $c in
				a) k=q ;; q) k=a ;; z) k=w ;; w) k=z ;; m) k=semicolon ;;
				' ') k=spc ;; -) k=6 ;; '&') k=1 ;; .) k=shift-comma ;;
				[0-9]) k=shift-$c ;;
				*) k=$c ;;
			esac
			mon "sendkey $k"
		done
		mon "sendkey ret"
	}
	sleep "${DELAI:-600}"
	evt bureau
	mon "screendump sortie/capture-qemu.ppm"
	# Chaque appli : lancée depuis un terminal (donc dans son bac à sable), réponse aux demandes de
	# permission, capture d'écran, puis fermée. Touches : ret = « Toujours autoriser », esc = « Refuser ».
	for ligne in "t2decode esc" "tdc-studio" "t2c-phantom ret" "firefox-esr ret esc esc"; do
		# shellcheck disable=SC2086
		set -- $ligne
		app=$1; shift
		mon "sendkey ctrl-alt-t"
		sleep 15
		evt "$app"
		taper "$app"
		n=0
		for k in "$@"; do
			sleep 6
			n=$((n + 1))
			[ "$n" = 1 ] && mon "screendump sortie/capture-$app-permission.ppm"
			mon "sendkey $k"
		done
		sleep "${DELAI_APPLI:-45}"
		mon "screendump sortie/capture-$app.ppm"
		mon "sendkey alt-f4"
		sleep 5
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
	mon "sendkey ctrl-d"
	sleep 3
	evt terminal
	mon "sendkey ctrl-alt-t"
	sleep 15
	taper "aide"
	sleep 8
	mon "screendump sortie/capture-terminal.ppm"
	evt fin
	mon "quit"
	sleep 5; kill "$PID" 2>/dev/null || true; wait "$PID" || true
	echo "Captures et trafic : sortie/capture-*.ppm sortie/trafic.pcap sortie/chronologie.txt"
else
	qemu-system-x86_64 "$@"
fi

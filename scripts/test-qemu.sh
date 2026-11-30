#!/bin/sh
# Démarre l'ISO T2OS dans QEMU pour un test.
#   sh scripts/test-qemu.sh [fichier.iso] [--uefi] [--capture]
#   --uefi     démarrage UEFI (OVMF/edk2) au lieu du BIOS
#   --capture  sans fenêtre : attend DELAI s (défaut 600), enregistre une capture d'écran
#              dans sortie/capture-qemu.ppm puis arrête la VM (test automatique)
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

ACCEL=tcg
[ -w /dev/kvm ] && ACCEL=kvm
set -- -m 4096 -smp 2 -accel "$ACCEL" -cdrom "$ISO" -boot d \
	-vga std -netdev user,id=n0 -device virtio-net-pci,netdev=n0
if $UEFI; then
	for f in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/ovmf/OVMF.fd \
		"$(brew --prefix qemu 2>/dev/null)/share/qemu/edk2-x86_64-code.fd"; do
		[ -f "$f" ] && { set -- "$@" -drive "if=pflash,format=raw,readonly=on,file=$f"; break; }
	done
fi

if $CAPTURE; then
	MON=$(mktemp -u)
	qemu-system-x86_64 "$@" -display none -monitor "unix:$MON,server,nowait" &
	PID=$!
	sleep "${DELAI:-600}"
	printf 'screendump sortie/capture-qemu.ppm\nquit\n' | nc -U "$MON" >/dev/null 2>&1 || true
	wait "$PID" || true
	echo "Capture : sortie/capture-qemu.ppm"
else
	qemu-system-x86_64 "$@"
fi

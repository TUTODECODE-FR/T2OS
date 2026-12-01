#!/bin/sh
# Appelé par Calamares dans le système installé : retire des groupes d'applis (lab, tutodecode).
set -u
for g in "$@"; do
	case $g in
		lab) P="nmap wireshark wireshark-qt tshark tcpdump bind9 mtr-tiny traceroute whois ethtool qemu-system-x86 qemu-utils ovmf libvirt-daemon-system libvirt-clients virt-manager" ;;
		tutodecode) P="t2decode tdc-studio t2c-phantom" ;;
		*) continue ;;
	esac
	# shellcheck disable=SC2086
	apt-get purge -y --auto-remove $P || true
	if [ "$g" = lab ]; then
		rm -f /usr/share/applications/t2os-lab-*.desktop
	else
		for a in t2decode tdc-studio t2c-phantom; do
			rm -f "/usr/local/bin/$a" "/etc/t2os/applis/$a.conf" /etc/skel/Desktop/$a.desktop /home/*/Desktop/$a.desktop /home/*/Bureau/$a.desktop
		done
	fi
done
exit 0

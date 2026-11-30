#!/bin/sh
# Génère les lanceurs du menu « Lab T2OS » (un par outil, ouvre la fiche t2os-outil dans un terminal).
# Exécuté par build.sh ; les .desktop produits sont versionnés pour être relus facilement.
set -eu
cd "$(dirname "$0")/.."
D=config/includes.chroot_after_packages/usr/share/applications
mkdir -p "$D"

lanceur() { # id nom commentaire icône
	cat > "$D/t2os-lab-$1.desktop" <<FIN
[Desktop Entry]
Type=Application
Name=$2
Comment=$3
Exec=xfce4-terminal --title="$2" -x t2os-outil $1
Icon=$4
Terminal=false
Categories=X-T2OS-Lab;
FIN
}

lanceur nmap "nmap" "Scanner un réseau (fiche et terminal)" zenmap
lanceur tcpdump "tcpdump" "Capturer du trafic en ligne de commande" network-wired
lanceur dig "dig (DNS)" "Interroger un serveur DNS" network-server
lanceur bind9 "bind9" "Monter son serveur DNS" network-server-database
lanceur nft "Pare-feu nftables" "Filtrer les paquets" security-high
lanceur ssh "SSH" "Administration à distance" network-workgroup
lanceur nc "netcat" "Connexions TCP/UDP brutes" network-transmit-receive
lanceur traceroute "traceroute / mtr" "Chemin des paquets" network-wireless-hotspot
lanceur ip "Réseau (ip, ss)" "Configurer et observer le réseau" preferences-system-network
lanceur curl "curl" "HTTP en ligne de commande" web-browser
lanceur git "git" "Versionner son travail" git
lanceur qemu "Machines virtuelles (aide)" "QEMU, libvirt, virt-manager" virt-manager

cat > "$D/t2os-lab-aide.desktop" <<'FIN'
[Desktop Entry]
Type=Application
Name=Aide du lab
Comment=Liste des outils du lab T2OS
Exec=xfce4-terminal --title="Lab T2OS" -x sh -c "t2os-outil; exec bash -i"
Icon=help-browser
Terminal=false
Categories=X-T2OS-Lab;
FIN
echo "Lanceurs du lab générés."

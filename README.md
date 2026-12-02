# T2OS

**T2OS** est l'image Debian live (et installable) de l'association **TUTODECODE** : un environnement de lab
identique pour tout le monde, sur clé USB, pour les ateliers réseaux, Linux et cybersécurité.

T2OS n'est **pas** un système fait de zéro : c'est Debian 13 « trixie » (amd64), construite avec
[`live-build`](https://live-team.pages.debian.net/live-manual/), avec un habillage TUTODECODE et une
sélection d'outils. Les mises à jour de sécurité viennent de Debian (`sudo apt update && sudo apt full-upgrade`).

## Contenu

| | |
|---|---|
| Bureau | XFCE, LightDM, français (`fr_FR.UTF-8`), clavier AZERTY, fuseau Europe/Paris |
| Applis TUTODECODE | **T2DECODE**, **TDC Studio**, client **T2C Phantom** (version de test), dans `/opt/tutodecode` |
| Réseau | nmap, Wireshark/tshark, tcpdump, bind9 + outils DNS (dig), iproute2, iptables, nftables, OpenSSH, netcat, traceroute, mtr, curl, whois, ethtool |
| Virtualisation | QEMU, OVMF (UEFI), libvirt, virt-manager (pour lancer pfSense, etc.) |
| Divers | git, Firefox ESR (politiques sans télémétrie), installateur Calamares |

**Aucune image pfSense n'est fournie** (licence et taille) : la télécharger sur le site de Netgate puis la
lancer dans virt-manager.

### Bureau

Thème sombre Orchis, icônes Papirus, curseur Bibata, polices Inter et JetBrains Mono ; barre du haut
(menu T2OS, espaces de travail, horloge, notifications) et dock en bas. Terminal aux couleurs T2OS avec
bannière fastfetch (logo ASCII) et prompt maison. Fonds d'écran dessinés par programme, sans IA
(`scripts/generer-fonds.py`) : réseau, hexagones, ondes, topographie, circuit, code, aurore, nuit.

### Session live

Comme Kali, deux usages :

- **Session live prête à l'emploi** : utilisateur `t2os`, mot de passe `t2os` (droits `sudo`), membre des groupes
  `wireshark`, `libvirt`, `kvm`.
- **Installation personnalisée** (Calamares) : on choisit son nom d'utilisateur et son mot de passe ; les applis
  TUTODECODE et les outils de lab sont installés tels quels.
- Les serveurs SSH et DNS (bind9) sont installés **mais arrêtés** (le mot de passe de la session live est public) :
  `sudo systemctl start ssh` / `sudo systemctl start named`.
- Installation sur disque : icône « Installer T2OS ». Fonctionne sans Internet.

## Aucune télémétrie, rien sur vous

- popularity-contest, apport, whoopsie, kerneloops… interdits par épinglage apt
  (`config/includes.chroot_before_packages/etc/apt/preferences.d/`) et retirés s'ils apparaissent.
- Rien ne contacte de service tiers au démarrage :
  - NetworkManager sans test de connectivité ;
  - pas de synchro NTP automatique (`systemd-timesyncd` masqué ; pour la réactiver :
    `sudo systemctl unmask --now systemd-timesyncd`) ;
  - pas de téléchargement apt en tâche de fond (`apt-daily` masqué) ;
  - Calamares sans géolocalisation par IP ni test d'accès Internet.
- Le réseau ne vous identifie pas : adresse MAC aléatoire (Wi-Fi et Ethernet), nom de machine jamais
  envoyé au serveur DHCP, adresses IPv6 temporaires, pas d'annonce sur le réseau local (avahi, cups-browsed
  masqués) ni de géolocalisation (geoclue masqué). Nom de machine proposé à l'installation : `t2os`, sans prénom.
- Pas d'historique des fichiers récents (GTK, menu Whisker).
- Firefox : télémétrie, études, Pocket, suggestions et compte Firefox désactivés ; protection renforcée
  contre le pistage et l'empreinte du navigateur (fingerprintingProtection : les sites gardent le thème
  clair/sombre du système ; WebGL coupé, WebRTC sans IP locale),
  HTTPS uniquement, DuckDuckGo par défaut, ni géolocalisation, ni préchargement, ni navigation sécurisée
  Google, ni notifications push (Firefox reste un navigateur : il contacte les sites qu'on visite).
- Ni la marque du PC ni l'identifiant fixe de la machine ne sortent : MAC aléatoire, identifiant DHCP tiré
  de cette MAC, aucun nom de machine envoyé.
- **DNS chiffré pour tout le système** (Firefox compris) : DNS-over-TLS vers DNS4EU (UE), AdGuard sans filtre
  (Chypre) et UncensoredDNS (Danemark), avec bascule automatique ; aucun repli en clair. Le réseau local et le
  fournisseur d'accès ne voient plus les sites demandés (les sites ne voient jamais le DNS utilisé).
  Quad9 ne répond plus en France depuis le 24/11/2026. Réseau qui bloque le DNS chiffré : `t2os-dns fai`
  (retour : `t2os-dns chiffre`). La CI échoue si une requête DNS en clair sort de la VM.
- **Firefox** : uBlock Origin installé ; cookies, historique et cache effacés à la fermeture.
- **Tor Browser** (dans son bac à sable) pour cacher son adresse IP : téléchargé et vérifié au premier lancement.
- Journaux système en mémoire seulement (rien gardé sur le disque après l'arrêt).
- **Vérifié pour de vrai** en CI : l'ISO démarre dans une VM QEMU, chaque appli y est lancée, tout le trafic
  réseau est enregistré et analysé (`scripts/analyser-trafic.py`) ; la CI échoue si le système contacte
  Internet sans qu'on lance d'appli, si le DHCP révèle le nom de la machine ou si la MAC n'est pas aléatoire.

## Bacs à sable et durcissement (inspirés de GrapheneOS)

- **Chaque appli dans son bac à sable** (bubblewrap) : T2DECODE, TDC Studio, T2C Phantom et Firefox voient
  le système en lecture seule et un dossier personnel privé (`~/.local/share/t2os/bacs/<appli>`). Ni tes
  fichiers, ni les autres applis, ni la marque du PC (`/sys/class/dmi` masqué), ni l'identifiant de la
  machine (machine-id propre à chaque appli). Seul dossier partagé : `~/Documents/<appli>`
  (et `~/Téléchargements` pour Firefox).
- **Permissions demandées à l'OS** : réseau, son et micro, caméra sont coupés par défaut. Au lancement,
  T2OS demande « Toujours autoriser / Cette fois seulement / Refuser ». Sans la permission réseau,
  l'appli n'a aucune interface réseau, même locale. Changer d'avis : Paramètres → **Permissions des applis**.
  Ce que chaque appli peut demander : `/etc/t2os/applis/<appli>.conf`.
- **Bus D-Bus filtré** (xdg-dbus-proxy) : notifications seulement, plus le trousseau pour T2DECODE.
- **Allocateur mémoire durci de GrapheneOS** (hardened_malloc, variante light) dans les bacs à sable,
  compilé depuis une révision épinglée.
- **Noyau durci** : mémoire effacée à l'allocation et à la libération, fusion de caches interdite,
  adresses du noyau cachées, ptrace interdit entre applis (`sudo sysctl kernel.yama.ptrace_scope=1`
  pour gdb/strace), BPF non privilégié et kexec coupés, pas d'horodatage TCP.
- Vérifié en VM réelle par la CI : `t2os-lancer --essai <appli>` contrôle l'isolement, et le trafic
  enregistré prouve qu'une appli sans permission réseau n'envoie rien.

## Deux éditions

| | **Installation** (`t2os-installation-…iso`) | **Live** (`t2os-live-…iso`) |
|---|---|---|
| Usage | Installer T2OS sur le disque, comme Ubuntu | Clé USB à emporter |
| Au démarrage | Fenêtre « Essayer T2OS / Installer T2OS » | Bureau directement |
| Applis | Choisies pendant l'installation : complète, sans les outils du lab, ou minimale | Toutes |
| Fichiers gardés | Sur le disque installé | Sur la clé, après « Garder mes fichiers sur la clé » (partition `T2OS-donnees`, persistance live-boot) |

Construire : `EDITION=installation sh build.sh` ou `EDITION=live sh build.sh`. La CI construit et teste
les deux (la clé USB est simulée : persistance créée, redémarrage, fichier retrouvé).

## Construire l'ISO

Prérequis : Docker ou Podman, **25 Go libres** (chroot + cache + ISO d'environ 3 Go).

```bash
sh build.sh
```

Résultat : `sortie/t2os-<version>-amd64.iso` et `sortie/SHA256SUMS`.

- La construction se fait dans un conteneur `debian:trixie` amd64 privilégié (nécessaire pour les montages du
  chroot). Sur un Mac Apple Silicon, Docker passe par l'émulation (Colima :
  `colima start --vm-type vz --vz-rosetta --cpu 4 --memory 8 --disk 60`) : compter 1 à 2 h.
- Sur une Debian : `sudo sh build.sh --local`.
- Le cache des paquets `.deb` est conservé dans le volume Docker `t2os-cache`
  (`docker volume rm t2os-cache` pour le vider).

Étapes faites par `build.sh` :

1. `scripts/recuperer-applis.sh` : télécharge les archives Linux des releases GitHub listées dans
   [`applis.conf`](applis.conf), vérifie leur SHA256 **deux fois** (valeur épinglée dans `applis.conf` +
   `SHA256SUMS.txt` de la release) et les extrait dans `/opt/tutodecode`.
2. `scripts/generer-visuels.sh` : génère fond d'écran, écrans GRUB/ISOLINUX, logo Plymouth, images
   Calamares et icônes à partir de `assets/logo.png`.
3. `lb config` (options dans [`auto/config`](auto/config)) puis `lb build`.

Les applis TUTODECODE sont installées comme de **vrais paquets Debian** (`scripts/construire-debs.sh` →
`config/packages.chroot/`) : `dpkg -l t2decode`, `apt remove tdc-studio`… fonctionnent. Après `lb build`,
`scripts/verifier-image.sh` contrôle le système construit (paquets présents, bibliothèques, `t2os-diag`).

### Diagnostic réseau : `t2os-diag`

```bash
t2os-diag                 # interfaces, routage, passerelle, DNS, Internet, ports, pare-feu
t2os-diag --hors-ligne    # sans aucun test vers Internet
```

Le rapport Markdown est écrit dans `~/Documents/diagnostic-reseau-<date>.md` (rien n'est modifié sur la machine).

### Mettre à jour une appli

Changer le tag dans `applis.conf`, puis :

```bash
sh scripts/recuperer-applis.sh --afficher-sommes
```

Vérifier que `réel` = `publié`, recopier la somme dans `applis.conf`, reconstruire.

## Tester

```bash
sh scripts/test-qemu.sh
```

Options : `--uefi` (démarrage UEFI), `--capture` (sans fenêtre : capture d'écran après `DELAI` secondes
dans `sortie/capture-qemu.ppm`). Sur Mac, QEMU émule le x86 (pas de KVM) : le démarrage est lent.
UTM fonctionne aussi (VM « Émuler », x86_64, ISO en lecteur CD).

Clé USB : `sudo dd if=sortie/t2os-…-amd64.iso of=/dev/sdX bs=4M status=progress conv=fsync`
(ou Balena Etcher / GNOME Disques). L'image est hybride : BIOS et UEFI (Secure Boot via shim Debian).

## Arborescence

```
auto/config                      options live-build (distribution, chargeurs, paramètres de démarrage)
applis.conf                      applis TUTODECODE préinstallées (version + SHA256 épinglés)
config/package-lists/            paquets : bureau, lab, applis (dépendances), installateur, live
config/hooks/normal/             scripts exécutés dans le chroot (identité, sans télémétrie, services,
                                 Plymouth, Calamares, applis) et sur l'image (menu GRUB)
config/includes.chroot_*         fichiers copiés tels quels dans le système
config/bootloaders/              thèmes GRUB et ISOLINUX (textes, couleurs, délai de 10 s)
config/preseed/                  réponses debconf (Wireshark sans root)
scripts/                         téléchargement des applis, visuels, test QEMU
.github/workflows/iso.yml        CI : shellcheck, DCO, ISO + SHA256SUMS + test de démarrage, artefact
```

## Intégration continue

`.github/workflows/iso.yml` construit l'ISO à chaque push sur `main`, sur les tags `v*` et à la demande,
vérifie le DCO des pull requests, fait un test de démarrage dans QEMU et dépose l'ISO, `SHA256SUMS` et
la capture d'écran en artefact (14 jours). **Aucune release n'est publiée automatiquement.**

## Contribuer

Chaque commit doit être signé (DCO) : `git commit -s`.

## Licences

Les logiciels inclus gardent leurs licences (Debian : voir `/usr/share/doc/*/copyright`). Le nom et le logo
TUTODECODE sont réservés à l'association.

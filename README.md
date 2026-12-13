<div align="center">

<a href="https://tutodecode.org"><img src="https://raw.githubusercontent.com/TUTODECODE-FR/T2OS/main/assets/logo.png" width="112" height="112" alt="T2OS"></a>

<h1>TUTODECODE / T2OS</h1>

<p><strong>Apprendre. Construire. Comprendre.</strong></p>

<p>Image Debian live (et installable) de l'association TUTODECODE : un environnement de lab identique pour tout le monde, sur clé USB, pour les ateliers réseaux, Linux et cybersécurité.</p>

<p>
<a href="https://github.com/TUTODECODE-FR/T2OS/actions/workflows/iso.yml"><img src="https://img.shields.io/github/actions/workflow/status/TUTODECODE-FR/T2OS/iso.yml?label=ISO&style=flat-square&labelColor=000000&color=F5EBDA" alt="ISO"></a>
<img src="https://img.shields.io/badge/Debian-13_trixie-F5EBDA?style=flat-square&labelColor=000000&color=F5EBDA" alt="Debian 13">
</p>

<p>
<a href="https://tutodecode.org">tutodecode.org</a> ·
<a href="https://tutodecode.org/t2os/">T2OS</a> · <a href="https://github.com/TUTODECODE-FR/T2OS/actions/workflows/iso.yml">Intégration continue</a>
</p>

</div>

T2OS n'est **pas** un système fait de zéro : c'est Debian 13 « trixie » (amd64), construite avec
[`live-build`](https://live-team.pages.debian.net/live-manual/), avec un habillage TUTODECODE et une
sélection d'outils. Les mises à jour de sécurité viennent de Debian (`sudo apt update && sudo apt full-upgrade`).

## Contenu

| | |
|---|---|
| Bureau | XFCE, LightDM, français (`fr_FR.UTF-8`), clavier AZERTY, fuseau Europe/Paris |
| Applis TUTODECODE | **T2DECODE**, **TDC Studio**, client **T2C Phantom** (version de test) : vrais paquets Debian (`dpkg -l`, `apt remove`), fichiers sous `/opt/tutodecode`, lancés dans leur bac à sable |
| Réseau | nmap, Wireshark/tshark, tcpdump, bind9 + outils DNS (dig), iproute2, iptables, nftables, OpenSSH, netcat, traceroute, mtr, curl, whois, ethtool |
| Virtualisation | QEMU, OVMF (UEFI), libvirt, virt-manager (pour lancer pfSense, etc.) |
| Vie privée | Firefox ESR durci + uBlock Origin, Tor Browser, RiseupVPN, WireGuard/OpenVPN, mat2, DNS chiffré |
| Divers | git, installateur Calamares |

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

## Vie privée et sécurité

Objectif : **un PC ordinaire, qui ne dit rien sur lui ni sur son utilisateur, et le plus difficile possible
à remonter**. Principe retenu (Tor Project, Tails, Kicksecure) : se fondre dans la masse plutôt que
d'empiler des réglages rares. T2OS ressemble donc à un **Debian + Firefox ordinaire** ; pour cacher
son adresse IP, il y a Tor Browser et des VPN. Rien ne prétend rendre « intraçable » : voir
[Faiblesses connues](#faiblesses-connues).

### Le PC ne dit rien sur lui
- **Adresse MAC aléatoire** à chaque connexion (Ethernet et Wi-Fi) : ni la marque de la carte ni celle du PC.
- **Nom de machine** neutre (`pc`), **jamais envoyé** au réseau ; identifiant DHCP tiré de la MAC aléatoire ;
  adresses IPv6 temporaires. Profil filaire dédié (`filaire.nmconnection`).
- **Aucune annonce** sur le réseau local : avahi (mDNS), cups-browsed, LLMNR coupés ; Bluetooth coupé
  (`sudo systemctl unmask --now bluetooth` pour le rallumer) ; géolocalisation (geoclue) coupée.
- **Aucune télémétrie** : popularity-contest, apport, whoopsie, kerneloops interdits par épinglage apt ;
  pas de test de connectivité NetworkManager ; pas de téléchargement apt en tâche de fond ; Calamares
  sans géolocalisation par IP. **Au démarrage, seules sortent l'heure (NTP) et sa requête DNS chiffrée.**
- **apt en HTTPS** (`deb.debian.org`) : le fournisseur d'accès ne voit plus quels paquets sont installés.
- Nom affiché par défaut « Utilisateur » (repris par git et ssh), nom de machine `pc` proposé à l'installation.

### Ce que voit le réseau
- **DNS chiffré pour tout le système** (Firefox compris) : DNS-over-TLS vers DNS4EU (UE), AdGuard sans filtre
  (Chypre) et UncensoredDNS (Danemark), bascule automatique, **aucun repli en clair**. Le réseau local et le
  fournisseur d'accès ne voient plus les sites demandés (les sites, eux, ne voient jamais le DNS utilisé).
  Quad9 ne répond plus en France depuis le 24/11/2026. Réseau qui bloque le DNS chiffré : `t2os-dns fai`
  (retour : `t2os-dns chiffre`). **Wi-Fi d'hôtel ou d'école avec page de connexion** : menu →
  « Connexion Wi-Fi (portail) » (DNS du réseau le temps de se connecter, Firefox jetable, puis retour au DNS chiffré).
- **Heure synchronisée** (systemd-timesyncd, comme tout Debian) : une horloge fausse se repère côté serveur.
- Pile réseau Linux laissée par défaut (horodatage TCP compris) : la déguiser rendrait le PC plus rare.

### Navigateur
- **Firefox ESR** : protection renforcée contre le pistage (catégorie stricte : cookies cloisonnés,
  protection contre l'empreinte), **uBlock Origin**, HTTPS uniquement, DuckDuckGo, WebRTC sans IP locale ;
  télémétrie, études Normandy, Pocket, suggestions, compte Firefox, greffons Google (OpenH264/Widevine),
  détection de région, navigation sécurisée Google et notifications push coupés ; **cookies, historique et
  cache effacés à la fermeture**. Pas de `resistFingerprinting` ni d'user-agent modifié (réglages rares).
- **Tor Browser** (dans son bac à sable) : **cache l'adresse IP** et donne la même empreinte à tous ses
  utilisateurs. Téléchargé et vérifié (signature du projet Tor) au premier lancement. Le service Tor du
  système reste coupé (il se connectait au réseau Tor dès le démarrage).

### VPN gratuits
- **RiseupVPN** (préinstallé) : gratuit, **sans compte**, géré par le collectif Riseup, pas de journaux
  d'IP ; débit limité. Menu → RiseupVPN.
- **Proton VPN gratuit** (Suisse) : données illimitées, sans journaux, quelques pays ; compte nécessaire.
  Importer sa configuration WireGuard : Paramètres → Réseau → « + » → importer (WireGuard et OpenVPN
  sont pris en charge).
- Un VPN cache l'IP aux sites visités, mais **le fournisseur du VPN voit tout ce que voyait le
  fournisseur d'accès** : c'est un déplacement de confiance, pas de l'anonymat (pour ça : Tor Browser).

### Chaque appli dans son bac à sable (inspiré de GrapheneOS)
- **bubblewrap** : T2DECODE, TDC Studio, T2C Phantom, Firefox et Tor Browser voient le système en lecture
  seule et un dossier personnel privé (`~/.local/share/t2os/bacs/<appli>`) ; ni tes fichiers, ni les autres
  applis, ni la marque du PC (`/sys/class/dmi` masqué), ni l'identifiant de la machine (machine-id propre à
  chaque appli). Seul dossier partagé : `~/Documents/<appli>` (et `~/Téléchargements`).
- **Permissions demandées à l'OS** : réseau, son et micro, caméra coupés par défaut ; au lancement, T2OS
  demande « Toujours autoriser / Cette fois seulement / Refuser ». Sans la permission réseau, l'appli n'a
  aucune interface réseau, même locale. Paramètres → **Permissions des applis**. Ce que chaque appli peut
  demander : `/etc/t2os/applis/<appli>.conf`.
- **D-Bus filtré** (xdg-dbus-proxy) : notifications seulement, plus le trousseau pour T2DECODE.
- **Bac jetable** : `t2os-lancer --jetable <appli>` (ou menu → « Firefox jetable ») : le dossier personnel de
  l'appli est en mémoire et disparaît à la fermeture, même sur une version installée.
- **hardened_malloc** (allocateur mémoire durci de GrapheneOS, variante light) dans les bacs à sable.

### Système durci
- **Noyau** : mémoire effacée à l'allocation et à la libération (`init_on_alloc`, `init_on_free`), fusion
  de caches interdite, adresses du noyau cachées, ptrace interdit entre applis
  (`sudo sysctl kernel.yama.ptrace_scope=1` pour gdb/strace), BPF non privilégié, kexec et userfaultfd coupés.
- **Pas de vidage mémoire sur le disque** (core dumps coupés) ; journaux système en mémoire seulement.
- **Pas de swap par défaut** à l'installation ; chiffrement **LUKS2** proposé par l'installeur.
- Serveurs SSH et DNS (bind9) installés **mais arrêtés** (mot de passe live public).
- Verrouillage de l'écran (light-locker), historique des fichiers récents désactivé.

### Fichiers
- **Persistance chiffrée** sur la clé USB (LUKS2, phrase de passe à chaque démarrage).
- **Nettoyer les métadonnées** avant de partager un fichier : clic droit dans le gestionnaire de fichiers →
  « Nettoyer les métadonnées (mat2) » (auteur, appareil photo, position GPS…).

### Vérifié pour de vrai (CI)
À chaque modification, les deux éditions démarrent dans une VM QEMU ; chaque appli y est lancée, tout le
trafic réseau est enregistré et analysé (`scripts/analyser-trafic.py`). La CI échoue si :
le système contacte Internet sans qu'on lance d'appli (hors heure et DNS chiffré), une requête DNS part en
clair, le DNS du système ne marche pas, le DHCP révèle le nom ou le fabricant, la MAC n'est pas aléatoire,
une appli sans permission réseau envoie quelque chose, un essai d'isolement échoue
(`t2os-lancer --essai <appli>`), ou la persistance chiffrée de la clé ne garde pas un fichier après deux
redémarrages.

## Ce que voit l'extérieur

| Qui | Voit | Ne voit pas |
|---|---|---|
| Réseau local (Wi-Fi, box) | une machine Linux, le volume et les heures de trafic | la vraie MAC, la marque, le nom de machine, les sites demandés (DNS chiffré), le contenu HTTPS |
| Fournisseur d'accès | **ton IP (donc ton abonnement)**, les noms de sites dans les connexions TLS (SNI), les heures | les requêtes DNS, le contenu HTTPS, les paquets installés ; ce que tu fais dans Tor (seulement que tu utilises Tor) |
| Site web (Firefox) | **ton IP**, « Firefox ESR sous Linux », la langue, le fuseau, une taille d'écran approximative, tes comptes | la marque du PC, ton IP locale, la plupart des traqueurs ; pas de cookies d'une session à l'autre |
| Site web (Tor Browser) | une IP du réseau Tor, une empreinte identique à tous les utilisateurs de Tor | ton IP, ton pays, ton fournisseur |
| Enquête (réquisition) | avec Firefox : site → IP → fournisseur → **ton nom** ; tes comptes ; tes habitudes | avec Tor Browser, pas de remontée par l'IP |
| Quelqu'un qui a le PC | clé sans persistance : rien ; disque non chiffré : tout | persistance chiffrée et disque chiffré : rien sans la phrase de passe |

## Faiblesses connues

Honnêtement, ce que T2OS **ne protège pas** :
- **L'adresse IP avec Firefox.** Un site voit ton IP, et ton fournisseur d'accès peut dire qui tu es. Pour
  cacher l'IP : Tor Browser (ou un VPN, en lui faisant confiance).
- **Les comptes et les habitudes.** Se connecter une fois à un compte personnel, écrire de la même façon,
  aux mêmes heures, sur les mêmes sites : aucun système ne protège de ça.
- **Le nom des sites dans les connexions HTTPS (SNI)** reste visible du fournisseur d'accès tant que le site
  ne propose pas l'ECH.
- **Firefox ESR sous Linux en français est une combinaison rare** : elle peut aider un site à te reconnaître
  d'une visite à l'autre. Seul Tor Browser donne une empreinte commune à tous.
- **Le PC est reconnaissable comme un Linux** (DHCP, pile TCP, TLS) ; le déguiser en Windows serait
  incohérent et donc plus repérable.
- **Le DNS chiffré est visible comme tel** (connexion vers le port 853) et peut être bloqué par certains
  réseaux (`t2os-dns fai`). Les services DNS choisis peuvent devoir bloquer des sites sur décision de justice.
- **Pas de mode « tout par Tor » pour tout le système** (comme Tails) : seul Tor Browser passe par Tor.
  **Les outils du lab (nmap, curl, whois, ssh…) et les applis autorisées au réseau utilisent la connexion
  normale et montrent l'IP réelle.** En atelier, c'est voulu (on travaille sur le réseau local), mais il faut
  le savoir.
- **Réseaux d'école ou d'entreprise** : le DNS chiffré (port 853) y est souvent bloqué ou inspecté, et le
  trafic peut passer par un proxy qui voit tout. Sur ces réseaux, considérer que l'administrateur voit l'activité.
- **Mémoire vive** : le noyau efface la mémoire libérée, mais pas toute la mémoire à l'extinction comme Tails
  (une attaque à froid juste après l'arrêt reste théoriquement possible).
- **Disque installé non chiffré par défaut** : il faut cocher « Chiffrer le système » dans l'installeur
  (Calamares ne permet pas de le cocher d'office). Sans ça, quelqu'un qui a le PC lit tout.
- **Pas de mode « sans traces » pour la version installée** (prévu) : seule la clé USB oublie tout.
- **Session live : mot de passe public** (`t2os`) ; le verrouillage d'écran n'y protège rien.
- **Démarrage non vérifié de bout en bout** (contrairement à GrapheneOS sur Pixel) : quelqu'un qui a accès
  à la clé ou au PC peut la modifier.
- **Essais d'isolement** (`t2os-lancer --essai <appli>`) : vérifient le refus (pas de réseau, pas d'accès hors
  `Documents/<appli>`, D-Bus filtré) et l'autorisation (réseau, dossier partagé, trousseau pour T2DECODE),
  mais pas toutes les fonctions de chaque appli ; le premier lancement de Tor Browser (téléchargement et
  vérification de signature) n'est pas testé en CI.
- **Les bacs à sable ne sont pas des machines virtuelles** (contrairement à Qubes OS) : une faille du noyau
  permet d'en sortir.
- **Les applis TUTODECODE contactent GitHub** pour vérifier leurs mises à jour quand elles ont la permission
  réseau (T2DECODE s'annonce avec son nom) : à refuser si on ne veut pas de ce contact.
- **Version de test** : T2OS n'a pas été audité par un tiers.

## Deux éditions

| | **Installation** (`t2os-installation-…iso`) | **Live** (`t2os-live-…iso`) |
|---|---|---|
| Usage | Installer T2OS sur le disque, comme Ubuntu | Clé USB à emporter |
| Au démarrage | Fenêtre « Essayer T2OS / Installer T2OS » | Bureau directement |
| Applis | Choisies pendant l'installation : complète, sans les outils du lab, ou minimale | Toutes |
| Fichiers gardés | Sur le disque installé (chiffré si coché à l'installation) | Rien par défaut (tout est oublié à l'arrêt) ; ou sur la clé, **chiffrés**, après « Garder mes fichiers sur la clé » (partition LUKS2 `T2OS-donnees`) |

Construire : `EDITION=installation sh build.sh` ou `EDITION=live sh build.sh`. La CI construit et teste
les deux (la clé USB est simulée : persistance chiffrée créée, phrase de passe saisie au démarrage, fichier retrouvé).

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

### TP réseau hors ligne : `t2os-lab`

Un petit réseau virtuel dans la machine (poste élève, routeur, serveur web + DNS, espaces de noms Linux :
rien ne sort sur le vrai réseau), avec une panne à trouver : `passerelle`, `dns`, `pare-feu`, `routeur`,
`adresse`. But : ouvrir `http://serveur.lab` depuis le poste élève.

```sh
t2os-lab liste                 # les TP
t2os-lab lancer dns            # construit le réseau et injecte la panne
t2os-lab entrer                # terminal sur le poste élève (ip, ping, dig, curl, nft, tcpdump)
t2os-lab indice | verifier     # aide, contrôle
t2os-diag --tp dns             # rapport de TP (diagnostic + dernières commandes) dans ~/Documents
```

Fiches hors ligne : `aide` puis `t2os-outil <nom>` (nmap, tcpdump, dig, nft, ssh, ip, openssl, wireguard, mat2, lab…).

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

Scripts et configuration de T2OS : [GNU GPL v3](LICENSE).
Les logiciels inclus gardent leurs licences (Debian : voir `/usr/share/doc/*/copyright`). Le nom et le logo
TUTODECODE sont réservés à l'association.

---

<div align="center">
<sub>
© 2026 Association TUTODECODE · loi 1901 · SIREN 102 763 133 · RNA W134011896 · Saint-Victoret (13)<br>
Fondée et présidée par Maxime MARTIN CIVET · <a href="https://tutodecode.org">tutodecode.org</a> · <a href="https://github.com/TUTODECODE-FR">GitHub</a><br>
<strong>Apprendre. Construire. Comprendre.</strong>
</sub>
</div>

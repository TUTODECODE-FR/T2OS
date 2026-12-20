#!/usr/bin/env python3
"""Analyse le trafic réel de la VM de test (sortie/trafic.pcap) avec tshark.

Usage : python3 analyser-trafic.py sortie/trafic.pcap sortie/chronologie.txt > rapport.md
Échoue (code 1) si le système parle à Internet avant qu'une appli soit lancée, si une requête DHCP
contient le nom de la machine ou un identifiant de fabricant, ou si l'adresse MAC n'est pas aléatoire.
"""
import subprocess
import sys

PCAP, CHRONO = sys.argv[1], sys.argv[2]
MAC_QEMU = "52:54:00:12:34:56"          # adresse de la carte virtuelle : jamais vue si la MAC est aléatoire
# Applis lancées sans permission réseau dans le test (refusée ou jamais demandée)
SANS_RESEAU = ("t2decode", "tdc-studio")
LOCAL = ("10.0.2.", "fec0:", "0.0.0.0", "255.255.255.255", "224.", "239.", "ff02:", "fe80:")


def tshark(filtre, *champs):
    cmd = ["tshark", "-r", PCAP, "-Y", filtre, "-T", "fields", "-E", "separator=\t"]
    for c in champs:
        cmd += ["-e", c]
    out = subprocess.run(cmd, capture_output=True, text=True, check=True).stdout
    return [l.split("\t") for l in out.splitlines() if l.strip()]


evts = []
with open(CHRONO) as f_chrono:
    for l in f_chrono:
        t, nom = l.split(maxsplit=1)
        evts.append((int(t), nom.strip()))


def phase(t):
    nom = evts[0][1]
    for te, n in evts:
        if t >= te:
            nom = n
    return nom


ech = []
print("# Trafic réseau réel de la VM T2OS\n")
macs = sorted({m for (m,) in tshark("eth", "eth.src") if m and not m.startswith(("52:55:", "52:56:"))})  # 52:55/52:56 = réseau QEMU
print(f"Adresses MAC émises par la VM : {', '.join(macs) or 'aucune'}")
if MAC_QEMU in macs:
    ech.append(f"l'adresse MAC réelle de la carte ({MAC_QEMU}) est visible : pas aléatoire")

dhcp = tshark("dhcp",
              "dhcp.option.hostname", "dhcp.option.vendor_class_id")
print(f"Requêtes DHCP : {len(dhcp)}")
for h in dhcp:
    if any(x for x in h):
        ech.append(f"DHCP révèle : {' / '.join(x for x in h if x)}")

lignes = []
for t, nom in tshark("dns.flags.response == 0", "frame.time_epoch", "dns.qry.name"):
    lignes.append((float(t), "DNS", nom))
for t, dst, port in tshark("tcp.flags.syn == 1 && tcp.flags.ack == 0", "frame.time_epoch", "ip.dst", "tcp.dstport"):
    if not dst.startswith(LOCAL):
        lignes.append((float(t), "TCP", f"{dst}:{port}"))
for t, dst, port in tshark("udp && !dns && !dhcp && !dhcpv6 && !mdns", "frame.time_epoch", "ip.dst", "udp.dstport"):
    if dst and not dst.startswith(LOCAL):
        lignes.append((float(t), "UDP", f"{dst}:{port}"))

par_phase = {}
for t, proto, quoi in sorted(lignes):
    par_phase.setdefault(phase(t), set()).add(f"{proto} {quoi}")

print("\n| Moment | Connexions vers l'extérieur |\n|---|---|")
for _, nom in evts:
    c = sorted(par_phase.get(nom, ()))
    print(f"| {nom} | {'<br>'.join(c) if c else 'aucune'} |")
    # Au démarrage, seuls sont permis : l'heure (NTP, UDP 123) et le DNS chiffré qu'elle utilise (TCP 853)
    c_hors = [x for x in c if not (x.endswith((":123", ":853")))]
    if nom in ("demarrage", "bureau") and c_hors:
        ech.append(f"le système contacte Internet sans qu'on lance d'appli ({nom}) : {', '.join(c_hors)}")
    if nom in SANS_RESEAU and c:
        ech.append(f"{nom} n'a pas la permission réseau mais a parlé à Internet : {', '.join(c)}")

# DNS chiffré partout (systemd-resolved en DNS-over-TLS, utilisé aussi par Firefox) : aucune requête DNS en clair
clair = [q for _, proto, q in lignes if proto == "DNS"]
if clair:
    ech.append(f"requêtes DNS en clair (le fournisseur d'accès les verrait) : {', '.join(sorted(set(clair))[:10])}")

# Le DNS chiffré du système doit vraiment servir : au moins une connexion DNS-over-TLS (port 853)
# (la connexion peut être ouverte plus tôt, par une appli, puis réutilisée par l'essai DNS)
dot = [q for t, proto, q in lignes if proto == "TCP" and q.endswith(":853")]
if any(n == "dns" for _, n in evts) and not dot:
    ech.append("aucune connexion DNS chiffrée (port 853) : le DNS du système ne marche pas")
elif dot:
    print(f"DNS chiffré du système utilisé : {', '.join(sorted(set(dot)))}")

# Preuves envoyées par la VM vers l'hôte QEMU (10.0.2.2) seulement en cas de succès :
# 9901..9905 = les 5 TP t2os-lab réussis après correction ; 9999 = fichier retrouvé dans la persistance
preuves = {p for (p,) in tshark("tcp.flags.syn == 1 && ip.dst == 10.0.2.2", "tcp.dstport")}
noms = [n for _, n in evts]
if "lab" in noms:
    manquants = [f"990{i}" for i in range(1, 6) if f"990{i}" not in preuves]
    if manquants:
        ech.append(f"TP t2os-lab non réussis (preuves absentes : ports {', '.join(manquants)})")
    else:
        print("TP t2os-lab : les 5 pannes injectées puis réparées")
if "persistance" in noms:
    if "9999" in preuves:
        print("Persistance chiffrée : fichier retrouvé après redémarrage")
    else:
        ech.append("persistance chiffrée : le fichier témoin n'a pas survécu au redémarrage")

# Domaines qui ne doivent jamais apparaître, quelle que soit l'appli (pistage, études, greffons Google)
INTERDITS = ("google", "normandy", "classify-client", "telemetry", "incoming.", "doubleclick", "pocket")
for _, proto, quoi in lignes:
    if proto == "DNS" and any(x in quoi for x in INTERDITS):
        ech.append(f"domaine interdit contacté : {quoi}")
ech = list(dict.fromkeys(ech))

print()
if ech:
    print("## ÉCHEC\n")
    for e in ech:
        print(f"- {e}")
    sys.exit(1)
print("Aucune fuite : rien ne sort avant qu'une appli soit lancée, DHCP sans nom ni fabricant, MAC aléatoire.")

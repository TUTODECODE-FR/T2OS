# shellcheck shell=sh
# TUTODECODE : un seul profil de progression, partagé par T2DECODE, T2C Phantom
# et TDC Studio. Les apps le cherchent déjà à ce chemin ; on fixe la variable pour
# le garantir et le rendre visible. Sur clé USB, $HOME est sur la partition
# persistante chiffrée (T2OS-donnees), donc la progression (série/XP/rang) suit
# l'élève d'un PC d'école à l'autre.
[ -n "${TUTODECODE_PROFILE:-}" ] || \
	export TUTODECODE_PROFILE="${XDG_DATA_HOME:-$HOME/.local/share}/tutodecode/profile.json"

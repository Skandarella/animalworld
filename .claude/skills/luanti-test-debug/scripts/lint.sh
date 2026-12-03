#!/usr/bin/env bash
# Lint du mod animalworld.
#  - luacheck s'il est installé, avec la config luacheckrc de ce dossier. BLOQUANT : erreurs de syntaxe
#    et globales (W1xx : oubli de 'local', globale inconnue). NON BLOQUANT sans argument : le reste
#    (champs en double W314, variables inutilisées W2xx/W3xx), résumé et comparé à la référence amont ;
#    avec des fichiers en argument, tout est affiché ;
#  - sinon : vérification syntaxique + détection des globales via le bytecode LuaJIT ;
#  - puis (sans fichiers en argument, non bloquant) : noms de décorations en double, sons (Vorbis,
#    mono), traductions (chaînes S() absentes des .tr, entrées inutiles, non traduites).
# Usage : .claude/skills/luanti-test-debug/scripts/lint.sh [fichiers.lua...]
# Codes : 0 OK, 1 erreur bloquante, 2 aucun outil.

set -uo pipefail
. "$(dirname "$0")/lib.sh"
CFG="$SCRIPTS_DIR/luacheckrc"
cd "$MOD_DIR"

# Avertissements luacheck non bloquants du code amont (tenplus1, commit 5a037b8) : à mettre à jour
# quand on corrige ou qu'on reprend une nouvelle version amont.
REF_W314=43 REF_W2=11 REF_W3=2

ALL=1
if [ "$#" -gt 0 ]; then FILES=("$@"); ALL=0; else
	FILES=(); while IFS= read -r f; do FILES+=("$f"); done < <(find . -name '*.lua' -not -path './.claude/*' -not -path './.git/*' | sort)
fi
[ "${#FILES[@]}" -eq 0 ] && { echo "Aucun fichier Lua."; exit 0; }

status=0
if command -v luacheck >/dev/null 2>&1; then
	# 61x = espaces en fin de ligne : bruit du code amont, jamais signalé
	out="$(luacheck "${FILES[@]}" --config "$CFG" --no-color --codes --formatter plain --ignore 61 2>&1)"
	blocking="$(echo "$out" | grep -E '\((E[0-9]+|W1[0-9][0-9])\)')"
	rest="$(echo "$out" | grep -E '\(W[2-9][0-9][0-9]\)')"
	if [ -n "$blocking" ]; then
		echo "BLOQUANT (syntaxe ou globales) :"; echo "$blocking" | sed 's/^/  /'; status=1
	fi
	if [ "$ALL" = 0 ]; then
		[ -n "$rest" ] && { echo "Avertissements (non bloquants) :"; echo "$rest" | sed 's/^/  /'; }
	else
		w314="$(echo "$rest" | grep -c '(W314)')"
		w2="$(echo "$rest" | grep -c '(W2[0-9][0-9])')"
		w3="$(echo "$rest" | grep -E '\(W3[0-9][0-9]\)' | grep -vc '(W314)')"
		other="$(echo "$rest" | grep -vcE '\(W[23][0-9][0-9]\)')"
		echo "luacheck : ${#FILES[@]} fichiers. Non bloquant : champs en double W314=$w314 (réf. $REF_W314)," \
			"inutilisés W2xx=$w2 (réf. $REF_W2), W3xx=$w3 (réf. $REF_W3), autres=$other (réf. 0)."
		if [ "$w314" -gt "$REF_W314" ] || [ "$w2" -gt "$REF_W2" ] || [ "$w3" -gt "$REF_W3" ] || [ "$other" -gt 0 ]; then
			echo "  NOUVEAUX avertissements par rapport à la référence amont (détail : lint.sh <fichier>) :"
			echo "$rest" | grep -vE '\(W314\)' | sed 's/^/    /' | head -30
			echo "$rest" | grep -E '\(W314\)' | sed 's/^/    /' | tail -n +$((REF_W314 + 1)) | head -10
		fi
	fi
	[ "$status" = 0 ] && echo "OK : syntaxe valide, aucune globale suspecte."
else
	command -v luajit >/dev/null 2>&1 || { echo "Ni luacheck ni luajit disponibles."; exit 2; }
	echo "(luacheck absent : fallback LuaJIT, globales et syntaxe seulement.)"

	# Globales autorisées : à tenir à jour avec luacheckrc.
	WRITE_OK=" $MODNAME "
	READ_OK=" core minetest vector ItemStack VoxelArea VoxelManip PseudoRandom PcgRandom SecureRandom
 PerlinNoise PerlinNoiseMap ValueNoise ValueNoiseMap Settings AreaStore Raycast dump dump2 DIR_DELIM INIT PLATFORM
 assert error pcall xpcall select next type tostring tonumber pairs ipairs print unpack rawget rawset rawequal rawlen
 setmetatable getmetatable dofile loadstring load _G _VERSION table string math os io debug bit jit coroutine
 collectgarbage require
 default stairs walls doors screwdriver creative dye bucket xpanes beds fire tnt player_api
 mcl_sounds mcl_core hunger_ng farming ethereal
 mobs $MODNAME "

	for f in "${FILES[@]}"; do
		if ! out="$(luajit -bl "$f" 2>&1)"; then
			echo "$f: ERREUR DE SYNTAXE"; echo "$out" | head -5 | sed 's/^/    /'; status=1; continue
		fi
		for g in $(echo "$out" | sed -n 's/.*GSET.*; "\(.*\)"$/\1/p' | sort -u); do
			case "$WRITE_OK" in *" $g "*) ;; *) echo "$f: globale ÉCRITE non autorisée : $g (oubli de 'local' ?)"; status=1 ;; esac
		done
		for g in $(echo "$out" | sed -n 's/.*GGET.*; "\(.*\)"$/\1/p' | sort -u); do
			case "$READ_OK" in *" $g "*) ;; *) echo "$f: globale lue inconnue : $g (faute de frappe ? dépendance manquante ?)"; status=1 ;; esac
		done
	done
	[ "$status" = 0 ] && echo "OK : ${#FILES[@]} fichier(s), syntaxe valide, aucune globale suspecte."
fi

[ "$ALL" = 1 ] || exit $status

# --- Noms de décorations en double (non bloquant) ----------------------------
# Une décoration enregistrée deux fois sous le même nom est invisible dans core.registered_decorations.
dups="$(grep -rh --include='*.lua' --exclude-dir=.claude --exclude-dir=.git -A3 'register_decoration' . \
	| sed -n 's/^[[:space:]]*name[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' | sort | uniq -d)"
[ -n "$dups" ] && echo "Décorations au nom en double (non bloquant) : $(echo $dups)"

# --- Sons (non bloquant) ------------------------------------------------------
# Luanti ne lit que l'Ogg Vorbis, et ne place dans l'espace que les sons MONO : un son stéréo
# attaché à un mob s'entend au même volume quelle que soit la distance.
if [ -d sounds ]; then
	snd="$(python3 -I - sounds <<'PY'
import os, sys
d = sys.argv[1]
for f in sorted(os.listdir(d)):
    if not f.endswith(".ogg"):
        continue
    head = open(os.path.join(d, f), "rb").read(64)
    i = head.find(b"\x01vorbis")
    if not head.startswith(b"OggS") or i < 0:
        print(f"  {f} : pas de l'Ogg Vorbis (illisible par Luanti)")
    elif head[i + 11] != 1:
        print(f"  {f} : {head[i + 11]} canaux, non positionnel en jeu (le passer en mono)")
PY
)"
	if [ -n "$snd" ]; then echo "Sons (non bloquant) :"; echo "$snd"; else echo "Sons : $(ls sounds/*.ogg 2>/dev/null | wc -l | tr -d ' ') fichier(s) .ogg, tous Vorbis mono."; fi
fi

# --- Traductions (non bloquant) ---------------------------------------------
# Le mod n'a pas de template.txt : les chaînes du code sont comparées à chaque .tr.
if [ -d locale ]; then
	tmp="$(mktemp -d)"
	# chaînes passées à S("…"), S('…') ou S"…" dans le code chargé
	find . -name '*.lua' -not -path './.claude/*' -not -path './.git/*' -print0 \
		| xargs -0 perl -ne 'while (/\bS\s*\(?\s*"((?:[^"\\]|\\.)*)"/g) { print "$1\n" } while (/\bS\(\s*'"'"'((?:[^'"'"'\\]|\\.)*)'"'"'/g) { print "$1\n" }' \
		| sort -u > "$tmp/code"
	keys() { grep -v -E '^(#|$)' "$1" | perl -ne 'chomp; if (/^((?:[^=@]|@.)*)=/) { print "$1\n" }' | sed 's/@=/=/g' | sort -u; }
	report=""
	[ -f locale/template.txt ] && { keys locale/template.txt > "$tmp/tpl"; miss="$(comm -23 "$tmp/code" "$tmp/tpl")"; [ -n "$miss" ] && report="$report\n  absentes de template.txt : $(echo "$miss" | wc -l | tr -d ' ')"; }
	for tr in locale/*.tr; do
		[ -f "$tr" ] || continue
		keys "$tr" > "$tmp/tr"
		miss="$(comm -23 "$tmp/code" "$tmp/tr")"
		extra="$(comm -13 "$tmp/code" "$tmp/tr")"
		empty="$(grep -E '=$' "$tr" | grep -v '^#' | wc -l | tr -d ' ')"
		[ -n "$miss" ] && report="$report\n  absentes de $(basename "$tr") : $(echo "$miss" | wc -l | tr -d ' ') ($(echo "$miss" | head -5 | paste -sd '|' - | sed 's/|/ | /g')…)"
		[ -n "$extra" ] && report="$report\n  inutiles dans $(basename "$tr") : $(echo "$extra" | wc -l | tr -d ' ')"
		[ "$empty" != 0 ] && report="$report\n  non traduites dans $(basename "$tr") : $empty"
	done
	if [ -n "$report" ]; then
		echo -e "Traductions (non bloquant) : $(wc -l < "$tmp/code" | tr -d ' ') chaînes S() dans le code$report"
	else
		echo "Traductions : $(wc -l < "$tmp/code" | tr -d ' ') chaînes S(), toutes présentes dans les .tr."
	fi
	rm -rf "$tmp"
fi
exit $status

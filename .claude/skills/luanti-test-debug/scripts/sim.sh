#!/usr/bin/env bash
# Simulation dans le vrai moteur : démarre un serveur Luanti headless avec animalworld, Mobs Redo et un
# mod d'aide qui exécute UN scénario Lua, dans un monde TEMPORAIRE hors du projet. Le scénario reçoit la
# bibliothèque sim/simlib.lua (local SIM = ...) et termine par SIM.finish(), qui arrête le serveur.
#
# Scénarios fournis (dans sim/) :
#   habitat.lua   chaque mob dans un enclos eau + plage + terre : morts, sorties de l'eau, PV, distance
#   aquarium.lua  animaux aquatiques en aquarium vide / décoré, PV perdus par cause (sim_scare=1 : joueur)
#   pen.lua       marcheurs dans des enclos clôturés : évasions, perchés sur la clôture, bonds
#   climb.lua     marcheurs au fond d'une fosse d'1 bloc : savent-ils encore grimper ?
#   aviary.lua    volants dans des volières fermées : modèle 3D qui dépasse à travers la vitre, évasions
#   spawn.lua     monde v7 généré : où chaque mob peut apparaître (nœuds, voisins, hauteur, lumière)
# Un scénario ad hoc peut être n'importe quel fichier (de préférence dans le scratchpad) :
#   sim.sh /chemin/mon_scenario.lua
#
# Usage : .claude/skills/luanti-test-debug/scripts/sim.sh <scenario.lua | habitat | spawn> [options]
#   -m MAPGEN    mapgen (défaut : singlenode ; spawn.lua impose v7)
#   -s SEED      graine fixe (défaut 42)
#   -t SECONDES  délai maximal avant arrêt forcé (défaut 300)
#   -o CLE=VAL   ligne de config ; « sim_CLE » pour une option du scénario (SIM.setting("CLE")),
#                ex. -o sim_mobs=wolf,fox -o sim_duration=30. Répétable.
# Variables : LUANTI_BIN, GAMEID (minetest), EXTRA_WORLDMODS
# Codes : 0 = RESULT ok et aucune erreur, 1 = RESULT fail, erreur ou avertissement du mod,
#         2 = impossible de lancer, crash ou scénario inachevé (délai dépassé).

set -uo pipefail
. "$(dirname "$0")/lib.sh"

[ "$#" -ge 1 ] || { sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
SCENARIO="$1"; shift
case "$SCENARIO" in
	*/*|*.lua) ;;
	*) SCENARIO="$SCRIPTS_DIR/sim/$SCENARIO.lua" ;;
esac
[ -f "$SCENARIO" ] || { echo "ERREUR : scénario introuvable : $SCENARIO"; exit 2; }
SCENARIO="$(cd "$(dirname "$SCENARIO")" && pwd)/$(basename "$SCENARIO")"
NAME="$(basename "$SCENARIO" .lua)"

MAPGEN="singlenode"; SEED=42; TIMEOUT=300; EXTRA=()
[ "$NAME" = spawn ] && MAPGEN="v7"
while [ "$#" -gt 0 ]; do
	case "$1" in
		-m) MAPGEN="$2"; shift 2 ;;
		-s) SEED="$2"; shift 2 ;;
		-t) TIMEOUT="$2"; shift 2 ;;
		-o) EXTRA+=("$2"); shift 2 ;;
		*) echo "Option inconnue : $1"; exit 2 ;;
	esac
done

LUANTI="$(find_luanti)" || { echo "ERREUR : binaire Luanti introuvable (définir LUANTI_BIN)."; exit 2; }
require_mods

HELPER_NAME="${MODNAME}_sim"
WORK="${TMPDIR:-/tmp}/${MODNAME}_sim_$NAME"
WORLD="$WORK/world"
LOG="$WORK/debug.txt"
CONF="$WORK/test.conf"
rm -rf "$WORK"
make_world "$WORLD" false full
HELPER="$WORLD/worldmods/$HELPER_NAME"
mkdir -p "$HELPER"
printf 'name = %s\ndepends = %s, mobs\n' "$HELPER_NAME" "$MODNAME" > "$HELPER/mod.conf"
cp "$SCRIPTS_DIR/sim/simlib.lua" "$HELPER/simlib.lua"
cp "$SCENARIO" "$HELPER/scenario.lua"
cat > "$HELPER/init.lua" <<'LUA'
local ie = core.request_insecure_environment() -- appel direct obligatoire (sécurité de Luanti)
local path = core.get_modpath(core.get_current_modname()) .. DIR_DELIM
local SIM = dofile(path .. "simlib.lua")
SIM.ie = ie
local scenario = assert(loadfile(path .. "scenario.lua"))
scenario(SIM)
LUA

{
	cat <<CONF
mg_name = $MAPGEN
fixed_map_seed = $SEED
bind_address = 127.0.0.1
server_announce = false
enable_rollback_recording = false
deprecated_lua_api_handling = log
debug_log_level = action
enable_damage = true
creative_mode = false
time_speed = 0
max_forceloaded_blocks = 4096
remove_far_mobs = false
only_peaceful_mobs = false
mob_active_limit = 0
secure.trusted_mods = $HELPER_NAME
CONF
	# Mobs Redo n'enregistre ses règles de spawn que si mobs_spawn est vrai ; sans joueur, rien n'apparaît
	# de toute façon. Le scénario spawn a besoin des règles, les autres non.
	[ "$NAME" = spawn ] || echo "mobs_spawn = false"
	for l in ${EXTRA[@]+"${EXTRA[@]}"}; do printf '%s\n' "${l/=/ = }"; done
} > "$CONF"

echo "Luanti : $("$LUANTI" --version 2>/dev/null | head -1)  |  scénario : $NAME  |  mapgen $MAPGEN, graine $SEED"
[ "${#EXTRA[@]}" -gt 0 ] && echo "Options : ${EXTRA[*]}"
PID="$(start_server "$WORLD" "$CONF" "$LOG" "$WORK/console.txt")"
wait_server "$PID" "$TIMEOUT"

echo "------------------------------------------------------------------"
status=0
grep -F "[$HELPER_NAME]" "$LOG" 2>/dev/null | sed -E 's/^[^[]*\[[^]]*\]: \['"$HELPER_NAME"'\] /  /'
echo "------------------------------------------------------------------"
alog="$(analyse_log "$LOG")" || status=1
echo "$alog" | grep -v -F "[$HELPER_NAME]" | grep -v -e '^Messages du mod :$' -e '^$'
result="$(grep -F "[$HELPER_NAME] RESULT" "$LOG" | tail -1)"
if [ -z "$result" ]; then
	echo "ÉCHEC : scénario inachevé (crash ou délai de ${TIMEOUT} s dépassé)."
	tail -15 "$WORK/console.txt" 2>/dev/null | sed 's/^/  /'
	status=2
elif echo "$result" | grep -q "RESULT fail"; then
	status=1
fi
[ "$status" = 0 ] && echo "OK : scénario $NAME réussi."
echo "Log complet : $LOG  |  monde : $WORLD (recréé au prochain lancement)"
exit $status

#!/usr/bin/env bash
# Test de chargement et de contenu : démarre un serveur Luanti headless (vrai moteur) avec animalworld
# et Mobs Redo, dans un monde TEMPORAIRE hors du projet, laisse tourner quelques secondes, arrête,
# analyse le log. Un mod d'aide, écrit dans ce monde et jamais dans le projet, vérifie une fois tout
# chargé :
#   - chaque mob a son œuf, son modèle, ses textures et ses sons ; drops qui existent ;
#   - textures des nœuds et objets, ingrédients des recettes, groupes de recettes non vides ;
#   - objets d'autres mods utilisés sans être déclarés dans depends / optional_depends ;
#   - décorations : nœuds posés et supports (place_on) qui existent ;
#   - règles de spawn : un mob dont aucun nœud de spawn (ou aucun voisin requis) n'existe dans le jeu
#     n'apparaîtra jamais (remarque, pas un échec : le mod vise aussi d'autres mods de biomes).
# Sans joueur, aucun chunk n'est généré et aucun mob n'apparaît : voir sim.sh pour le comportement.
#
# Usage : .claude/skills/luanti-test-debug/scripts/load_test.sh [secondes_après_démarrage]
# Variables : LUANTI_BIN, GAMEID (minetest), EXTRA_WORLDMODS, START_TIMEOUT (60),
#             EXTRA_CONF (lignes ajoutées à la config, ex. "animalworld.trophies = false")
# Codes : 0 = OK, 1 = erreurs/avertissements/problèmes du mod, 2 = impossible de lancer.

set -uo pipefail
. "$(dirname "$0")/lib.sh"

RUN_AFTER_START="${1:-3}"
START_TIMEOUT="${START_TIMEOUT:-60}"
HELPER_NAME="${MODNAME}_check"

LUANTI="$(find_luanti)" || { echo "ERREUR : binaire Luanti introuvable (définir LUANTI_BIN)."; exit 2; }
require_mods

WORK="${TMPDIR:-/tmp}/${MODNAME}_loadtest"
WORLD="$WORK/world"
LOG="$WORK/debug.txt"
CONF="$WORK/test.conf"
rm -rf "$WORK"
make_world "$WORLD" false full

HELPER="$WORLD/worldmods/$HELPER_NAME"
mkdir -p "$HELPER"
printf 'name = %s\ndepends = %s\noptional_depends = %s\n' "$HELPER_NAME" "$MODNAME" \
	"$(optional_depends | paste -sd ',' - | sed 's/,/, /g')" > "$HELPER/mod.conf"
cat > "$HELPER/init.lua" <<'LUA'
-- Mod d'aide du test de chargement d'animalworld (monde temporaire uniquement).
local MOD = "animalworld"
local TAG = "[animalworld_check] "
local problems, notes = 0, 0

local function problem(fmt, ...)
	problems = problems + 1
	core.log("action", TAG .. "PROBLÈME : " .. fmt:format(...))
end
local function note(fmt, ...)
	notes = notes + 1
	core.log("action", TAG .. "remarque : " .. fmt:format(...))
end

-- Fichiers présents dans <mod>/<sub>/ (sous-dossiers compris) de tous les mods chargés.
local function files_in(sub)
	local found = {}
	local function scan(dir)
		for _, f in ipairs(core.get_dir_list(dir, false) or {}) do
			found[f] = true
		end
		for _, d in ipairs(core.get_dir_list(dir, true) or {}) do
			scan(dir .. DIR_DELIM .. d)
		end
	end
	for _, m in ipairs(core.get_modnames()) do
		scan(core.get_modpath(m) .. DIR_DELIM .. sub)
	end
	return found
end

-- Dépendances déclarées dans mod.conf.
local declared = {[MOD] = true}
do
	local conf = Settings(core.get_modpath(MOD) .. DIR_DELIM .. "mod.conf")
	for _, key in ipairs({"depends", "optional_depends"}) do
		for _, m in ipairs((conf:get(key) or ""):split(",")) do
			declared[m:trim()] = true
		end
	end
end

local function resolve(name)
	return core.registered_aliases[name] or name
end

local function short(name)
	return (name:gsub("^" .. MOD .. ":", ""))
end

core.register_on_mods_loaded(function()
	local textures, models, sounds = files_in("textures"), files_in("models"), files_in("sounds")
	local engine_textures = {["blank.png"] = true, ["no_texture.png"] = true}
	local undeclared = {}

	local function check_texture_string(owner, s, only_own)
		if type(s) ~= "string" then
			return
		end
		for file in s:gmatch("([%w_%-%.]+%.png)") do
			if (not only_own or file:find("^" .. MOD .. "_"))
					and not textures[file] and not engine_textures[file] then
				problem("%s : texture introuvable « %s »", owner, file)
			end
		end
	end
	local function check_tiles(owner, list, only_own)
		for _, t in ipairs(list or {}) do
			check_texture_string(owner, type(t) == "table" and (t.name or t.image) or t, only_own)
		end
	end

	-- l'objet existe-t-il ? note si son mod n'est pas déclaré
	local function check_item(owner, what, name)
		if name == "" or name:find("^group:") then
			return
		end
		name = resolve(ItemStack(name):get_name())
		local def = core.registered_items[name]
		if not def then
			problem("%s : %s inconnu « %s »", owner, what, name)
			return
		end
		local origin = def.mod_origin or name:match("^([^:]+):")
		if origin and origin ~= "??" and not declared[origin] and not undeclared[origin .. name] then
			undeclared[origin .. name] = true
			note("%s : %s « %s » vient du mod « %s », absent de depends/optional_depends", owner, what, name, origin)
		end
	end

	-- un nom de nœud ou un groupe correspond-il à au moins un nœud enregistré ?
	local group_has_node = {}
	for _, def in pairs(core.registered_nodes) do
		for g in pairs(def.groups or {}) do
			group_has_node[g] = true
		end
	end
	local function node_exists(n)
		local g = n:match("^group:(.+)$")
		if g then
			return group_has_node[g] == true
		end
		return n == "air" or core.registered_nodes[resolve(n)] ~= nil
	end

	-- 1. Objets et nœuds du mod (sauf œufs de mobs, vus en 4)
	local n_items, n_nodes = 0, 0
	for name, def in pairs(core.registered_items) do
		if name:find("^" .. MOD .. ":") then
			n_items = n_items + 1
			if core.registered_nodes[name] then
				n_nodes = n_nodes + 1
			end
			if not def.description or def.description == "" then
				note("%s : pas de description", name)
			end
			check_tiles(name, def.tiles)
			check_tiles(name, def.overlay_tiles)
			check_tiles(name, def.special_tiles)
			for _, field in ipairs({"inventory_image", "wield_image", "inventory_overlay", "wield_overlay"}) do
				check_texture_string(name .. "." .. field, def[field])
			end
			local drop = def.drop
			if type(drop) == "string" then
				check_item(name, "drop", drop)
			elseif type(drop) == "table" then
				for _, entry in ipairs(drop.items or {}) do
					for _, it in ipairs(entry.items or {}) do
						check_item(name, "drop", it)
					end
				end
			end
		end
	end

	-- 2. Recettes qui produisent un objet du mod ou en utilisent un
	local groups = {}
	for _, def in pairs(core.registered_items) do
		for g in pairs(def.groups or {}) do
			groups[g] = true
		end
	end
	local n_recipes = 0
	for name in pairs(core.registered_items) do
		for _, r in ipairs(core.get_all_craft_recipes(name) or {}) do
			local uses_mod = name:find("^" .. MOD .. ":") ~= nil
			for _, it in pairs(r.items or {}) do
				if it:find("^" .. MOD .. ":") then
					uses_mod = true
				end
			end
			if uses_mod then
				n_recipes = n_recipes + 1
				local owner = ("recette de %s (%s)"):format(r.output or name, r.method or "normal")
				for _, it in pairs(r.items or {}) do
					local g = it:match("^group:(.+)$")
					if g then
						for one in g:gmatch("[^,]+") do
							if not groups[one] then
								problem("%s : aucun objet dans le groupe « %s »", owner, one)
							end
						end
					else
						check_item(owner, "ingrédient", it)
					end
				end
			end
		end
	end

	-- 3. Décorations
	local n_deco = 0
	for _, d in pairs(core.registered_decorations) do
		if d.name and d.name:find("^" .. MOD .. ":") then
			n_deco = n_deco + 1
			for _, n in ipairs(type(d.decoration) == "table" and d.decoration or {d.decoration}) do
				if type(n) == "string" and not core.registered_nodes[resolve(n)] then
					problem("décoration %s : nœud inconnu « %s »", d.name, n)
				end
			end
			for _, n in ipairs(type(d.place_on) == "table" and d.place_on or {d.place_on}) do
				if type(n) == "string" and not node_exists(n) then
					problem("décoration %s : place_on inconnu « %s »", d.name, n)
				end
			end
		end
	end

	-- 4. Mobs (entités Mobs Redo) et projectiles
	local n_mobs, n_arrows = 0, 0
	local mob_names = {}
	for name, def in pairs(core.registered_entities) do
		if name:find("^" .. MOD .. ":") then
			local props = def.initial_properties or def
			if def._cmi_is_mob then
				n_mobs = n_mobs + 1
				mob_names[#mob_names + 1] = name
				if not core.registered_items[name] then
					problem("%s : pas d'œuf (mobs:register_egg)", name)
				end
			else
				n_arrows = n_arrows + 1
			end
			local mesh = props.mesh or def.mesh
			if mesh and not models[mesh] then
				problem("%s : modèle introuvable « %s »", name, mesh)
			end
			local function walk(t)
				if type(t) == "table" then
					for _, v in pairs(t) do walk(v) end
				else
					check_texture_string(name, t)
				end
			end
			walk(props.textures)
			walk(def.textures)
			walk(def.child_texture)
			for _, d in ipairs(def.drops or {}) do
				check_item(name, "drop", d.name)
			end
			-- sons (Mobs Redo : sounds = {random = "nom" ou {name, gain, pitch}, distance = n})
			for key, snd in pairs(def.sounds or {}) do
				local sname = type(snd) == "table" and snd.name or snd
				if type(sname) == "string" and sname ~= "" then
					local found = sounds[sname .. ".ogg"]
					for i = 0, 9 do
						found = found or sounds[("%s.%d.ogg"):format(sname, i)]
					end
					if not found then
						problem("%s : son « %s » (%s) introuvable dans un sounds/", name, sname, key)
					end
					if type(snd) == "table" and ((snd.gain or 1) <= 0 or (snd.pitch or 1) <= 0) then
						problem("%s : son « %s » avec gain ou pitch nul ou négatif", name, sname)
					end
				end
			end
			-- aliments : un animal apprivoisable dont aucun aliment n'existe ne peut pas être nourri
			if def._cmi_is_mob and type(def.follow) == "table" and #def.follow > 0 then
				local ok = false
				for _, it in ipairs(def.follow) do
					if it:find("^group:") or core.registered_items[resolve(it)] then
						ok = true
						break
					end
				end
				if not ok then
					note("%s : aucun aliment de follow n'existe dans ce jeu", name)
				end
			end
		end
	end
	table.sort(mob_names)

	-- 5. Règles de spawn (ABM ou LBM « <mob> spawning » de Mobs Redo)
	local rules = {}
	local function collect(list)
		for _, r in ipairs(list) do
			local mob = r.label and r.label:match("^(" .. MOD .. ":[%w_]+) spawning$")
			if mob then
				rules[mob] = rules[mob] or {}
				table.insert(rules[mob], r)
			end
		end
	end
	collect(core.registered_abms)
	collect(core.registered_lbms)
	local spawnable, never, no_rule = 0, {}, {}
	for _, mob in ipairs(mob_names) do
		local list = rules[mob]
		if not list then
			no_rule[#no_rule + 1] = short(mob)
		else
			local ok = false
			for _, r in ipairs(list) do
				local nodes_ok, neigh_ok = false, r.neighbors == nil
				for _, n in ipairs(type(r.nodenames) == "table" and r.nodenames or {r.nodenames}) do
					nodes_ok = nodes_ok or node_exists(n)
				end
				for _, n in ipairs(type(r.neighbors) == "table" and r.neighbors or {r.neighbors}) do
					neigh_ok = neigh_ok or node_exists(n)
				end
				ok = ok or (nodes_ok and neigh_ok)
			end
			if ok then
				spawnable = spawnable + 1
			else
				never[#never + 1] = short(mob)
			end
		end
	end
	if #never > 0 then
		note("%d mob(s) sans nœud de spawn ou voisin requis dans ce jeu, n'apparaîtront jamais : %s",
			#never, table.concat(never, ", "))
	end
	if #no_rule > 0 and core.settings:get_bool("mobs_spawn") ~= false then
		note("%d mob(s) sans règle de spawn : %s", #no_rule, table.concat(no_rule, ", "))
	end

	core.log("action", TAG .. ("bilan : objets=%d noeuds=%d recettes=%d decorations=%d mobs=%d projectiles=%d spawnables=%d problemes=%d remarques=%d")
		:format(n_items, n_nodes, n_recipes, n_deco, n_mobs, n_arrows, spawnable, problems, notes))
end)
LUA

{
	cat <<CONF
mg_name = v7
bind_address = 127.0.0.1
server_announce = false
enable_rollback_recording = false
deprecated_lua_api_handling = log
debug_log_level = action
CONF
	[ -n "${EXTRA_CONF:-}" ] && printf '%s\n' "$EXTRA_CONF"
} > "$CONF"

echo "Luanti : $("$LUANTI" --version 2>/dev/null | head -1)  |  jeu : $GAMEID  |  mod : $MODNAME"
echo "Mods : $(test_mods | tr '\n' ' ')$(extra_worldmods | while IFS= read -r p; do mods_in "$p"; done | tr '\n' ' ')"
PID="$(start_server "$WORLD" "$CONF" "$LOG" "$WORK/console.txt")"
started=0; t=0
while kill -0 "$PID" 2>/dev/null; do
	if grep -q "listening on" "$LOG" 2>/dev/null; then started=1; break; fi
	[ "$t" -ge "$START_TIMEOUT" ] && break
	sleep 1; t=$((t + 1))
done
[ "$started" = 1 ] && sleep "$RUN_AFTER_START"   # laisse tourner core.after / timers
stop_server "$PID"

echo "------------------------------------------------------------------"
status=0
if [ "$started" != 1 ]; then
	echo "ÉCHEC : le serveur n'a pas démarré (crash au chargement ou timeout ${START_TIMEOUT}s)."
	tail -20 "$WORK/console.txt" 2>/dev/null | sed 's/^/  /'
	status=1
fi
analyse_log "$LOG" || status=1
bilan="$(grep "\[$HELPER_NAME\] bilan" "$LOG")"
if [ -z "$bilan" ]; then
	[ "$started" = 1 ] && echo "ÉCHEC : le mod d'aide n'a pas rendu de bilan."
	status=1
elif ! echo "$bilan" | grep -q "problemes=0 "; then
	echo "ÉCHEC : problèmes de contenu (lignes PROBLÈME ci-dessus)."
	status=1
fi
[ "$status" = 0 ] && echo "OK : '$MODNAME' se charge sans erreur ni problème de contenu."
echo "Log complet : $LOG"
exit $status

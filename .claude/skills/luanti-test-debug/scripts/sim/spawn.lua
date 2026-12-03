-- Scénario « spawn » : où chaque mob d'animalworld peut-il apparaître dans un monde Minetest Game généré ?
-- Mobs Redo ne fait apparaître un mob que si un joueur est proche : impossible en headless. Ce scénario
-- rejoue donc les conditions de spawn_action de Mobs Redo sur le terrain réellement généré (mapgen v7,
-- graine fixe), dans une grille de régions :
--   nœud de spawn (nodenames de l'ABM/LBM « <mob> spawning », groupes compris) → hauteur (le nœud et
--   celui du dessus entre min_height et max_height) → place libre au-dessus (hauteur de la collisionbox,
--   nœuds non « walkable ») → voisin requis dans le cube 3×3×3 → lumière au-dessus entre min_light et
--   max_light, à midi et/ou à minuit selon day_toggle → biomes (si la règle en impose).
-- Les règles de lumière et day_toggle sont lues dans la fermeture de Mobs Redo (debug.getupvalue) :
-- sim.sh déclare le mod d'aide dans secure.trusted_mods pour cela (monde de test uniquement).
-- Le hasard (chance, interval) et le nombre maximal (active_object_count) ne sont pas simulés : ils sont
-- affichés. Chaque mob est classé :
--   possible     au moins un emplacement valide dans les régions explorées (biomes donnés) ;
--   IMPOSSIBLE   aucun nœud de spawn, ou aucun voisin requis, n'existe dans ce jeu : certain ;
--   non trouvé   aucun emplacement valide dans les régions explorées, avec l'étape qui élimine tous les
--                candidats. Peut venir de l'échantillon (biome absent : toundra, glacier…) : agrandir
--                la grille (-o sim_grid=7 -o sim_spacing=700) avant de conclure.
-- Options : sim_mobs, sim_grid (5 : grille 5 × 5), sim_spacing (400), sim_size (80), sim_ymin (-40),
-- sim_ymax (120), sim_cap (40 : candidats retenus au plus par mob et par région).
local SIM = ...

local GRID = SIM.setting("grid", 5)
local SPACING = SIM.setting("spacing", 400)
local SIZE = SIM.setting("size", 80)
local YMIN, YMAX = SIM.setting("ymin", -40), SIM.setting("ymax", 120)
local CAP = SIM.setting("cap", 40)

local ie = SIM.ie
local mobs_list = SIM.mobs()

-- Règles de spawn par mob, avec les valeurs capturées par la fermeture de Mobs Redo
local function upvalues(fn)
	local t = {}
	if not ie or type(fn) ~= "function" then
		return t
	end
	for i = 1, 200 do
		local n, v = ie.debug.getupvalue(fn, i)
		if not n then
			break
		end
		t[n] = v
	end
	return t
end

local function as_list(v)
	return type(v) == "table" and v or {v}
end

-- ensemble des content id correspondant à une liste de noms ou de groupes
local function id_set(list)
	local set, any = {}, false
	for _, n in ipairs(as_list(list)) do
		local g = n:match("^group:(.+)$")
		if g then
			for name, def in pairs(core.registered_nodes) do
				if (def.groups or {})[g] then
					set[core.get_content_id(name)] = true
					any = true
				end
			end
		else
			n = core.registered_aliases[n] or n
			if core.registered_nodes[n] then
				set[core.get_content_id(n)] = true
				any = true
			end
		end
	end
	return set, any
end

local STAGES = {"noeud", "hauteur", "place", "voisin", "lumiere", "biome"}
local STAGE_LABEL = {noeud = "nœud de spawn", hauteur = "hauteur", place = "place libre au-dessus",
	voisin = "voisin requis", lumiere = "lumière", biome = "biome"}

local rules, by_node = {}, {}
for _, m in ipairs(mobs_list) do
	local function add(r, kind)
		if r.label ~= m.name .. " spawning" then
			return
		end
		local up = upvalues(r.action)
		local rule = {mob = m, kind = kind, interval = r.interval, chance = r.chance or up.chance,
			aoc = up.aoc, min_light = up.min_light, max_light = up.max_light, day_toggle = up.day_toggle,
			min_h = up.min_height or r.min_y or -31000, max_h = up.max_height or r.max_y or 31000,
			biomes = type(up.def) == "table" and up.def.biomes or nil,
			count = {}, total = 0, regions = 0, found_biomes = {}}
		local nodes, nodes_any = id_set(r.nodenames)
		rule.nodes_any = nodes_any
		if r.neighbors then
			rule.neigh, rule.neigh_any = id_set(r.neighbors)
		end
		local box = m.def.initial_properties and m.def.initial_properties.collisionbox or m.def.collisionbox
		rule.height = box and math.max(0, box[5] - box[2]) or 1
		for s in ipairs(STAGES) do
			rule.count[s] = 0
		end
		for id in pairs(nodes) do
			by_node[id] = by_node[id] or {}
			table.insert(by_node[id], rule)
		end
		rules[#rules + 1] = rule
		m.rules = m.rules or {}
		table.insert(m.rules, rule)
	end
	for _, r in ipairs(core.registered_abms) do add(r, "ABM") end
	for _, r in ipairs(core.registered_lbms) do add(r, "LBM") end
end

local walkable = {}
for name, def in pairs(core.registered_nodes) do
	walkable[core.get_content_id(name)] = def.walkable ~= false
end

local function light_ok(rule, pos)
	if rule.min_light == nil then
		return true -- règle de lumière inconnue (environnement non sécurisé indisponible)
	end
	local function within(tod)
		local l = core.get_node_light(pos, tod)
		return l and l >= rule.min_light and l <= rule.max_light
	end
	if rule.day_toggle == true then
		return within(0.5)
	elseif rule.day_toggle == false then
		return within(0)
	end
	return within(0.5) or within(0)
end

local function scan(p1, p2)
	local vm = core.get_voxel_manip()
	local e1, e2 = vm:read_from_map(p1, p2)
	local area = VoxelArea:new({MinEdge = e1, MaxEdge = e2})
	local data = vm:get_data()
	local seen = {}
	for z = p1.z + 1, p2.z - 1 do
		for y = p1.y + 1, p2.y - 3 do
			local vi = area:index(p1.x + 1, y, z)
			for x = p1.x + 1, p2.x - 1 do
				local list = by_node[data[vi]]
				if list then
					for _, rule in ipairs(list) do
						if (seen[rule] or 0) < CAP then
							local c = rule.count
							c[1] = c[1] + 1
							if y >= rule.min_h and y + 1 <= rule.max_h then
								c[2] = c[2] + 1
								local free = true
								for n = 0, math.floor(rule.height) do
									if y + 1 + n > p2.y or walkable[data[vi + area.ystride * (1 + n)]] then
										free = false
										break
									end
								end
								if free then
									c[3] = c[3] + 1
									local near = rule.neigh == nil
									if not near then
										for dz = -1, 1 do
											for dy = -1, 1 do
												for dx = -1, 1 do
													if rule.neigh[data[vi + dx + dy * area.ystride + dz * area.zstride]] then
														near = true
													end
												end
											end
										end
									end
									if near then
										c[4] = c[4] + 1
										local above = vector.new(x, y + 1, z)
										if light_ok(rule, above) then
											c[5] = c[5] + 1
											local bdata = core.get_biome_data(above)
											local biome = bdata and core.get_biome_name(bdata.biome) or "?"
											local ok = true
											if type(rule.biomes) == "table" then
												ok = false
												for _, b in ipairs(rule.biomes) do
													ok = ok or b == biome
												end
											end
											if ok then
												c[6] = c[6] + 1
												rule.total = rule.total + 1
												rule.found_biomes[biome] = (rule.found_biomes[biome] or 0) + 1
												seen[rule] = (seen[rule] or 0) + 1
												if seen[rule] == 1 then
													rule.regions = rule.regions + 1
												end
											end
										end
									end
								end
							end
						end
					end
				end
				vi = vi + 1
			end
		end
	end
end

local function report()
	local possible, impossible, missing = 0, {}, {}
	for _, m in ipairs(mobs_list) do
		local best, info = nil, {}
		for _, r in ipairs(m.rules or {}) do
			if not best or r.total > best.total then
				best = r
			end
		end
		if not best then
			impossible[#impossible + 1] = m.short
			SIM.log("%-14s IMPOSSIBLE : aucune règle de spawn", m.short)
		else
			info[#info + 1] = ("1/%s toutes les %s s, max %s"):format(best.chance or "?", best.interval or "?", best.aoc or "?")
			if best.min_light then
				info[#info + 1] = ("lumière %d-%d%s"):format(best.min_light, best.max_light,
					best.day_toggle == true and " (jour)" or best.day_toggle == false and " (nuit)" or "")
			end
			if best.min_h > -31000 or best.max_h < 31000 then
				info[#info + 1] = ("y %d..%d"):format(best.min_h, best.max_h)
			end
			if best.total > 0 then
				possible = possible + 1
				local b = {}
				for name, n in pairs(best.found_biomes) do
					b[#b + 1] = {name, n}
				end
				table.sort(b, function(x, y) return x[2] > y[2] end)
				local names = {}
				for i = 1, math.min(4, #b) do
					names[i] = b[i][1]
				end
				SIM.log("%-14s possible : %d région(s) sur %d, biomes %s | %s", m.short, best.regions, GRID * GRID,
					table.concat(names, ", "), table.concat(info, ", "))
			elseif not best.nodes_any or (best.neigh and not best.neigh_any) then
				impossible[#impossible + 1] = m.short
				SIM.log("%-14s IMPOSSIBLE : aucun %s n'existe dans ce jeu | %s", m.short,
					best.nodes_any and "voisin requis" or "nœud de spawn", table.concat(info, ", "))
			else
				missing[#missing + 1] = m.short
				local why = "?"
				for s, key in ipairs(STAGES) do
					if best.count[s] == 0 then
						why = s == 1 and "aucun nœud de spawn dans les régions explorées"
							or ("éliminé à l'étape « %s » (%d candidat(s) à l'étape précédente)"):format(STAGE_LABEL[key], best.count[s - 1])
						break
					end
				end
				SIM.log("%-14s non trouvé : %s | %s", m.short, why, table.concat(info, ", "))
			end
		end
	end
	SIM.log("impossibles : %s", #impossible > 0 and table.concat(impossible, ", ") or "aucun")
	SIM.log("non trouvés : %s", #missing > 0 and table.concat(missing, ", ") or "aucun")
	SIM.finish(("bilan : mobs=%d possibles=%d impossibles=%d non_trouves=%d regions=%d graine=%s")
		:format(#mobs_list, possible, #impossible, #missing, GRID * GRID, core.get_mapgen_setting("seed")))
end

-- régions de la grille, générées et analysées une par une
local regions = {}
local half = math.floor(GRID / 2)
for i = -half, GRID - 1 - half do
	for j = -half, GRID - 1 - half do
		local c = vector.new(i * SPACING, 0, j * SPACING)
		regions[#regions + 1] = {vector.new(c.x - SIZE / 2, YMIN, c.z - SIZE / 2), vector.new(c.x + SIZE / 2 - 1, YMAX, c.z + SIZE / 2 - 1)}
	end
end

core.after(1, function()
	if not ie then
		SIM.log("attention : environnement non sécurisé indisponible, la lumière n'est pas vérifiée")
	end
	SIM.log("%d mobs, %d règles de spawn, %d régions de %d×%d (y %d..%d)", #mobs_list, #rules, #regions, SIZE, SIZE, YMIN, YMAX)
	local k = 0
	local function next_region()
		k = k + 1
		if k > #regions then
			return report()
		end
		local r = regions[k]
		core.emerge_area(r[1], r[2], function(_, _, remaining)
			if remaining > 0 then
				return
			end
			scan(r[1], r[2])
			core.after(0, next_region)
		end)
	end
	next_region()
end)

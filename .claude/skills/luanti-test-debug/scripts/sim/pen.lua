-- Scénario « pen » (enclos clôturés) : chaque animal qui marche (terrestre et amphibie) dans son propre
-- enclos de clôtures en bois de Minetest Game (default:fence_wood, 1 nœud de haut pour les collisions
-- sans enable_fence_tall), sur de l'herbe, avec une marche d'1 bloc au milieu (2 × 4) pour vérifier qu'il
-- peut encore grimper sur un relief normal. Autour : 3 nœuds d'herbe puis un mur de verre (compte les
-- évadés sans les perdre).
-- Mesures par mob : évadés (passés de l'autre côté de la clôture), temps perché SUR une clôture,
-- « bonds » (montée de plus de 1,4 nœud en 0,25 s : le moteur le hisse d'un coup grâce à stepheight),
-- individus montés sur la marche, distance moyenne.
-- Échec si un animal s'évade. Options : sim_mobs, sim_duration (120), sim_per_type (3).
local SIM = ...

local DURATION = SIM.setting("duration", 120)
local PER_TYPE = SIM.setting("per_type", 3)
local PITCH, COLS = 18, 10
local F1, F2 = 4, 13 -- lignes de clôture (intérieur 5..12)

local list = {}
for _, m in ipairs(SIM.mobs()) do
	if m.kind == "terrestre" or m.kind == "amphibie" then
		list[#list + 1] = m
	end
end
if #list == 0 then
	SIM.check(false, "aucun animal marcheur ne correspond au filtre")
	core.after(1, SIM.finish)
	return
end

local rows = math.ceil(#list / COLS)
local P1 = vector.new(0, -2, 0)
local P2 = vector.new(math.min(#list, COLS) * PITCH - 1, 6, rows * PITCH - 1)

local function origin(i)
	return (i - 1) % COLS * PITCH, math.floor((i - 1) / COLS) * PITCH
end

local function build()
	SIM.build(P1, P2, function(x, y, z)
		local lx, lz = x % PITCH, z % PITCH
		if y < 0 then
			return "default:dirt"
		elseif y == 0 then
			return "default:dirt_with_grass"
		elseif lx == 0 or lx == PITCH - 1 or lz == 0 or lz == PITCH - 1 then
			return y <= 4 and "default:glass" or "air"
		elseif y == 1 and (((lx == F1 or lx == F2) and lz >= F1 and lz <= F2)
				or ((lz == F1 or lz == F2) and lx >= F1 and lx <= F2)) then
			return "default:fence_wood"
		elseif y == 1 and lx >= 8 and lx <= 9 and lz >= 7 and lz <= 10 then
			return "default:dirt_with_grass" -- marche d'1 bloc
		end
		return "air"
	end)
end

local function is_fence(name)
	return core.get_item_group(name, "fence") > 0
end

local function run()
	core.set_timeofday(0.5)
	local trackers = {}
	for i, m in ipairs(list) do
		local ox, oz = origin(i)
		for k = 1, PER_TYPE do
			-- grille de 2 colonnes dans l'intérieur (5..12), loin de la marche (8..9 × 7..10) et des clôtures
			local rows_k = math.ceil(PER_TYPE / 2)
			local pos = vector.new(ox + 6 + (k - 1) % 2 * 5, 1,
				oz + 6 + math.floor((k - 1) / 2) * (rows_k > 1 and 5 / (rows_k - 1) or 0))
			local t = SIM.spawn(m.name, pos)
			t.mob, t.ox, t.oz = m, ox, oz
			t.escaped, t.perched, t.bonds, t.stepped, t.lasty = false, 0, 0, false, nil
			if t.ent then
				trackers[#trackers + 1] = t
			else
				SIM.check(false, "%s : impossible de le faire apparaître", m.short)
			end
		end
	end
	SIM.log("%d animaux marcheurs, %d individus, enclos clôturés 8 × 8, %d s", #list, #trackers, DURATION)

	SIM.watch(trackers, DURATION, function(time, t, pos)
		local lx, lz = pos.x - t.ox, pos.z - t.oz
		local e = t.ent
		local v = t.obj:get_velocity() or vector.zero()
		-- 2 dernières secondes : état Mobs Redo, hauteur, vitesse verticale, nœud sous les pieds
		t.hist = t.hist or {}
		table.insert(t.hist, ("%.2f:%s y=%.2f vy=%.1f sur=%s"):format(time, e.state or "?", pos.y, v.y,
			(e.standing_on or "?"):gsub("^default:", "")))
		if #t.hist > 8 then table.remove(t.hist, 1) end
		if not t.escaped and (lx < F1 - 0.4 or lx > F2 + 0.4 or lz < F1 - 0.4 or lz > F2 + 0.4) then
			t.escaped = true
			SIM.log("évasion : %s à %.1f s | %s", t.mob.short, time, table.concat(t.hist, " ; "))
		end
		local cb = t.ent.prop and t.ent.prop.collisionbox or {0, 0}
		local feet = pos.y + cb[2]
		if is_fence(core.get_node(vector.new(pos.x, feet - 0.3, pos.z)).name) then
			t.perched = t.perched + 0.25
		end
		if t.lasty and pos.y - t.lasty > 1.4 then
			t.bonds = t.bonds + 1
		end
		t.lasty = pos.y
		if lx >= 7.5 and lx <= 9.5 and lz >= 6.5 and lz <= 10.5 and feet > 1.3 then
			t.stepped = true
		end
	end, function()
		local esc_total, perch_total, bond_total = 0, 0, 0
		for _, m in ipairs(list) do
			local n, esc, perch, bonds, stepped, dist, dead = 0, 0, 0, 0, 0, 0, 0
			for _, t in ipairs(trackers) do
				if t.mob == m then
					n = n + 1
					if t.escaped then esc = esc + 1 end
					if t.stepped then stepped = stepped + 1 end
					if t.dead then dead = dead + 1 end
					perch, bonds, dist = perch + t.perched, bonds + t.bonds, dist + t.dist
				end
			end
			local flags = {}
			if esc > 0 then flags[#flags + 1] = ("ÉVADÉS %d/%d"):format(esc, n) end
			if perch > 0 then flags[#flags + 1] = ("%.1f s perché sur la clôture"):format(perch) end
			if bonds > 0 then flags[#flags + 1] = ("%d bonds"):format(bonds) end
			if dead > 0 then flags[#flags + 1] = ("%d mort(s)"):format(dead) end
			SIM.log("%-14s sh=%-4s marche %d/%d, distance moy. %5.1f%s", m.short,
				tostring(m.def.stepheight or (m.def.initial_properties or {}).stepheight or "?"), stepped, n, dist / n,
				#flags > 0 and "  | " .. table.concat(flags, ", ") or "")
			SIM.check(esc == 0, "%s : %d évadé(s) sur %d", m.short, esc, n)
			if esc > 0 then esc_total = esc_total + 1 end
			if perch > 0 then perch_total = perch_total + 1 end
			if bonds > 0 then bond_total = bond_total + 1 end
		end
		SIM.finish(("bilan : animaux=%d individus=%d mobs_evades=%d mobs_perches=%d mobs_bonds=%d duree=%d")
			:format(#list, #trackers, esc_total, perch_total, bond_total, DURATION))
	end)
end

core.after(1, function()
	SIM.prepare(P1, P2, function()
		build()
		core.after(1, run)
	end)
end)

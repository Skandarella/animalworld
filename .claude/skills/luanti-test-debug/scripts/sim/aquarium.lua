-- Scénario « aquarium » : chaque animal aquatique d'animalworld (nageur et fond) dans deux aquariums
-- côte à côte, pleins d'eau, murs de verre, ouverts au-dessus :
--   A « vide »   : fond de sable, eau seulement ;
--   B « décoré » : mêmes dimensions, avec varech (default:sand_with_kelp), coraux enracinés
--                  (default:coral_green/pink/cyan) et blocs de corail (default:coral_brown/orange/skeleton).
-- Mesures par mob et par aquarium : morts (heure et nœud), PV perdus et leur CAUSE (relevée dans
-- check_for_death de Mobs Redo : « environment:air », « suffocation:<nœud> »…), temps hors de l'eau.
-- Options : sim_mobs, sim_duration (300), sim_per_type (2), sim_size (6 : intérieur 6 × 6), sim_depth (4),
-- sim_scare (0 ; 1 = un « joueur » se tient devant chaque aquarium : les animaux dont runaway_from contient
-- "player" le fuient comme dans do_runaway_from de Mobs Redo, faute de vrai joueur en headless).
local SIM = ...

local DURATION = SIM.setting("duration", 300)
local PER_TYPE = SIM.setting("per_type", 2)
local SIZE = SIM.setting("size", 6)
local DEPTH = SIM.setting("depth", 4)
local PITCH = SIZE + 4
local SCARE = SIM.setting("scare", 0) == 1

local function fears_player(def)
	for _, n in ipairs(type(def.runaway_from) == "table" and def.runaway_from or {}) do
		if n == "player" then
			return true
		end
	end
	return false
end

local list = {}
for _, m in ipairs(SIM.mobs()) do
	if m.kind == "nageur" or m.kind == "fond" then
		list[#list + 1] = m
	end
end
if #list == 0 then
	SIM.check(false, "aucun animal aquatique ne correspond au filtre")
	core.after(1, SIM.finish)
	return
end

-- aquarium (i = mob, v = 1 vide / 2 décoré) : origine du coin intérieur
local function origin(i, v)
	return (v - 1) * PITCH, (i - 1) * PITCH
end
local P1 = vector.new(-1, -2, -1)
local P2 = vector.new(2 * PITCH, DEPTH + 2, #list * PITCH)

local function build()
	SIM.build(P1, P2, function(x, y, z)
		local lx, lz = x % PITCH, z % PITCH
		local inside = lx >= 1 and lx <= SIZE and lz >= 1 and lz <= SIZE
		local wall = lx >= 0 and lx <= SIZE + 1 and lz >= 0 and lz <= SIZE + 1 and not inside
		if y == -1 and (inside or wall) then
			return inside and "default:sand" or "default:glass"
		elseif y >= 0 and y < DEPTH then
			return inside and "default:water_source" or wall and "default:glass" or "air"
		elseif y == DEPTH and wall then
			return "default:glass" -- rebord : l'eau ne déborde pas
		end
		return "air"
	end)
	-- décor de l'aquarium B : plantes enracinées dans le fond, blocs de corail posés sur le fond
	local rooted = {"default:sand_with_kelp", "default:coral_green", "default:coral_pink", "default:coral_cyan"}
	local blocks = {"default:coral_brown", "default:coral_orange", "default:coral_skeleton"}
	for i = 1, #list do
		local ox, oz = origin(i, 2)
		local k = 0
		for dx = 1, SIZE, 2 do
			for dz = 1, SIZE, 2 do
				k = k + 1
				local p = vector.new(ox + dx, -1, oz + dz)
				local name = rooted[k % #rooted + 1]
				core.set_node(p, {name = name, param2 = name == "default:sand_with_kelp" and 16 * (DEPTH - 1) or 0})
				if k % 3 == 0 then
					core.set_node(vector.new(ox + dx + 1, 0, oz + dz), {name = blocks[k % #blocks + 1]})
				end
			end
		end
	end
end

local function run()
	core.set_timeofday(0.5)
	local trackers = {}
	for i, m in ipairs(list) do
		for v = 1, 2 do
			local ox, oz = origin(i, v)
			for k = 1, PER_TYPE do
				local pos = vector.new(ox + SIZE / 2 + 0.5, m.kind == "fond" and 0 or math.floor(DEPTH / 2),
					oz + 1.5 + (k - 1) * (SIZE - 2) / math.max(1, PER_TYPE - 1))
				local t = SIM.spawn(m.name, pos)
				t.mob, t.tank, t.out = m, v == 1 and "vide" or "décoré", 0
				-- « joueur » debout devant la vitre avant, les yeux au niveau de l'eau
				t.viewer = vector.new(ox + SIZE / 2 + 0.5, DEPTH - 1, oz - 2)
				if t.ent then
					trackers[#trackers + 1] = t
				else
					SIM.check(false, "%s : impossible de le faire apparaître", m.short)
				end
			end
		end
	end
	SIM.log("%d animaux aquatiques, %d individus, 2 aquariums %d×%d×%d chacun, %d s%s", #list, #trackers, SIZE, SIZE, DEPTH,
		DURATION, SCARE and ", joueur devant la vitre" or "")

	SIM.watch(trackers, DURATION, function(_, t, pos, node)
		if not SIM.is_water(node) then
			t.out = t.out + 0.25
		end
		local e = t.ent
		if SCARE and e.runaway and fears_player(e) and e.state ~= "runaway" and e.state ~= "die"
				and vector.distance(pos, t.viewer) < (e.view_range or 10) then
			e:yaw_to_pos(t.viewer, 3) -- direction opposée, comme Mobs Redo
			e.state = "runaway"
			e.runaway_timer = 3
			e.following = nil
		end
	end, function()
		local deaths = {vide = 0, ["décoré"] = 0}
		local all_causes = {}
		for _, m in ipairs(list) do
			for _, tank in ipairs({"vide", "décoré"}) do
				local n, dead, loss, out, causes = 0, 0, 0, 0, {}
				for _, t in ipairs(trackers) do
					if t.mob == m and t.tank == tank then
						n = n + 1
						out = out + t.out
						for c, v in pairs(t.causes) do
							causes[c] = (causes[c] or 0) + v
							all_causes[c] = (all_causes[c] or 0) + v
							loss = loss + v
						end
						if t.dead then
							dead = dead + 1
							SIM.log("mort : %s (%s) %s", m.short, tank, t.dead)
						end
					end
				end
				deaths[tank] = deaths[tank] + dead
				local cl = {}
				for c, v in pairs(causes) do
					cl[#cl + 1] = ("%s −%g"):format(c, v)
				end
				table.sort(cl)
				SIM.log("%-12s %-7s morts %d/%d, PV perdus %g%s%s", m.short, tank, dead, n, loss,
					out > 0 and (", %.1f s hors de l'eau"):format(out) or "",
					#cl > 0 and " | " .. table.concat(cl, ", ") or "")
				SIM.check(dead == 0, "%s (%s) : %d mort(s)", m.short, tank, dead)
			end
		end
		local cl = {}
		for c, v in pairs(all_causes) do
			cl[#cl + 1] = ("%s −%g"):format(c, v)
		end
		table.sort(cl)
		SIM.log("causes des PV perdus (tous) : %s", #cl > 0 and table.concat(cl, ", ") or "aucune")
		SIM.finish(("bilan : animaux=%d individus=%d morts_vide=%d morts_decore=%d duree=%d")
			:format(#list, #trackers, deaths.vide, deaths["décoré"], DURATION))
	end)
end

core.after(1, function()
	SIM.prepare(P1, P2, function()
		build()
		core.after(1, run)
	end)
end)

-- Scénario « aviary » (volières) : chaque oiseau et insecte volant (kind « volant ») et chaque oiseau
-- marcheur qui plane (fall_speed > -2, ex. robin, toucan) dans sa propre volière FERMÉE : murs et toit
-- du nœud sim_wall (default:glass par défaut), sol d'herbe. Intérieur sim_size × sim_size (5),
-- sim_height (4) de haut.
-- Mesures par mob : DÉPASSEMENT du modèle 3D à travers la paroi (demi-largeur du modèle, mesurée dans
-- les .b3d, moins la distance du centre à la paroi : ce que le joueur voit « traverser » le verre),
-- évadés (sortis du volume intérieur, avec l'historique des 2 dernières secondes :
-- position relative, vitesse, état Mobs Redo, nœud occupé), temps passé DANS une paroi, morts.
-- Échec si un animal s'évade. Options : sim_mobs, sim_duration (120), sim_per_type (3), sim_size,
-- sim_height, sim_wall (nœud des murs), sim_roof (nœud du toit ; par défaut sim_wall, ou default:glass si
-- sim_wall est une vitre). Vitres : sim_wall=xpanes:pane_flat (murs orientés, poteaux reliés aux angles).
local SIM = ...

local DURATION = SIM.setting("duration", 120)
local PER_TYPE = SIM.setting("per_type", 3)
local SIZE = SIM.setting("size", 5)
local HEIGHT = SIM.setting("height", 4)
local WALL = SIM.setting("wall", "default:glass")
local PANE = WALL:match("^(xpanes:.+)_flat$") -- vitre : nom de la version reliée (angles)
local ROOF = SIM.setting("roof", PANE and "default:glass" or WALL)
local PITCH, COLS = SIZE + 4, 8

-- demi-largeur des modèles (pose de repos, .b3d, 10 unités = 1 nœud) ; boîtes de collision de 0,1 à 0,4
local MODEL = {bat = 0.53, owl = 0.57, parrotflying = 1.41, stellerseagle = 0.91, vulture = 0.90, puffin = 0.41,
	blackbird = 0.56, parrot = 1.41, robin = 0.29, toucan = 0.62, roadrunner = 0.71, blackgrouse = 0.56,
	dragonfly = 0.36, wasp = 0.21, mosquito = 0.09}

local list = {}
for _, m in ipairs(SIM.mobs()) do
	local glider = not m.def.fly and (m.def.fall_speed or -10) > -2
	if m.kind == "volant" or glider then
		list[#list + 1] = m
	end
end
if #list == 0 then
	SIM.check(false, "aucun animal volant ne correspond au filtre")
	core.after(1, SIM.finish)
	return
end
if not core.registered_nodes[WALL] or not core.registered_nodes[ROOF] then
	SIM.check(false, "nœud de paroi ou de toit inconnu : %s / %s", WALL, ROOF)
	core.after(1, SIM.finish)
	return
end

local rows = math.ceil(#list / COLS)
local P1 = vector.new(0, -1, 0)
local P2 = vector.new(math.min(#list, COLS) * PITCH - 1, HEIGHT + 2, rows * PITCH - 1)

local function origin(i)
	return (i - 1) % COLS * PITCH, math.floor((i - 1) / COLS) * PITCH
end

-- intérieur : lx, lz de 2 à SIZE + 1 ; y de 1 à HEIGHT ; parois en lx/lz = 1 et SIZE + 2, toit en y = HEIGHT + 1
local function build()
	SIM.build(P1, P2, function(x, y, z)
		local lx, lz = x % PITCH, z % PITCH
		local inside = lx >= 2 and lx <= SIZE + 1 and lz >= 2 and lz <= SIZE + 1
		local shell = lx >= 1 and lx <= SIZE + 2 and lz >= 1 and lz <= SIZE + 2
		if y == -1 then
			return "default:dirt"
		elseif y == 0 then
			return "default:dirt_with_grass"
		elseif shell and y == HEIGHT + 1 then
			return ROOF
		elseif shell and not inside and y <= HEIGHT and not PANE then
			return WALL
		end
		return "air"
	end)
	if PANE then
		-- vitres posées une à une : à plat le long des murs (param2 0 le long de x, 1 le long de z),
		-- version reliée aux angles (le moteur calcule les liaisons avec connects_to)
		for i = 1, #list do
			local ox, oz = origin(i)
			for y = 1, HEIGHT do
				for l = 1, SIZE + 2 do
					for _, c in ipairs({{l, 1}, {l, SIZE + 2}, {1, l}, {SIZE + 2, l}}) do
						local corner = (c[1] == 1 or c[1] == SIZE + 2) and (c[2] == 1 or c[2] == SIZE + 2)
						local along_z = c[1] == 1 or c[1] == SIZE + 2
						core.set_node(vector.new(ox + c[1], y, oz + c[2]), corner and {name = PANE}
							or {name = WALL, param2 = along_z and 1 or 0})
					end
				end
			end
		end
	end
end

local function run()
	core.set_timeofday(0.5)
	local trackers = {}
	for i, m in ipairs(list) do
		local ox, oz = origin(i)
		for k = 1, PER_TYPE do
			local pos = vector.new(ox + 2 + SIZE / 2, 1 + (k - 1) % math.max(1, HEIGHT - 1),
				-- intérieur de 1,5 à SIZE + 1,5 : 1 nœud de marge avec les parois
				oz + 2.5 + (k - 1) * (SIZE - 2) / math.max(1, PER_TYPE - 1))
			local t = SIM.spawn(m.name, pos)
			t.mob, t.ox, t.oz, t.inwall, t.escaped = m, ox, oz, 0, false
			t.reach, t.protrude, t.visible = MODEL[m.short] or 0, 0, 0
			if t.ent then trackers[#trackers + 1] = t end
		end
	end
	SIM.log("%d volants, %d individus, volières fermées %d × %d × %d, murs %s, toit %s, %d s", #list, #trackers,
		SIZE, SIZE, HEIGHT, WALL, ROOF, DURATION)

	SIM.watch(trackers, DURATION, function(time, t, pos)
		local lx, lz = pos.x - t.ox, pos.z - t.oz
		local v = t.obj:get_velocity() or vector.zero()
		local here = core.get_node(pos).name
		-- limite physique de la paroi : face intérieure d'un bloc (1,5 / SIZE + 1,5), ou plan d'une vitre,
		-- fine et posée au MILIEU de son nœud (1,0 / SIZE + 2,0) : longer une vitre met l'oiseau dans sa case
		local lo, hi = 1.5, SIZE + 1.5
		if PANE then lo, hi = 1.0, SIZE + 2.0 end
		if (here == WALL or here == ROOF or (PANE and here == PANE))
				and (not PANE or math.min(math.abs(lx - lo), math.abs(lx - hi), math.abs(lz - lo), math.abs(lz - hi)) < 0.1) then
			t.inwall = t.inwall + 0.25
		end
		t.hist = t.hist or {}
		table.insert(t.hist, ("%.2f:%s l=(%.2f,%.2f,%.2f) v=(%.1f,%.1f,%.1f) dans=%s"):format(time, t.ent.state or "?",
			lx, pos.y, lz, v.x, v.y, v.z, (here:gsub("^default:", ""))))
		if #t.hist > 8 then table.remove(t.hist, 1) end
		local dist = math.min(lx - lo, hi - lx, lz - lo, hi - lz)
		local protrude = t.reach - dist
		t.protrude = math.max(t.protrude, protrude)
		if protrude > 0.1 then
			t.visible = t.visible + 0.25
		end
		local out = lx < lo - 0.05 or lx > hi + 0.05 or lz < lo - 0.05 or lz > hi + 0.05
			or pos.y > HEIGHT + 0.5 or pos.y < 0.4
		if out and not t.escaped then
			t.escaped = true
			SIM.log("évasion : %s à %.1f s | %s", t.mob.short, time, table.concat(t.hist, " ; "))
		end
	end, function()
		local esc_mobs, vis_mobs = 0, 0
		for _, m in ipairs(list) do
			local n, esc, inwall, dead, protrude, visible = 0, 0, 0, 0, 0, 0
			for _, t in ipairs(trackers) do
				if t.mob == m then
					n = n + 1
					if t.escaped then esc = esc + 1 end
					if t.dead then dead = dead + 1 end
					inwall = inwall + t.inwall
					protrude, visible = math.max(protrude, t.protrude), visible + t.visible
				end
			end
			local flags = {}
			if visible > 0 then
				flags[#flags + 1] = ("dépasse jusqu'à %.2f nœud, %.0f %% du temps"):format(protrude, 100 * visible / (n * DURATION))
				vis_mobs = vis_mobs + 1
			end
			if esc > 0 then flags[#flags + 1] = ("ÉVADÉS %d/%d"):format(esc, n) end
			if inwall > 0 then flags[#flags + 1] = ("%.1f s dans la paroi"):format(inwall) end
			if dead > 0 then flags[#flags + 1] = ("%d mort(s)"):format(dead) end
			SIM.log("%-14s %-9s sh=%-4s%s", m.short, m.kind,
				tostring(m.def.stepheight or (m.def.initial_properties or {}).stepheight or "?"),
				#flags > 0 and "  | " .. table.concat(flags, ", ") or "")
			SIM.check(esc == 0, "%s : %d évadé(s) sur %d", m.short, esc, n)
			if esc > 0 then esc_mobs = esc_mobs + 1 end
		end
		SIM.finish(("bilan : volants=%d individus=%d mobs_evades=%d mobs_qui_depassent=%d paroi=%s duree=%d")
			:format(#list, #trackers, esc_mobs, vis_mobs, WALL, DURATION))
	end)
end

core.after(1, function()
	SIM.prepare(P1, P2, function()
		build()
		core.after(1, run)
	end)
end)

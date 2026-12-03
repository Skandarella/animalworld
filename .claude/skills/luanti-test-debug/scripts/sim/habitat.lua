-- Scénario « habitat » : chaque mob d'animalworld dans son propre enclos, observé pendant une durée fixe.
-- Monde singlenode, midi figé (time_speed = 0). Enclos de 20 × 16, murs et toit en verre (y -4..7) :
--   lx 1..8   bassin de 4 de profondeur (eau y -3..0 sur du sable)
--   lx 9..11  plage en pente (3, 2 puis 1 de profondeur)
--   lx 12..18 terre (herbe à y = 0, air au-dessus)
-- Nageurs au milieu du bassin, « fond » (homard…) sur le fond du bassin, volants au-dessus de la terre,
-- terrestres et amphibies sur la terre ; tous à 3,5 nœuds au moins des murs (un mob de 2 de large posé
-- contre le verre y est poussé ou y étouffe : artefact du test, pas un défaut du mod).
-- Mesures par mob : morts (avec le nœud et l'endroit), disparitions, PV minimum, temps hors de l'eau
-- et sorties (nageurs et fond), temps passé dans l'eau (terrestres et volants), sorties de l'enclos,
-- distance moyenne parcourue.
-- Échec si un mob meurt. L'IA est aléatoire : les chiffres varient d'un lancement à l'autre.
-- Options (sim.sh -o sim_X=…) : sim_mobs (« wolf,fox » ou sous-chaîne), sim_duration (60),
-- sim_per_type (2), sim_time (0.5 = midi ; 0 = minuit).
local SIM = ...

local DURATION = SIM.setting("duration", 60)
local PER_TYPE = SIM.setting("per_type", 2)
local TIME = SIM.setting("time", 0.5)
local PX, PZ, COLS = 20, 16, 10

local mobs_list = SIM.mobs()
if #mobs_list == 0 then
	SIM.check(false, "aucun mob ne correspond au filtre « %s »", SIM.setting("mobs", ""))
	core.after(1, SIM.finish)
	return
end

local rows = math.ceil(#mobs_list / COLS)
local P1 = vector.new(0, -5, 0)
local P2 = vector.new(math.min(#mobs_list, COLS) * PX - 1, 7, rows * PZ - 1)

local function pen_origin(i)
	return (i - 1) % COLS * PX, math.floor((i - 1) / COLS) * PZ
end

local function build()
	local sand_top = {[9] = -3, [10] = -2, [11] = -1}
	SIM.build(P1, P2, function(x, y, z)
		local lx, lz = x % PX, z % PZ
		if y == -5 then
			return "default:stone"
		elseif lx == 0 or lx == PX - 1 or lz == 0 or lz == PZ - 1 or y == 7 then
			return "default:glass"
		elseif lx <= 8 then
			return y <= -4 and "default:sand" or y <= 0 and "default:water_source" or "air"
		elseif lx <= 11 then
			return y <= sand_top[lx] and "default:sand" or y <= 0 and "default:water_source" or "air"
		else
			return y < 0 and "default:dirt" or y == 0 and "default:dirt_with_grass" or "air"
		end
	end)
end

local function run()
	core.set_timeofday(TIME)
	local trackers = {}
	for i, m in ipairs(mobs_list) do
		local ox, oz = pen_origin(i)
		for k = 1, PER_TYPE do
			local z = oz + 5 + (k - 1) * 5 / math.max(1, PER_TYPE - 1)
			local pos
			if m.kind == "nageur" then
				pos = vector.new(ox + 4, -1.5, z)
			elseif m.kind == "fond" then
				pos = vector.new(ox + 4, -3, z)
			elseif m.kind == "volant" then
				pos = vector.new(ox + 15, 3, z)
			else
				pos = vector.new(ox + 15, 1, z)
			end
			local t = SIM.spawn(m.name, pos)
			t.mob, t.ox, t.oz = m, ox, oz
			t.out, t.exits, t.escaped, t.was_out, t.wet = 0, 0, 0, false, 0
			if not t.ent then
				SIM.check(false, "%s : impossible de le faire apparaître", m.short)
			else
				trackers[#trackers + 1] = t
			end
		end
	end
	SIM.log("%d mobs, %d individus, observation pendant %d s (heure %.2f)", #mobs_list, #trackers, DURATION, TIME)

	SIM.watch(trackers, DURATION, function(_, t, pos, node)
		-- sortie de l'enclos (passé à travers un mur ou le toit)
		local lx, lz = pos.x - t.ox, pos.z - t.oz
		if not t.escaped_once and (lx < 0.5 or lx > PX - 1.5 or lz < 0.5 or lz > PZ - 1.5 or pos.y > 7 or pos.y < -5) then
			t.escaped_once = true
			t.escaped = t.escaped + 1
		end
		if (t.mob.kind == "terrestre" or t.mob.kind == "volant") and SIM.is_water(node) then
			t.wet = t.wet + 0.25
		end
		if t.mob.kind == "nageur" or t.mob.kind == "fond" then
			if SIM.is_water(node) then
				t.was_out = false
			else
				t.out = t.out + 0.25
				if not t.was_out then
					t.was_out = true
					t.exits = t.exits + 1
				end
			end
		end
	end, function()
		local by = {}
		for _, t in ipairs(trackers) do
			local s = by[t.mob.name] or {n = 0, dead = 0, gone = 0, out = 0, exits = 0, escaped = 0, dist = 0,
				hurt = 0, loss = 0, wet = 0, wet_n = 0}
			by[t.mob.name] = s
			s.n = s.n + 1
			s.out, s.exits, s.escaped, s.dist = s.out + t.out, s.exits + t.exits, s.escaped + t.escaped, s.dist + t.dist
			s.wet = s.wet + t.wet
			if t.wet > 0 then
				s.wet_n = s.wet_n + 1
			end
			-- PV perdus par cet individu (ses PV de départ sont tirés au hasard entre hp_min et hp_max)
			if not t.dead and (t.minhp or 0) < (t.maxhp or 0) then
				s.hurt = s.hurt + 1
				s.loss = math.max(s.loss, t.maxhp - t.minhp)
			end
			if t.dead then
				s.dead = s.dead + 1
				local cl = {}
				for c, v in pairs(t.causes or {}) do cl[#cl + 1] = ("%s −%g"):format(c, v) end
				table.sort(cl)
				SIM.log("mort : %s %s (PV perdus : %s)", t.mob.short, t.dead, table.concat(cl, ", "))
			elseif t.gone then
				s.gone = s.gone + 1
				SIM.log("disparu : %s %s", t.mob.short, t.gone)
			end
		end
		local dead, gone, hurt, escaped, out, wet = 0, 0, 0, 0, 0, 0
		for _, m in ipairs(mobs_list) do
			local s = by[m.name]
			if s then
				local flags = {}
				if s.dead > 0 then flags[#flags + 1] = ("MORTS %d/%d"):format(s.dead, s.n) end
				if s.gone > 0 then flags[#flags + 1] = ("disparus %d"):format(s.gone) end
				if s.hurt > 0 then flags[#flags + 1] = ("%d blessé(s), jusqu'à -%d PV"):format(s.hurt, s.loss) end
				if s.out > 1 then flags[#flags + 1] = ("%.1f s hors de l'eau (%d sorties)"):format(s.out, s.exits) end
				if s.wet > 0 then flags[#flags + 1] = ("%d dans l'eau, %.1f s au total"):format(s.wet_n, s.wet) end
				if s.escaped > 0 then flags[#flags + 1] = ("%d sorti(s) de l'enclos"):format(s.escaped) end
				SIM.log("%-14s %-9s distance moy. %5.1f%s", m.short, m.kind, s.dist / s.n,
					#flags > 0 and "  | " .. table.concat(flags, ", ") or "")
				dead, gone = dead + s.dead, gone + s.gone
				if s.hurt > 0 then hurt = hurt + 1 end
				if s.escaped > 0 then escaped = escaped + 1 end
				if s.out > 1 then out = out + 1 end
				if s.wet > 0 then wet = wet + 1 end
				SIM.check(s.dead == 0, "%s : %d mort(s) sur %d", m.short, s.dead, s.n)
			end
		end
		SIM.finish(("bilan : mobs=%d individus=%d morts=%d disparus=%d blessés=%d nageurs_hors_eau=%d terrestres_mouilles=%d evades=%d duree=%d")
			:format(#mobs_list, #trackers, dead, gone, hurt, out, wet, escaped, DURATION))
	end)
end

core.after(1, function()
	SIM.prepare(P1, P2, function()
		build()
		core.after(1, run)
	end)
end)

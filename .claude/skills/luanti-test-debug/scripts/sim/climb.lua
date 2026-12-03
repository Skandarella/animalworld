-- Scénario « climb » : chaque animal qui marche (terrestre et amphibie) au fond d'une fosse de 4 × 4,
-- 1 nœud de profondeur, au milieu d'une prairie fermée par du verre. Vérifie qu'il sait encore grimper
-- un relief d'1 bloc (par stepheight ou en sautant) : un animal qui n'en sort jamais resterait coincé dans
-- le moindre trou du terrain. Mesures : individus sortis au moins une fois, délai moyen de la 1re sortie.
-- Options : sim_mobs, sim_duration (90), sim_per_type (3).
local SIM = ...

local DURATION = SIM.setting("duration", 90)
local PER_TYPE = SIM.setting("per_type", 3)
local PITCH, COLS = 14, 10
local A, B = 5, 8 -- fosse (lx, lz de 5 à 8)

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
local P1 = vector.new(0, -3, 0)
local P2 = vector.new(math.min(#list, COLS) * PITCH - 1, 6, rows * PITCH - 1)

local function origin(i)
	return (i - 1) % COLS * PITCH, math.floor((i - 1) / COLS) * PITCH
end

local function build()
	SIM.build(P1, P2, function(x, y, z)
		local lx, lz = x % PITCH, z % PITCH
		local pit = lx >= A and lx <= B and lz >= A and lz <= B
		if lx == 0 or lx == PITCH - 1 or lz == 0 or lz == PITCH - 1 then
			return y <= 5 and "default:glass" or "air"
		elseif y < -1 or (y == -1 and not pit) then
			return "default:dirt"
		elseif y == -1 then
			return "default:dirt_with_grass" -- fond de la fosse
		elseif y == 0 then
			return pit and "air" or "default:dirt_with_grass"
		end
		return "air"
	end)
end

local function run()
	core.set_timeofday(0.5)
	local trackers = {}
	for i, m in ipairs(list) do
		local ox, oz = origin(i)
		for k = 1, PER_TYPE do
			local t = SIM.spawn(m.name, vector.new(ox + 6.5, 0, oz + A + (k - 1) * (B - A) / math.max(1, PER_TYPE - 1)))
			t.mob, t.ox, t.oz = m, ox, oz
			if t.ent then trackers[#trackers + 1] = t end
		end
	end
	SIM.log("%d animaux marcheurs, %d individus, fosse 4 × 4 d'1 nœud de profondeur, %d s", #list, #trackers, DURATION)
	SIM.watch(trackers, DURATION, function(time, t, pos)
		local cb = t.ent.prop and t.ent.prop.collisionbox or {0, 0}
		local lx, lz = pos.x - t.ox, pos.z - t.oz
		local outside = lx < A - 0.5 or lx > B + 0.5 or lz < A - 0.5 or lz > B + 0.5
		if not t.out_at and outside and pos.y + cb[2] > 0.3 then
			t.out_at = time
		end
	end, function()
		local stuck = {}
		for _, m in ipairs(list) do
			local n, out, sum = 0, 0, 0
			for _, t in ipairs(trackers) do
				if t.mob == m then
					n = n + 1
					if t.out_at then out, sum = out + 1, sum + t.out_at end
				end
			end
			SIM.log("%-14s sortis %d/%d%s", m.short, out, n, out > 0 and (", 1re sortie à %.1f s en moyenne"):format(sum / out) or "  | COINCÉS")
			if out == 0 then stuck[#stuck + 1] = m.short end
		end
		SIM.log("jamais sortis : %s", #stuck > 0 and table.concat(stuck, ", ") or "aucun")
		SIM.finish(("bilan : animaux=%d individus=%d coinces=%d duree=%d"):format(#list, #trackers, #stuck, DURATION))
	end)
end

core.after(1, function()
	SIM.prepare(P1, P2, function()
		build()
		core.after(1, run)
	end)
end)

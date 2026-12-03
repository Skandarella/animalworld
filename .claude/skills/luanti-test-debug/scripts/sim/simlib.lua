-- Bibliothèque des scénarios de simulation d'animalworld (copiée par sim.sh dans le mod d'aide d'un
-- monde temporaire, jamais chargée par le mod lui-même). Pas de globale : un scénario la reçoit par
--   local SIM = ...
-- API :
--   SIM.ie                               environnement non sécurisé (ex. SIM.ie.debug.getupvalue) ou nil
--   SIM.log(fmt, ...)                    ligne « [animalworld_sim] … » dans le log (recopiée par sim.sh)
--   SIM.setting(key, default)            valeur de « sim_<key> » (sim.sh -o key=valeur), nombre si possible
--   SIM.mobs([filtre])                   mobs animalworld triés : {name, short, kind, def}. kind =
--                                        "volant" (fly, air dans fly_in), "nageur" (fly, eau seulement),
--                                        "fond" (marche sous l'eau : eau dans fly_in et air_damage > 0),
--                                        "amphibie" (marche, eau dans fly_in, pas d'air_damage) ou
--                                        "terrestre". filtre : « nom1,nom2 » (sans préfixe) ou sous-chaîne ;
--                                        par défaut SIM.setting("mobs")
--   SIM.is_water(name)                   vrai si le nœud est de l'eau (groupe water)
--   SIM.build(p1, p2, fn)                VoxelManip : fn(x, y, z) rend un nom de nœud ou nil (inchangé)
--   SIM.prepare(p1, p2, cb)              génère, charge de force et active la zone, puis cb()
--   SIM.spawn(name, pos)                 fait apparaître un mob suivi (tracker) ; sans expiration ;
--                                        t.causes = PV perdus par cause (« environment:air »…)
--   SIM.watch(trackers, duree, cb_pas, cb_fin)  échantillonne toutes les 0,25 s : position, distance,
--                                        PV mini, mort ou disparition ; cb_pas(t, tracker, pos, node),
--                                        node = nœud où Mobs Redo lit standing_in
--   SIM.check(cond, fmt, ...)            enregistre un échec si cond est faux (ne s'arrête pas)
--   SIM.finish([resume])                 « RESULT ok|fail : resume » puis arrêt du serveur
local SIM = {}
local TAG = "[animalworld_sim] "

-- SIM.ie : environnement non sécurisé (debug.getupvalue…), ou nil. Luanti ne le donne qu'à un appel fait
-- directement dans init.lua d'un mod de secure.trusted_mods : c'est l'init.lua écrit par sim.sh qui le
-- demande et le range ici.
SIM.ie = nil
local failures = 0

function SIM.log(fmt, ...)
	core.log("action", TAG .. (select("#", ...) > 0 and fmt:format(...) or fmt))
end

function SIM.setting(key, default)
	local v = core.settings:get("sim_" .. key)
	if v == nil or v == "" then
		return default
	end
	return tonumber(v) or v
end

function SIM.is_water(name)
	return core.get_item_group(name, "water") > 0
end

local function as_list(v)
	return type(v) == "table" and v or {v}
end

function SIM.mobs(filter)
	filter = filter or SIM.setting("mobs", "")
	local wanted
	if filter ~= "" and filter:find(",") then
		wanted = {}
		for _, n in ipairs(filter:split(",")) do
			wanted["animalworld:" .. n:trim():gsub("^animalworld:", "")] = true
		end
	end
	local list = {}
	for name, def in pairs(core.registered_entities) do
		if def._cmi_is_mob and name:find("^animalworld:")
				and (not wanted or wanted[name])
				and (wanted or filter == "" or name:find(filter, 1, true)) then
			local water, air = false, false
			for _, n in ipairs(as_list(def.fly_in)) do
				water = water or SIM.is_water(n)
				air = air or n == "air"
			end
			local kind
			if def.fly then
				kind = (air or not water) and "volant" or "nageur"
			elseif water then
				kind = (def.air_damage or 0) > 0 and "fond" or "amphibie"
			else
				kind = "terrestre"
			end
			list[#list + 1] = {name = name, short = name:sub(13), kind = kind, def = def}
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

function SIM.build(p1, p2, fn)
	local vm = core.get_voxel_manip()
	local e1, e2 = vm:read_from_map(p1, p2)
	local area = VoxelArea:new({MinEdge = e1, MaxEdge = e2})
	local data = vm:get_data()
	local ids = {}
	for z = p1.z, p2.z do
		for y = p1.y, p2.y do
			for x = p1.x, p2.x do
				local n = fn(x, y, z)
				if n then
					ids[n] = ids[n] or core.get_content_id(n)
					data[area:index(x, y, z)] = ids[n]
				end
			end
		end
	end
	vm:set_data(data)
	vm:write_to_map(true)
end

function SIM.prepare(p1, p2, cb)
	core.emerge_area(vector.offset(p1, -16, -16, -16), vector.offset(p2, 16, 16, 16), function(_, _, remaining)
		if remaining > 0 then
			return
		end
		local n = 0
		for x = p1.x, p2.x + 15, 16 do
			for y = p1.y, p2.y + 15, 16 do
				for z = p1.z, p2.z + 15, 16 do
					if core.forceload_block(vector.new(math.min(x, p2.x), math.min(y, p2.y), math.min(z, p2.z)), true) then
						n = n + 1
					end
				end
			end
		end
		SIM.log("zone prête : %s → %s, %d blocs chargés de force", core.pos_to_string(p1), core.pos_to_string(p2), n)
		core.after(3, cb) -- les blocs deviennent actifs au pas de gestion suivant
	end)
end

function SIM.spawn(name, pos)
	local obj = core.add_entity(pos, name)
	local ent = obj and obj:get_luaentity()
	local t = {name = name, obj = obj, ent = ent, start = pos, dist = 0, minhp = ent and ent.health,
		maxhp = ent and ent.health, dead = nil, gone = nil, causes = {}}
	if ent then
		ent.lifetimer = 20001 -- comme si un joueur était proche : Mobs Redo ne le fait pas expirer
		-- Mobs Redo appelle check_for_death(cause) après chaque dégât : on note les PV perdus par cause
		-- (« environment:air », « suffocation:default:glass », « punch »…) dans t.causes
		local orig, last = ent.check_for_death, ent.health
		ent.check_for_death = function(self, cause)
			if self.health < last then
				local key = (cause and cause.type or "?") .. (cause and cause.node and ":" .. cause.node or "")
				t.causes[key] = (t.causes[key] or 0) + (last - self.health)
			end
			last = self.health
			return orig(self, cause)
		end
	end
	return t
end

function SIM.watch(trackers, duration, on_step, on_done)
	local t = 0
	local function sample()
		t = t + 0.25
		for _, m in ipairs(trackers) do
			if m.ent and not m.dead and not m.gone then
				local pos = m.obj:get_pos()
				local hp = m.ent.health or 0
				if not pos then
					-- objet supprimé : mort si ses PV étaient tombés à 0, sinon disparu
					if (m.lasthp or 1) <= 0 then
						m.dead = ("à %.1f s dans « %s » en %s"):format(t, m.standing or "?", m.last and core.pos_to_string(m.last, 1) or "?")
					else
						m.gone = ("à %.1f s en %s"):format(t, m.last and core.pos_to_string(m.last, 1) or "?")
					end
				else
					m.minhp = math.min(m.minhp or hp, hp)
					m.lasthp = hp
					m.standing = m.ent.standing_in
					if hp <= 0 or m.ent.dead then
						m.dead = ("à %.1f s dans « %s » en %s"):format(t, m.standing or "?", core.pos_to_string(pos, 1))
					else
						if m.last then
							m.dist = m.dist + vector.distance(m.last, pos)
						end
						m.last = pos
						if on_step then
							-- nœud là où Mobs Redo cherche standing_in (bas de la collisionbox + 0,1) : un
							-- arrondi de la position tombe dans le fond pour un mob dont la boîte part de 0
							local cb = m.ent.prop and m.ent.prop.collisionbox
							local feet = vector.new(pos.x, pos.y + (cb and cb[2] or 0) + 0.1, pos.z)
							on_step(t, m, pos, core.get_node(feet).name)
						end
					end
				end
			end
		end
		if t < duration then
			return core.after(0.25, sample)
		end
		on_done()
	end
	core.after(0.25, sample)
end

function SIM.check(cond, fmt, ...)
	if not cond then
		failures = failures + 1
		SIM.log("ÉCHEC : " .. fmt, ...)
	end
	return cond
end

function SIM.finish(summary)
	SIM.log("RESULT %s : %s", failures == 0 and "ok" or "fail", summary or "")
	core.request_shutdown("simulation terminée", false, 0)
end

return SIM

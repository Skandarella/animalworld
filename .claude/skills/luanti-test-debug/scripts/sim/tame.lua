-- Scénario « tame » : réglage animalworld.dangerous_animals (monster | animal) des animaux dangereux.
-- Mode monster (défaut) : vérifie que les 28 dangereux sont des « monster » sans nourriture ni clic droit
-- (comportement de l'amont). Mode animal (sim.sh tame -o animalworld.dangerous_animals=animal) : chaque
-- dangereux est un « animal » ; un individu nourri 4 fois avec un aliment de son régime (clic droit d'un
-- faux joueur, vraie fonction on_rightclick) doit être apprivoisé, un autre nourri hors régime (blé pour
-- un carnivore, viande pour un végétarien) ne doit pas l'être.
-- Options : sim_mobs (filtre).
local SIM = ...

local MODE = animalworld.dangerous_type
local DANGEROUS = {ant = 1, bear = 1, beaver = 1, crocodile = 1, divingbeetle = 1, elephant = 1, hippo = 1,
	hyena = 1, kobra = 1, leopardseal = 1, monitor = 1, mosquito = 1, owl = 1, panda = 1, polarbear = 1,
	scorpion = 1, shark = 1, snowleopard = 1, spider = 1, spidermale = 1, stellerseagle = 1, stingray = 1,
	termite = 1, tiger = 1, viper = 1, volverine = 1, wasp = 1, wolf = 1}

-- premier objet existant d'une liste de nourriture (un « group:x » donne un objet de ce groupe)
local function existing_food(list)
	for _, item in ipairs(list) do
		local group = item:match("^group:(.+)")
		if group then
			for name, def in pairs(core.registered_items) do
				if (def.groups or {})[group] then return name end
			end
		elseif core.registered_items[item] then
			return item
		end
	end
end

local function contains(list, name)
	for _, item in ipairs(list) do
		if item == name then return true end
	end
end

-- faux joueur qui tient une pile de l'objet : get_wielded_item et set_wielded_item suffisent à feed_tame
local function clicker(item)
	local stack = ItemStack(item .. " 10")
	return {
		get_player_name = function() return "sim" end,
		get_wielded_item = function() return ItemStack(stack) end,
		set_wielded_item = function(_, s) stack = ItemStack(s) return true end,
		get_player_control = function() return {sneak = false} end
	}
end

local list = {}
for _, m in ipairs(SIM.mobs()) do
	if DANGEROUS[m.short] then list[#list + 1] = m end
end
SIM.check(#list > 0, "aucun animal dangereux ne correspond au filtre")

-- aucun autre mob n'a changé de type
for _, m in ipairs(SIM.mobs("")) do
	if not DANGEROUS[m.short] then
		SIM.check(m.def.type ~= "monster", "%s : « monster » alors qu'il n'est pas dans la liste", m.short)
	end
end

local P1, P2 = vector.new(0, -1, 0), vector.new(#list * 4 + 4, 4, 8)

local function run()
	local tamed, refused, fails = 0, 0, 0
	for i, m in ipairs(list) do
		local def = m.def
		if MODE == "monster" then
			local ok = def.type == "monster" and def.follow == nil and def.on_rightclick == nil
			SIM.check(ok, "%s : type=%s follow=%s on_rightclick=%s (attendu monster, nil, nil)", m.short,
				tostring(def.type), tostring(def.follow), tostring(def.on_rightclick))
			SIM.log("%-14s type=%s follow=%s clic=%s", m.short, def.type, tostring(def.follow), tostring(def.on_rightclick))
			if not ok then fails = fails + 1 end
		else
			local follow = def.follow or {}
			local food = existing_food(follow)
			local plants, meat = contains(follow, "farming:wheat"), contains(follow, "mobs:meat_raw")
			local wrong = not plants and "farming:wheat" or not meat and "animalworld:chicken_raw" or nil
			SIM.check(def.type == "animal", "%s : type %s au lieu de animal", m.short, tostring(def.type))
			SIM.check(food ~= nil, "%s : aucun aliment de son régime n'existe dans ce jeu", m.short)
			local diet = (plants and "végétal " or "") .. (meat and "viande " or "")
				.. (contains(follow, "group:food_fish_raw") and "poisson" or "")
			local pos = vector.new(2 + i * 4, 1.5, 2)
			local good = food and SIM.spawn(m.name, pos)
			local bad = wrong and SIM.spawn(m.name, vector.add(pos, vector.new(0, 0, 4)))
			local res = {}
			for _, case in ipairs({{good, food, true}, {bad, wrong, false}}) do
				local t, item, expect = case[1], case[2], case[3]
				if t and t.ent then
					local c = clicker(item)
					for _ = 1, 4 do
						local ok, err = pcall(t.ent.on_rightclick, t.ent, c)
						SIM.check(ok, "%s : erreur au clic droit : %s", m.short, tostring(err))
					end
					local got = t.ent.tamed == true and t.ent.owner == "sim"
					SIM.check(got == expect, "%s nourri avec %s : apprivoisé=%s, attendu %s", m.short, item,
						tostring(got), tostring(expect))
					if got ~= expect then fails = fails + 1
					elseif expect then tamed = tamed + 1 else refused = refused + 1 end
					res[#res + 1] = ("%s→%s"):format(item, got and "apprivoisé" or "refusé")
				end
			end
			SIM.log("%-14s type=%s régime=%-22s %s", m.short, def.type, diet, table.concat(res, ", "))
		end
	end
	SIM.finish(("bilan : mode=%s dangereux=%d apprivoises=%d refus_hors_regime=%d echecs=%d")
		:format(MODE, #list, tamed, refused, fails))
end

core.after(1, function()
	SIM.prepare(P1, P2, function()
		SIM.build(P1, P2, function(_, y)
			return y == -1 and "default:dirt" or y == 0 and "default:dirt_with_grass" or "air"
		end)
		core.after(1, run)
	end)
end)

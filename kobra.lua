
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:kobra", {
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	do_custom = animalworld.respect_fences, -- no landing on fences after a jump
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("meat"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogshoot",
	dogshoot_switch = 1,
	dogshoot_count_max = 10, -- shoot for 10 seconds
	dogshoot_count2_max = 3, -- dogfight for 3 seconds
	reach = 3,
	shoot_interval = 2.2,
	arrow = "animalworld:snakepoison",
	shoot_offset = 0.8,
	attack_animals = true,
	reach = 2,
	damage = 8,
	hp_min = 20,
	hp_max = 60,
	armor = 100,
	collisionbox = {-0.5, -0.01, -0.5, 0.5, 0.95, 0.5},
	visual = "mesh",
	mesh = "Kobra.b3d",
	visual_size = {x = 0.3, y = 0.3},
	textures = animalworld.multiply_texture("texturekobra.png", 15),
	sounds = {
		random = "animalworld_kobra",
		attack = "animalworld_kobra",
	},
	makes_footstep_sound = false,
	view_range = 6,
	walk_velocity = 1,
	run_velocity = 2,
	runaway = false,
	jump_height = 4, -- hops up 1-node steps (stepheight is only 0.6)
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	stay_near = {
		{
			"default:jungletree", "default:junglegrass", "naturalbiomes:bamboo_leaves",
			"naturalbiomes:bambooforest_groundgrass", "livingjungle::grass2",
			"livingjungle::grass1", "livingjungle:alocasia", "livingjungle:flamingoflower"
		}, 5
	},
	drops = {
		{name = "mobs:meat_raw", chance = 1, min = 1, max = 1},
		{name = "mobs:leather", chance = 1, min = 0, max = 2},
	},
	water_damage = 0,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 3,
	animation = {
		speed_normal = 60,
		stand_start = 0,
		stand_end = 100,
		walk_start = 250,
		walk_end = 350,
		punch_start = 150,
		punch_end = 200,
		shoot_start = 150,
		shoot_end = 200,
		die_start = 100,
		die_end = 200,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	fly_in = {
		"default:water_source", "default:river_water_source", "default:water_flowing",
		"mcl_core:water_source", "mcl_core:water_flowing"
	},
	floats = 0,
})


if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:kobra",
		nodes = {
			"default:desert_sandstone", "default:desert_stone", "default:sandstone",
			"default:dirt_with_rainforest_litter", "naturalbiomes:bambooforest_litter",
			"mcl_core:dirt_with_grass", "ethereal:grove_dirt"
		}, 
		neighbors = {
			"mcl_flowers:tallgrass", "mcl_core:jungletree", "mcl_core:jungleleaves",
			"mcl_trees:leaves_jungle", "mcl_trees:leaves_mangrove", "default:junglegrass",
			"livingdesert:date_palm_leaves", "livingdesert:yucca", "default:dry_shrub",
			"livingdesert:coldsteppe_grass1", "livingdesert:cactus",
			"livingdesert:cactus3", "livingdesert:cactus2", "livingdesert:cactus4",
			"naturalbiomes:bambooforest_groundgrass",
			"naturalbiomes:bambooforest_groundgrass2"
		},
		min_light = 0,
		interval = 60,
		chance = 1000,
		min_height = -30,
		max_height = 10,
	})
end


mobs:register_egg("animalworld:kobra", S("Cobra"), "akobra.png")


-- arrow (weapon)
mobs:register_arrow("animalworld:snakepoison", {
	visual = "sprite",
--	visual = "wielditem",
	visual_size = {x = 0.5, y = 0.5},
	textures = {"animalworld_snakepoison.png"},
	--textures = {""animalworld_snakepoison.png""},
	velocity = 6,
--	rotate = 180,

	hit_player = function(self, player)
		player:punch(self.object, 1.0, {
			full_punch_interval = 1.0,
			damage_groups = {fleshy = 2},
		}, nil)
	end,

	hit_mob = function(self, player)
		player:punch(self.object, 1.0, {
			full_punch_interval = 1.0,
			damage_groups = {fleshy = 2},
		}, nil)
	end,

	hit_node = function(self, pos, node)
	end
})

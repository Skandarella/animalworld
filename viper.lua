
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:viper", {
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	do_custom = animalworld.respect_fences, -- no landing on fences after a jump
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("meat"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 2,
	damage = 6,
	hp_min = 10,
	hp_max = 30,
	armor = 100,
	collisionbox = {-0.3, -0.01, -0.3, 0.3, 0.4, 0.3},
	visual = "mesh",
	mesh = "Viper.b3d",
	visual_size = {x = 0.6, y = 0.6},
	textures = animalworld.multiply_texture({
		{"textureviper.png"},
		{"textureviper2.png"},
		{"textureviper3.png"},
		{"textureviper4.png"},
	}, 14),
	sounds = {
		random = "animalworld_kobra",
		attack = "animalworld_kobra",
	},
	makes_footstep_sound = false,
	view_range = 2,
	walk_velocity = 0.5,
	run_velocity = 1,
	runaway = false,
	jump_height = 4, -- hops up 1-node steps (stepheight is only 0.6)
	stay_near = {
		{
			"naturalbiomes:heath_grass", "naturalbiomes:heath_grass2",
			"mcl_flowers:tallgrass", "mcl_flowers:tulip_red", "mcl_flowers:sunflower",
			"mcl_flowers:poppy", "naturalbiomes:heath_grass3",
			"naturalbiomes:heatherflower", "naturalbiomes:heatherflower2",
			"naturalbiomes:heatherflower3", "naturalbiomes:bushland_grass",
			"naturalbiomes:bushland_grass2", "naturalbiomes:bushland_grass3",
			"naturalbiomes:bushland_grass4"
		}, 3
	},
	drops = {
		{name = "mobs:meat_raw", chance = 1, min = 1, max = 1},
		{name = "mobs:leather", chance = 1, min = 0, max = 2},
	},
	water_damage = 0,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 4,
	animation = {
		speed_normal = 40,
		stand_start = 0,
		stand_end = 100,
		stand1_start = 100,
		stand1_end = 200,
		walk_start = 300,
		walk_end = 420,
		punch_speed = 120,
		punch_start = 200,
		punch_end = 300,
		die_start = 200,
		die_end = 300,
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
		name = "animalworld:viper",
		nodes = {
			"naturalbiomes:heath_litter", "naturalbiomes:bushland_bushlandlitter",
			"mcl_core:dirt_with_grass", "default:dirt_with_rainforest_litter",
			"default:sandstone", "ethereal:grove_dirt",
			"default:dirt_with_grass", "default:dirt_with_coniferous_litter"
		}, 
		neighbors = {
			"mcl_flowers:tulip_red", "mcl_flowers:sunflower", "mcl_flowers:poppy",
			"naturalbiomes:bushland_grass", "naturalbiomes:bushland_grass2",
			"naturalbiomes:bushland_grass3", "naturalbiomes:bushland_grass4",
			"naturalbiomes:heath_grass", "naturalbiomes:heath_grass2",
			"naturalbiomes:heath_grass3", "naturalbiomes:heatherflower",
			"naturalbiomes:heatherflower2", "naturalbiomes:heatherflower3",
			"flowers:rose", "flowers:tulip", "flowers:dandelion_yellow", "flowers:viola",
			"default:fern_1", "default:fern_2", "default:fern_3"
		},
		min_light = 0,
		interval = 60,
		chance = 2000,
		active_object_count = 2,
		min_height = 0,
		max_height = 50,
		day_toggle = true,
	})
end


mobs:register_egg("animalworld:viper", S("Viper"), "aviper.png")


local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:crocodile", {
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	do_custom = animalworld.respect_fences, -- no landing on fences after a jump
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("meat", "fish"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 2,
	damage = 12,
	hp_min = 50,
	hp_max = 95,
	armor = 100,
	collisionbox = {-0.6, -0.01, -0.6, 0.6, 0.95, 0.6},
	visual = "mesh",
	mesh = "Crocodile.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("texturecrocodile.png", 15),
	sounds = {
		random = "animalworld_crocodile",
		attack = "animalworld_crocodile",
	},
	makes_footstep_sound = true,
	walk_velocity = 1,
	run_velocity = 2,
	runaway = false,
	jump_height = 4, -- hops up 1-node steps (stepheight is only 0.6)
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	stay_near = {
		{
			"default:dry_grass_1", "default:dry_grass_2", "default:dry_grass_3",
			"default:dry_grass_4", "livingjungle::grass2", "livingjungle::grass1",
			"livingjungle:alocasia", "livingjungle:flamingoflower",
			"naturalbiomes:ourback_grass", "naturalbiomes:ourback_grass3",
			"naturalbiomes:ourback_grass2", "naturalbiomes:ourback_grass4",
			"naturalbiomes:ourback_grass5"
		}, 6
	},
	drops = {
		{name = "mobs:meat_raw", chance = 1, min = 1, max = 1},
		{name = "animalworld:crocodilecorpse", chance = 7, min = 1, max = 1},
	},
	water_damage = 0,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 2,
	animation = {
		speed_normal = 75,
		stand_start = 0,
		stand_end = 100,
		walk_start = 250,
		walk_end = 350,
		fly_start = 400, -- swim animation
		fly_end = 500,
		punch_start = 100,
		punch_end = 200,
		die_start = 100,
		die_end = 200,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	fly_in = {
		"default:water_source", "default:river_water_source", "default:water_flowing",
		"default:river_water_flowing", "mcl_core:water_source", "mcl_core:water_flowing"
	},
	floats = 0,
	view_range = 12,
})


if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:crocodile",
		nodes = {
			"default:dry_dirt_with_dry_grass", "mcl_core:acaciatree",
			"mcl_trees:tree_acacia", "default:dirt_with_rainforest_litter",
			"naturalbiomes:outback_litter", "livingjungle:jungleground",
			"livingjungle:leafyjungleground", "ethereal:grove_dirt"
		},
		neighbors = {"group:grass", "group:normal_grass"},
		min_light = 0,
		interval = 60,
		chance = 2000,
		active_object_count = 3,
		min_height = 0,
		max_height = 3,
		day_toggle = true,
	})
end


mobs:register_egg("animalworld:crocodile", S("Crocodile"), "acrocodile.png")

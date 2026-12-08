
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:polarbear", {
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("meat", "fish"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 2,
	damage = 10,
	hp_min = 25,
	hp_max = 80,
	armor = 100,
	knock_back = false,
	collisionbox = {-0.5, -0.01, -0.5, 0.5, 1.4, 0.5},
	visual = "mesh",
	mesh = "Polarbear.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("texturepolarbear.png", 15),
	sounds = {
		random = "animalworld_bear",
	},
	makes_footstep_sound = true,
	walk_velocity = 1,
	run_velocity = 3,
	runaway = false,
	jump_height = 6,
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	do_custom = animalworld.respect_fences, -- no landing on fences after a jump
	stay_near = {{"default:snow"}, 5},
	drops = {
		{name = "mobs:meat_raw", chance = 1, min = 1, max = 1},
		{name = "animalworld:polarbearcorpse", chance = 7, min = 1, max = 1},
	},
	fly_in = {
		"default:water_source", "default:water_flowing", "default:river_water_flowing",
		"default:river_water_source",  "mcl_core:water_source", "mcl_core:water_flowing"
	},
	water_damage = 0,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 2,
	animation = {
		speed_normal = 50,
		stand_start = 0,
		stand_end = 100,
		stand_start = 100,
		stand_end = 200,
		walk_start = 200,
		walk_end = 300,
		fly_start = 400,
		fly_end = 500,
		punch_start = 300,
		punch_end = 400,
		die_start = 300,
		die_end = 400,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	view_range = 12,
})


if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:polarbear",
		nodes = {"default:ice", "default:snowblock", "mcl_core:ice", "mcl_core:snow"},
		neighbors = {
			"default:water_source", "mcl_core:water_source", "mcl_core:water_flowing"
		},
		min_light = 0,
		interval = 60,
		chance = 2000,
		active_object_count = 1,
		min_height = -10,
		max_height = 10,
		day_toggle = true,
	})
end


mobs:register_egg("animalworld:polarbear", S("Polar Bear"), "apolarbear.png")

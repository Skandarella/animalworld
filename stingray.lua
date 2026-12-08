
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:stingray", {
	stepheight = 0,
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("fish"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 2,
	damage = 6,
	hp_min = 15,
	hp_max = 65,
	armor = 100,
	collisionbox = {-0.7, -0.01, -0.7, 0.7, 0.5, 0.7},
	visual = "mesh",
	mesh = "Stingray.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("texturestingray.png", 14),
	makes_footstep_sound = false,
	sounds = {
		attack = "animalworld_shark",
	},
	walk_velocity = 2,
	run_velocity = 4,
	fly = true,
	fall_speed = 0,
	runaway = false,
	jump_height = 0,
	stay_near = {
		{
			"marinara:sand_with_alage", "mcl_ocean:bubble_coral", "mcl_ocean:tube_coral",
			"mcl_ocean:fire_coral", "mcl_ocean:brain_coral", "mcl_ocean:seagrass_gravel",
			"mcl_flowers:waterlily", "marinara:sand_with_seagrass",
			"default:sand_with_kelp", "marinara:sand_with_kelp", "marinara:reed_root",
			"flowers:waterlily_waving", "naturalbiomes:waterlily", "default:clay"
		}, 5
	},
	drops = {
		{name = "animalworld:rawfish", chance = 1, min = 1, max = 1},
	},
	water_damage = 0,
	do_custom = animalworld.keep_in_water, -- no breaking the surface or leaving the water
	air_damage = 2,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 2,
	animation = {
		speed_normal = 100,
		stand_start = 0,
		stand_end = 100,
		fly_start = 100, -- swim animation
		fly_end = 200,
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
	view_range = 2,
})


if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:stingray",
		nodes = {
			"mcl_core:water_source", "default:water_source", "default:river_water_source",
			"mcl_core:water_source", "mcl_core:water_flowing"
		},
		neighbors = {
			"naturalbiomes:palmbeach_sand", "mcl_core:sand", "mcl_core:gravel",
			"default:sand"
		},
		min_light = 0,
		interval = 60,
		active_object_count = 2,
		chance = 2000,
		min_height = -10,
		max_height = 5,
	})
end


mobs:register_egg("animalworld:stingray", S("Stingray"), "astingray.png")

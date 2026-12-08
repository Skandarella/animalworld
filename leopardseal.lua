
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:leopardseal", {
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	do_custom = animalworld.respect_fences, -- no landing on fences after a jump
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("meat", "fish"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 2,
	damage = 5,
	hp_min = 20,
	hp_max = 55,
	armor = 100,
	collisionbox = {-0.5, -0.01, -0.5, 0.5, 0.6, 0.5},
	visual = "mesh",
	mesh = "Leopardseal.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("textureleopardseal.png", 11),
	sounds = {
		random = "animalworld_leopardseal",
		attack = "animalworld_leopardseal2",
	},
	makes_footstep_sound = true,
	walk_velocity = 1,
	run_velocity = 3,
	runaway = false,
	jump = false,
	drops = {
		{name = "mobs:meat_raw", chance = 1, min = 1, max = 1},
	},
	water_damage = 0,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 2,
	animation = {
		speed_normal = 100,
		stand_speed = 50,
		stand_start = 0,
		stand_end = 100,
		walk_start = 100,
		walk_end = 200,
		punch_start = 200,
		punch_end = 300,
		fly_speed = 50,
		fly_start = 350, -- swim animation
		fly_end = 450,
		die_start = 200,
		die_end = 300,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	fly_in = {
		"default:water_source", "default:water_flowing", "default:river_water_flowing",
		"default:river_water_source", "mcl_core:water_source", "mcl_core:water_flowing"
	},
	floats = 0,
	view_range = 10,
})



if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:leopardseal",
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


mobs:register_egg("animalworld:leopardseal", S("Leopard Seal"), "aleopardseal.png")

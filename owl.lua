
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:owl", {
	stepheight = 3,
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("meat"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 2,
	damage = 3,
	hp_min = 5,
	hp_max = 35,
	armor = 100,
	collisionbox = {-0.3, -0.01, -0.3, 0.3, 0.5, 0.3},
	visual = "mesh",
	mesh = "Owl.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("textureowl.png", 14),
	sounds = {
		random = "animalworld_owl",
	},
	makes_footstep_sound = false,
	walk_velocity = 5,
	run_velocity = 5,
	fall_speed = 0,
	jump_height = 6,
	stepheight = 3,
	fly = true,
	do_custom = animalworld.keep_clear, -- its model must not show through walls
	drops = {
		{name = "animalworld:chicken_raw", chance = 1, min = 1, max = 1},
		{name = "animalworld:chicken_feather", chance = 1, min = 1, max = 1},
		{name = "animalworld:owlcorpse", chance = 7, min = 1, max = 1},
	},
	water_damage = 1,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 0,
	animation = {
		speed_normal = 100,
		stand_start = 0,
		stand_end = 90,
		walk_start = 400,
		walk_end = 500,
		fly_start = 400, -- swim animation
		fly_end = 500,
		punch_start = 200,
		punch_end = 300,
		die_start = 200,
		die_end = 300,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	fly_in = {"air"},
	floats = 0,
	view_range = 10,
})


if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:owl",
		nodes = {
			"default:pine_needles", "naturalbiomes:pine_leaves",
			"naturalbiomes:alppine1_leaves", "naturalbiomes:birch_leaves",
			"mcl_core:podzol"
		},
		min_light = 0,
		interval = 60,
		chance = 2000,
		min_height = 10,
		max_height = 60,
		day_toggle = false,
	})
end


mobs:register_egg("animalworld:owl", S("Owl"), "aowl.png")

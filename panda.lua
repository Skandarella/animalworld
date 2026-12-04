
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:panda", {
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	do_custom = animalworld.respect_fences, -- no landing on fences after a jump
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("plants"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 2,
	damage = 5,
	hp_min = 35,
	hp_max = 50,
	armor = 100,
	collisionbox = {-0.6, -0.01, -0.6, 0.6, 0.95, 0.6},
	visual = "mesh",
	mesh = "Panda.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("texturepanda.png", 12),
	sounds = {
		random = "animalworld_bear",
	},
	makes_footstep_sound = true,
	walk_velocity = 1,
	run_velocity = 3,
	runaway = false,
	jump = false,
	jump_height = 6,
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	stay_near = {
		{
			"naturalbiomes:bamboo_leaves", "naturalbiomes:bambooforest_groundgrass",
			"mcl_bamboo:bamboo", "mcl_trees:tree_cherry_blossom"
		}, 5
	},
	drops = {
		{name = "mobs:meat_raw", chance = 1, min = 1, max = 1},
		{name = "mobs:leather", chance = 1, min = 0, max = 2},
	},
	water_damage = 0,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 7,
	animation = {
		speed_normal = 30,
		stand_start = 0,
		stand_end = 100,
		stand1_start = 100,
		stand1_end = 200,
		stand2_start = 450,
		stand2_end = 550,
		walk_start = 200,
		walk_end = 300,
		punch_speed = 100,
		punch_start = 300,
		punch_end = 400,
		die_start = 300,
		die_end = 400,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	view_range = 4,
})


if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:panda",
		nodes = {
			"naturalbiomes:bambooforest_litter", "mcl_core:dirt_with_grass",
			"ethereal:bamboo_dirt"
		},
		neighbors = {
			"naturalbiomes:bambooforest_groundgrass", "mcl_bamboo:bamboo",
			"mcl_trees:tree_jungle", "mcl_trees:tree_cherry_blossom",
			"naturalbiomes:bambooforest_groundgrass2", "naturalbiomes:bamboo_leaves",
			"ethereal:bamboo", "ethereal:bamboo_leaves", "default:grass_2",
			"default:grass_3", "default:grass_4", "default:grass_5"
		},
		min_light = 0,
		interval = 60,
		chance = 2000,
		min_height = 30,
		max_height = 1000,
	})
end


mobs:register_egg("animalworld:panda", S("Panda"), "apanda.png")

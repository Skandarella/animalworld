
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:stellerseagle", {
	stepheight = 3,
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("fish"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	owner_loyal = true,
	reach = 2,
	damage = 6,
	hp_min = 25,
	hp_max = 45,
	armor = 100,
	collisionbox = {-0.3, -0.01, -0.3, 0.3, 0.5, 0.3},
	visual = "mesh",
	mesh = "Stellerseagle.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("texturestellerseagle.png", 18),
	sounds = {
		random = "animalworld_stellerseagle",
		attack = "animalworld_stellerseagle2",
	},
	makes_footstep_sound = false,
	walk_velocity = 5,
	run_velocity = 5,
	fall_speed = 0,
	jump_height = 6,
	fly = true,
	do_custom = animalworld.keep_clear, -- its model must not show through walls
	drops = {
		{name = "animalworld:chicken_raw", chance = 1, min = 1, max = 1},
		{name = "animalworld:chicken_feather", chance = 1, min = 1, max = 1},
	},
	water_damage = 1,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 0,
	animation = {
		speed_normal = 100,
		stand_start = 0,
		stand_end = 100,
		fly_start = 150, -- swim animation
		fly_end = 250,
		punch_start = 250,
		punch_end = 350,
		die_start = 200,
		die_end = 300,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	fly_in = {"air"},
	floats = 0,
	view_range = 16,
})


if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:stellerseagle",
		nodes = {
			"default:permafrost", "mcl_core:ice", "mcl_core:snow",
			"default:permafrost_with_moss", "default:permafrost_with_stones"
		},
		neighbors = {
			"default:pine_tree", "mcl_core:sprucetree", "mcl_trees:tree_spruce",
			"mcl_trees:leaves_spruce", "animalworld:animalworld_tundrashrub1",
			"animalworld:animalworld_tundrashrub2",
			"animalworld:animalworld_tundrashrub3",
			"animalworld:animalworld_tundrashrub4"
		},
		min_light = 0,
		interval = 60,
		chance = 800,
		active_object_count = 2,
		min_height = 30,
		max_height = 100,
		day_toggle = true,
	})
end


mobs:register_egg("animalworld:stellerseagle", S("Stellers Sea Eagle"), "astellerseagle.png")

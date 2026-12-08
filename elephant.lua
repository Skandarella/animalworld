
local S = minetest.get_translator("animalworld")
local random = math.random

mobs:register_mob("animalworld:elephant", {
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	do_custom = animalworld.respect_fences, -- no landing on fences after a jump
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("plants"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 3,
	damage = 16,
	hp_min = 75,
	hp_max = 120,
	armor = 100,
	collisionbox = {-1.0, -0.01, -1.0, 1.0, 2, 1.0},
	visual = "mesh",
	mesh = "Elephant.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("textureelephant.png", 11),
	sounds = {
		random = "animalworld_elephant",
		attack = "animalworld_elephant",
	},
	makes_footstep_sound = true,
	walk_velocity = 2,
	run_velocity = 4,
	runaway = false,
	jump_height = 6,
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	knock_back = false,
	stay_near = {
		{
			"default:dry_grass_1", "default:dry_grass_2", "default:dry_grass_3",
			"default:dry_grass_4"
		}, 6
	},
	drops = {
		{name = "mobs:meat_raw", chance = 1, min = 1, max = 1},
		{name = "animalworld:elephantcorpse", chance = 7, min = 1, max = 1},
	},
	water_damage = 0,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 4,
	pathfinding = true,
	animation = {
		speed_normal = 80,
		stand_start = 0,
		stand_end = 100,
		walk_start = 300,
		walk_end = 450,
		punch_start = 100,
		punch_end = 300,
		die_start = 200,
		die_end = 300,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	view_range = 6,
	replace_rate = 10,
	replace_what = {"farming:soil", "farming:soil_wet"},
	replace_with = "default:dirt",
})


if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:elephant",
		nodes = {
			"default:dry_dirt_with_dry_grass", "mcl_core:dirt_with_grass",
			"ethereal:grove_dirt"
		},
		neighbors = {
			"group:grass", "group:normal_grass", "mcl_trees:leaves_acacia",
			"mcl_core:acacialeaves"
		},
		min_light = 0,
		interval = 60,
		chance = 2000,
		active_object_count = 3,
		min_height = 0,
		max_height = 65,
		day_toggle = true,

		on_spawn = function(self, pos)

			local nods = minetest.find_nodes_in_area_under_air(
				{x = pos.x - 4, y = pos.y - 3, z = pos.z - 4},
				{x = pos.x + 4, y = pos.y + 3, z = pos.z + 4},
				{"default:dry_dirt_with_dry_grass"})

			if nods and #nods > 0 then

				-- min herd of 3
				local iter = math.min(#nods, 3)

				for n = 1, iter do

					local pos2 = nods[random(#nods)]
					local kid = random(4) == 1 and true or nil

					pos2.y = pos2.y + 2

					if minetest.get_node(pos2).name == "air" then

						mobs:add_mob(pos2, {name = "animalworld:elephant", child = kid})
					end
				end
			end
		end
	})
end


mobs:register_egg("animalworld:elephant", S("Elephant"), "aelephant.png")

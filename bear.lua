
local S = minetest.get_translator("animalworld")

mobs:register_mob("animalworld:bear", {
	stepheight = 0.6, -- higher lets the engine lift it over fences (1 node high)
	do_custom = animalworld.respect_fences, -- no landing on fences after a jump
	type = animalworld.dangerous_type, -- "monster", or "animal" with animalworld.dangerous_animals
	follow = animalworld.diet("meat", "fish", "plants"), -- "animal" only: tamed with this food
	on_rightclick = animalworld.tame, -- "animal" only
	passive = false,
	attack_type = "dogfight",
	attack_animals = true,
	reach = 2,
	damage = 8,
	hp_min = 15,
	hp_max = 60,
	armor = 100,
	collisionbox = {-0.6, -0.01, -0.6, 0.6, 0.95, 0.6},
	visual = "mesh",
	mesh = "Bear.b3d",
	visual_size = {x = 1.0, y = 1.0},
	textures = animalworld.multiply_texture("texturebear.png", 14),
	sounds = {
		random = "animalworld_bear",
	},
	makes_footstep_sound = true,
	walk_velocity = 1,
	run_velocity = 3,
	runaway = false,
	jump_height = 6,
	stay_near = {
		{
			"people:feeder", "default:fern_1", "default:fern_2", "marinara:reed_bundle",
			"naturalbiomes:reed_bundle", "farming:straw"
		}, 6
	},
	drops = {
		{name = "mobs:meat_raw", chance = 1, min = 1, max = 1},
		{name = "animalworld:bearcorpse", chance = 7, min = 1, max = 1},
	},
	water_damage = 0,
	lava_damage = 4,
	light_damage = 0,
	fear_height = 2,
	animation = {
		speed_normal = 50,
		stand_start = 0,
		stand_end = 100,
		walk_start = 100,
		walk_end = 200,
		punch_start = 200,
		punch_end = 300,
		die_start = 200,
		die_end = 300,
		die_speed = 50,
		die_loop = false,
		die_rotate = true,
	},
	view_range = 8,
})


local spawn_on = {
	"mcl_core:podzol", "mcl_core:dirt_with_grass",
	"default:dirt_with_coniferous_litter", "default:permafrost_with_moss"
}

if minetest.get_modpath("ethereal") then
	table.insert(spawn_on, "ethereal:bamboo_dirt")
	table.insert(spawn_on, "ethereal:gray_dirt")
end

if core.get_modpath("livingdesert") then
	table.insert(spawn_on, "livingdesert:coldsteppe_ground3")
end

if not mobs.custom_spawn_animalworld then
	mobs:spawn({
		name = "animalworld:bear",
		nodes = spawn_on,
		neighbors = {
			"livingdesert:pine_leaves", "livingdesert:pine_leaves2",
			"livingdesert:pine_leaves3", "animalworld:animalworld_tundrashrub1",
			"animalworld:animalworld_tundrashrub2",
			"animalworld:animalworld_tundrashrub3",
			"animalworld:animalworld_tundrashrub4", "default:fern_1", "default:fern_2",
			"mcl_core:sprucetree", "mcl_trees:tree_spruce", "mcl_trees:leaves_spruce"
		},
		min_light = 0,
		interval = 60,
		chance = 1000,
		min_height = -15,
		max_height = 120,
	})
end


mobs:register_egg("animalworld:bear", S("Bear"), "abear.png")

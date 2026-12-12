extends GutTest
## Tests for the modular characters (scripts/characters/).


func test_the_kit_has_a_part_and_a_joint_for_every_bone() -> void:
	var kit: CharacterKit = CharacterKit.shared()
	assert_eq(CharacterKit.BONES.size(), 15)
	for entry: Array in CharacterKit.BONES:
		assert_true(kit.meshes.has(entry[0]), "a mesh for %s" % entry[0])
		assert_true(kit.joints.has(entry[0]), "a joint for %s" % entry[0])
	assert_gt(kit.joints["left_upper_arm"].x, 0.2, "the character's left is +X")
	assert_almost_eq(kit.rest_of("head").y, kit.joints["head"].y - kit.joints["chest"].y, 0.001)


func test_every_piece_has_a_bone_and_a_colour_role() -> void:
	var kit: CharacterKit = CharacterKit.shared()
	assert_gt(kit.pieces().size(), 10)
	for piece: String in kit.pieces():
		assert_true(kit.joints.has(CharacterKit.bone_of(piece)), "%s hangs from a real bone" % piece)
		assert_ne(CharacterGenerator.role_of(piece), "", "%s has a colour role" % piece)
	assert_eq(CharacterGenerator.role_of("left_hand"), "skin")


func test_archetypes_only_name_pieces_the_kit_has() -> void:
	var kit: CharacterKit = CharacterKit.shared()
	assert_gte(CharacterGenerator.archetypes().size(), 5)
	assert_false(CharacterGenerator.archetypes().has("woodcutter"), "the player's archetype is not a zombie")
	for archetype: String in CharacterGenerator.archetypes():
		for seed: int in 30:
			var look: Dictionary = CharacterGenerator.generate(archetype, seed)
			for piece: String in look["parts"] as PackedStringArray:
				assert_true(kit.meshes.has(piece), "%s wears %s, which the kit has" % [archetype, piece])
			for role: String in ["skin", "shirt", "trousers", "shoes", "sleeve", "upper_sleeve"]:
				assert_true((look["colours"] as Dictionary).has(role), "%s has a %s colour" % [archetype, role])


func test_the_same_seed_gives_the_same_character_and_seeds_differ() -> void:
	var first: Dictionary = CharacterGenerator.generate("farmer", 7)
	var again: Dictionary = CharacterGenerator.generate("farmer", 7)
	assert_eq(first["parts"], again["parts"])
	assert_eq(first["colours"], again["colours"])
	var seen: Dictionary[String, bool] = {}
	for seed: int in 40:
		var look: Dictionary = CharacterGenerator.generate("resident", seed)
		seen[str(look["parts"]) + str(look["colours"])] = true
	assert_gt(seen.size(), 15, "forty seeds give many different residents")


func test_a_zombie_has_zombie_skin_and_bare_arms_show_it() -> void:
	var look: Dictionary = CharacterGenerator.generate("policeman", 3, true)
	var skins: Array = CharacterGenerator.data()["zombie_skin"]
	var skin: Color = (look["colours"] as Dictionary)["skin"]
	assert_true(skins.any(func(rgb: Array) -> bool: return Color(rgb[0], rgb[1], rgb[2]).is_equal_approx(skin)))


func test_a_character_is_built_on_its_own_skeleton() -> void:
	var character: ModularCharacter = ModularCharacter.new()
	add_child_autofree(character)
	var look: Dictionary = CharacterGenerator.generate("farmer", 1)
	character.build(look)
	assert_eq(character.skeleton.get_bone_count(), 15)
	assert_eq(character.skeleton.get_bone_name(character.skeleton.get_bone_parent(character.skeleton.find_bone("left_hand"))), "left_lower_arm")
	assert_eq(character.parts_on("left_foot").size(), 1, "only the body part on a foot")
	var worn: int = 0
	for entry: Array in CharacterKit.BONES:
		worn += character.parts_on(entry[0]).size()
	assert_eq(worn, 15 + (look["parts"] as PackedStringArray).size(), "the body and every chosen piece")
	var other: ModularCharacter = ModularCharacter.new()
	add_child_autofree(other)
	other.build(CharacterGenerator.generate("farmer", 2))
	assert_ne(character.skeleton, other.skeleton, "each character has its own skeleton")
	assert_eq(character.player.get_animation("zombie_attack"), other.player.get_animation("zombie_attack"), "and they share the animations")


func test_an_animation_moves_the_bones_and_the_pieces_follow() -> void:
	var character: ModularCharacter = ModularCharacter.new()
	add_child_autofree(character)
	character.build(CharacterGenerator.generate("policeman", 0))
	var arm: int = character.skeleton.find_bone("left_upper_arm")
	assert_true(character.skeleton.get_bone_pose_rotation(arm).is_equal_approx(Quaternion.IDENTITY), "at rest first")
	character.hold("zombie_attack", 0.25)
	await wait_physics_frames(2)
	assert_gt(character.skeleton.get_bone_pose_rotation(arm).get_angle(), 1.0, "the arm is raised")
	var arm_holder: BoneAttachment3D = character.skeleton.get_node("LeftUpperArm") as BoneAttachment3D
	assert_gt(arm_holder.transform.basis.get_rotation_quaternion().get_angle(), 1.0, "the arm's holder turned with the bone")
	var head_holder: BoneAttachment3D = character.skeleton.get_node("Head") as BoneAttachment3D
	var head_now: Transform3D = character.skeleton.get_bone_global_pose(character.skeleton.find_bone("head"))
	assert_true(head_holder.transform.is_equal_approx(head_now), "what hangs on the head follows the head")


func test_the_skeleton_horde_view_shows_one_character_per_living_zombie() -> void:
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	var horde: HordeManager = HordeManager.new()
	horde.pool_size = 6
	add_child_autofree(horde)
	var no_obstacles: Array[AABB] = []
	horde.setup(40.0, no_obstacles, target)
	var view: SkeletonHordeView = SkeletonHordeView.new()
	add_child_autofree(view)
	view.setup(horde)
	assert_eq(view.characters.size(), 6)
	var index: int = horde.spawn(Vector3(8.0, 0.0, 0.0))
	await wait_physics_frames(3)
	assert_true(view.characters[index].visible)
	assert_almost_eq(view.characters[index].position.z, horde.positions[index].z, 0.01)
	assert_eq(view.characters[index].player.current_animation, "zombie_shamble_loop")
	assert_false(view.characters[(index + 1) % 6].visible, "the others stay hidden")
	horde.damage(index, 1000.0)
	await wait_physics_frames(2)
	assert_false(view.characters[index].visible, "a dead zombie's character is put away")


func test_the_batched_view_draws_every_kind_of_part_once_for_the_whole_horde() -> void:
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	var horde: HordeManager = HordeManager.new()
	horde.pool_size = 20
	add_child_autofree(horde)
	var no_obstacles: Array[AABB] = []
	horde.setup(40.0, no_obstacles, target)
	var view: ModularHordeView = ModularHordeView.new()
	add_child_autofree(view)
	view.setup(horde)
	assert_eq(view.get_child_count(), view.batches.size(), "nothing but batches: no node per zombie")
	assert_lte(view.batches.size(), 15 + CharacterKit.shared().pieces().size())
	assert_eq(view.parts.size(), view.batches.size())
	var straw: int = view.parts.find("head__hat_straw")
	assert_gt(straw, -1, "someone in twenty wears a straw hat")
	var with_hat: int = -1
	var without: int = -1
	for index: int in 20:
		if view.wears(straw, index):
			with_hat = index
		else:
			without = index
	assert_gt(with_hat, -1)
	assert_gt(without, -1, "and someone does not")
	assert_true(view.wears(view.parts.find("chest"), without), "everyone has a chest")
	assert_eq(view.colour_of(with_hat, "left_hand"), (view.looks[with_hat]["colours"] as Dictionary)["skin"])
	assert_eq(view.bone_of_batch[straw], 2, "the hat follows the head")


func test_the_three_ways_to_draw_the_horde_swap() -> void:
	var target: Node3D = Node3D.new()
	add_child_autofree(target)
	var horde: HordeManager = HordeManager.new()
	horde.pool_size = 4
	add_child_autofree(horde)
	var no_obstacles: Array[AABB] = []
	horde.setup(40.0, no_obstacles, target)
	var views: HordeViews = HordeViews.new()
	add_child_autofree(views)
	views.setup(horde)
	assert_true(views.current() is ModularHordeView, "modular zombies are the default")
	views.show_mode(HordeViews.Mode.BOX)
	assert_false(views.current() is ModularHordeView)
	assert_true(views.current().visible)
	assert_false((views.get_child(0) as Node3D).visible, "the modular view is put away")
	views.show_mode(HordeViews.Mode.SKELETONS)
	assert_true(views.current() is SkeletonHordeView)

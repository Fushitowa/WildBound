extends Node

var failures: int = 0

func _ready() -> void:
	_run_checks.call_deferred()

func _run_checks() -> void:
	var world_scene := load("res://world/scenes/wildbound_world.tscn") as PackedScene
	_expect(world_scene != null, "Main world scene resource loads")
	if world_scene == null:
		_finish()
		return

	var world := world_scene.instantiate() as Node3D
	add_child(world)
	await get_tree().physics_frame
	var player := world.get_node_or_null("PlayerSurvivor") as CharacterBody3D
	var camera := world.get_node_or_null("TopDownCamera") as Camera3D
	var generator := world.get_node_or_null("InfiniteWorldStreamer")
	_expect(player != null, "World creates player")
	_expect(camera != null, "World creates camera")
	_expect(generator != null, "World creates chunk streamer")
	if player == null or camera == null or generator == null:
		_finish(world)
		return
	var city := world.get_node_or_null("AbandonedCityCore") as Node3D
	_expect(world.get_node_or_null("AuthoredWorldGround") is MeshInstance3D, "Authored map has a continuous ground surface")
	_expect(city != null, "Authored abandoned city core loads")
	_expect(world.get_tree().get_nodes_in_group("world_regions").size() == 7, "All seven authored world regions remain present")
	if city != null:
		var city_buildings := world.get_tree().get_nodes_in_group("city_buildings")
		_expect(city_buildings.size() >= 28, "City contains distinct collidable buildings across its districts")
		var fence_colliders := world.get_tree().get_nodes_in_group("city_fences")
		_expect(fence_colliders.size() >= 4, "Visible residential fences have collision bodies")
		var vehicle_colliders := world.get_tree().get_nodes_in_group("world_vehicles")
		_expect(vehicle_colliders.size() >= 12, "Abandoned vehicles have collision bodies")
		var missing_obstacle_shapes := 0
		for obstacle in world.get_tree().get_nodes_in_group("world_obstacles"):
			if obstacle.find_children("*", "CollisionShape3D", true, false).is_empty():
				missing_obstacle_shapes += 1
		_expect(missing_obstacle_shapes == 0, "World obstacle bodies each contain active collision shapes")
		var hospital_found := false
		var supermarket_found := false
		for building in city_buildings:
			var landmark_name := str(building.get_meta("landmark_name", ""))
			hospital_found = hospital_found or landmark_name.contains("Hospital")
			supermarket_found = supermarket_found or landmark_name.contains("Supermarket")
		_expect(hospital_found, "Hospital landmark is present")
		_expect(supermarket_found, "Commercial supermarket landmark is present")
		_expect(city.get_node_or_null("BrokenWindows") is MultiMeshInstance3D, "City facade windows are batched")
		_expect(city.get_node_or_null("ReclaimedIvy") is MultiMeshInstance3D, "Building ivy is batched")
		_expect(city.get_node_or_null("UrbanTrees") is MultiMeshInstance3D, "Urban vegetation is batched")
		_expect(city.get_node_or_null("CountyToResearchConnector") is MeshInstance3D, "County road connects to the northern research route")
		_expect(world.get_tree().get_nodes_in_group("city_road_surfaces").size() >= 12, "City roads have static walkable collision surfaces")
		_expect(world.get_tree().get_nodes_in_group("city_sidewalk_surfaces").size() >= 24, "City sidewalks have static collision surfaces")
		_expect(city.get_node_or_null("CivicGreenSpace") is MeshInstance3D, "City layout preserves a civic open space")
		var house := city.get_node_or_null("MapleStreetHouseCollision") as StaticBody3D
		_expect(house != null and bool(house.get_meta("interior_floor_area", 0.0) > 0.0), "Maple Street House is built as an enterable interior")
		if house != null:
			_expect(house.find_children("*", "CollisionShape3D", true, false).size() >= 10, "House contains a furnished interior room layout")
		_expect(world.get_tree().get_nodes_in_group("interior_roof_fade_areas").size() >= 5, "Playable interiors have occupancy areas for roof visibility")
		var maple_roof: MeshInstance3D
		for child in city.get_children():
			if child is MeshInstance3D and child.position.distance_to(Vector3(-416.0, 21.0, 105.0)) < 0.1:
				maple_roof = child as MeshInstance3D
		var spawn_before_interior := player.global_position
		player.global_position = city.to_global(Vector3(-416.0, 4.0, 105.0))
		for frame in range(2):
			await get_tree().physics_frame
		_expect(maple_roof != null and not maple_roof.visible, "House roof hides when the survivor enters the interior")
		player.global_position = spawn_before_interior
		for frame in range(2):
			await get_tree().physics_frame
		_expect(maple_roof != null and maple_roof.visible, "House roof returns after the survivor exits the interior")
		var market := city.get_node_or_null("CountySupermarketCollision") as StaticBody3D
		var clinic := city.get_node_or_null("HospitalOutpatientWingCollision") as StaticBody3D
		_expect(market != null and int(market.get_meta("interior_floor_area", 0)) > 0, "Supermarket has a furnished, collidable interior")
		_expect(clinic != null and int(clinic.get_meta("interior_floor_area", 0)) > 0, "Hospital wing has an interior with beds and reception")
		var sample := city.get_node_or_null("ResidentialQualitySample") as Node3D
		_expect(sample != null, "Residential detail quality sample is present")
		if sample != null:
			var sample_car := sample.get_node_or_null("AbandonedSamplePickup") as VehicleBody3D
			_expect(sample_car != null and sample_car.find_children("*", "CollisionShape3D", true, false).size() > 0, "Detailed sample pickup has a driveable physics body and collision hull")
			_expect(sample_car != null and sample_car.find_children("*", "VehicleWheel3D", true, false).size() == 4, "Driveable pickup has four suspension wheels")
			var porch := sample.get_node_or_null("ResidentialSamplePorchCollision") as StaticBody3D
			_expect(porch != null and porch.find_children("*", "CollisionShape3D", true, false).size() > 0, "Raised sample porch has walkable collision")
			var tree_colliders := sample.find_children("*", "StaticBody3D", true, false)
			tree_colliders = tree_colliders.filter(func(body): return body.is_in_group("environment_sample_trees"))
			_expect(tree_colliders.size() == 2, "Sample street trees have trunk collision")
			_expect(int(sample.get_meta("road_crack_mark_count", 0)) == 3 and sample.get_node_or_null("ProceduralDetailBatch") is MultiMeshInstance3D, "Residential sample road has batched flush crack detail")
	_expect(world.get_tree().get_nodes_in_group("player").size() == 1, "World contains exactly one active player")
	var visual_root := player.get_node_or_null("SurvivorVisual") as Node3D
	_expect(visual_root != null and visual_root.visible, "Survivor visual root is visible")
	_expect(world.get_tree().get_nodes_in_group("survivor_face_details").size() >= 9, "Survivor face has eyes, brows, and a readable mouth")
	_expect(world.get_tree().get_nodes_in_group("survivor_hand_details").size() >= 6, "Survivor gloves have separate palm, thumb, and knuckle details")
	var character_meshes: Array[Node] = []
	if visual_root != null:
		character_meshes = visual_root.find_children("*", "MeshInstance3D", true, false)
	_expect(character_meshes.size() >= 20, "Survivor has a complete modular 3D mesh")
	var skeleton := player.get_node_or_null("SurvivorVisual/SurvivorSkeleton") as Skeleton3D
	_expect(skeleton != null and skeleton.get_bone_count() >= 18, "Survivor has a humanoid Skeleton3D hierarchy")
	if skeleton != null:
		var pelvis_bone := skeleton.find_bone("Pelvis")
		_expect(pelvis_bone >= 0 and skeleton.get_bone_global_pose(pelvis_bone).origin.y > 6.0, "Skeleton rest pose is applied before limb visuals attach")
	_expect(player.get_node_or_null("SurvivorVisual/SurvivorSkeleton/LeftArmAttachment") is BoneAttachment3D, "Animated arm geometry is attached to the rig")
	_expect(player.get_node_or_null("SurvivorVisual/SurvivorSkeleton/LeftForearmAttachment") is BoneAttachment3D, "Forearm geometry follows the articulated elbow bone")
	_expect(player.get_node_or_null("SurvivorVisual/SurvivorSkeleton/LeftHandAttachment") is BoneAttachment3D, "Glove geometry follows the articulated wrist and hand bones")
	_expect(player.get_node_or_null("SurvivorVisual/SurvivorSkeleton/RightLegAttachment") is BoneAttachment3D, "Animated leg geometry is attached to the rig")
	_expect(player.get_node_or_null("SurvivorVisual/SurvivorSkeleton/LeftFootAttachment") is BoneAttachment3D, "Boots attach to articulated feet independently of collision")
	_expect(player.scale.is_equal_approx(Vector3.ONE * 0.8), "Survivor uses a readable world scale")
	_expect(player.global_position.is_equal_approx(player.get("respawn_position")), "Player starts at its configured spawn position")
	_expect(camera.get("follow_target") == player, "Camera targets the active player")
	var sample_vehicle := world.get_tree().get_first_node_in_group("drivable_vehicles") as VehicleBody3D
	if sample_vehicle != null:
		var saved_position := player.global_position
		player.global_position = sample_vehicle.global_position + Vector3(25.0, 0.0, 0.0)
		player.call("_try_enter_vehicle")
		_expect(player.get("current_vehicle") == sample_vehicle and not player.visible, "Interaction hides the survivor and enters the nearby pickup")
		_expect(camera.get("follow_target") == sample_vehicle, "Camera follows the vehicle while driving")
		Input.action_press("move_forward")
		sample_vehicle.call("_physics_process", 0.1)
		Input.action_release("move_forward")
		_expect(sample_vehicle.engine_force > 0.0, "Forward input applies engine force to the pickup")
		Input.action_press("move_right")
		sample_vehicle.call("_physics_process", 0.1)
		Input.action_release("move_right")
		_expect(sample_vehicle.steering > 0.0, "Steering input turns the pickup wheels")
		player.call("_exit_vehicle")
		_expect(player.get("current_vehicle") == null and player.visible, "Interaction exits the pickup and restores the survivor")
		_expect(camera.get("follow_target") == player, "Camera returns to the survivor after exiting the vehicle")
		player.global_position = saved_position
	_expect(InputMap.has_action("jump") and not InputMap.action_get_events("jump").is_empty(), "Jump is configured in the project Input Map")
	_expect(InputMap.has_action("camera_rotate_left") and InputMap.has_action("camera_rotate_right"), "Camera rotation uses Input Map actions")
	var collision := player.get_node_or_null("PlayerCollider") as CollisionShape3D
	_expect(collision != null and collision.shape is CapsuleShape3D, "Player has a capsule collider")
	_expect((player.collision_layer & 1) != 0 and (player.collision_mask & 1) != 0, "Player collider shares the solid-world collision layer and mask")
	var test_wall := StaticBody3D.new()
	var test_wall_shape := CollisionShape3D.new()
	var test_wall_box := BoxShape3D.new()
	test_wall_box.size = Vector3(8.0, 30.0, 30.0)
	test_wall_shape.shape = test_wall_box
	test_wall.add_child(test_wall_shape)
	add_child(test_wall)
	test_wall.global_position = player.global_position + Vector3(24.0, 10.0, 0.0)
	await get_tree().physics_frame
	_expect(player.test_move(player.global_transform, Vector3(36.0, 0.0, 0.0)), "CharacterBody3D stops at a solid wall instead of ghosting through")
	test_wall.queue_free()
	for frame in range(10):
		await get_tree().physics_frame
	_expect(player.is_on_floor(), "Player settles onto the starting ground")
	_expect(_lowest_visual_world_y(visual_root) >= 0.0, "Survivor boots remain above the ground instead of clipping through it")
	_expect(is_equal_approx(float(player.get("walk_speed")), 20.0), "Walking speed remains tuned to 20.0")
	_expect(is_equal_approx(float(player.get("sprint_speed")), 35.0), "Sprint speed remains tuned to 35.0")
	_expect(is_equal_approx(float(player.get("jump_velocity")), 25.0), "Jump launch speed remains tuned to 25.0")
	_expect(is_equal_approx(float(player.get("max_fall_speed")), 40.0), "Terminal fall speed remains capped at 40.0")
	var survival: Node = player.get_node("SurvivalComponent")
	for frame in range(12):
		await get_tree().physics_frame
	_expect(player.get("animation_state") == &"idle", "Grounded survivor begins in idle animation state")
	var walk_start := player.global_position
	Input.action_press("move_forward")
	for frame in range(30):
		await get_tree().physics_frame
	Input.action_release("move_forward")
	var walked_distance := Vector2(player.global_position.x - walk_start.x, player.global_position.z - walk_start.z).length()
	var walked_speed := Vector2(player.velocity.x, player.velocity.z).length()
	_expect(walked_distance > 1.0, "Input Map forward action moves the survivor")
	_expect(walked_speed >= 19.4 and walked_speed <= 20.6, "Walking reaches its tuned speed")
	_expect(_lowest_visual_world_y(visual_root) >= 0.0, "Walking gait keeps the boot soles clear of the floor")
	_expect(player.get("animation_state") == &"walking", "Walking selects its procedural animation state")
	var left_leg_bone := skeleton.find_bone("LeftUpperLeg") if skeleton != null else -1
	_expect(left_leg_bone >= 0 and not skeleton.get_bone_pose_rotation(left_leg_bone).is_equal_approx(Quaternion.IDENTITY), "Walking drives the humanoid leg bone pose")
	var right_start := player.global_position
	Input.action_press("move_right")
	for frame in range(30):
		await get_tree().physics_frame
	Input.action_release("move_right")
	_expect(player.global_position.x > right_start.x + 1.0, "Right movement action travels across the world")
	var back_start := player.global_position
	Input.action_press("move_back")
	for frame in range(30):
		await get_tree().physics_frame
	Input.action_release("move_back")
	_expect(player.global_position.z > back_start.z + 1.0, "Backward movement action travels across the world")
	var left_start := player.global_position
	Input.action_press("move_left")
	for frame in range(30):
		await get_tree().physics_frame
	Input.action_release("move_left")
	_expect(player.global_position.x < left_start.x - 1.0, "Left movement action travels across the world")

	Input.action_press("move_forward")
	Input.action_press("sprint")
	for frame in range(50):
		await get_tree().physics_frame
	var sprint_speed := Vector2(player.velocity.x, player.velocity.z).length()
	var stamina_after_sprint := float(survival.get("stamina"))
	_expect(sprint_speed >= 34.0 and sprint_speed <= 35.6, "Sprint reaches its tuned speed")
	_expect(_lowest_visual_world_y(visual_root) >= 0.0, "Sprint gait keeps the boot soles clear of the floor")
	_expect(stamina_after_sprint < 100.0, "Movement sprint consumes survival stamina")
	_expect(player.get("animation_state") == &"sprinting", "Sprinting selects its procedural animation state")
	Input.action_release("sprint")
	for frame in range(30):
		await get_tree().physics_frame
	_expect(absf(Vector2(player.velocity.x, player.velocity.z).length() - float(player.get("walk_speed"))) < 0.5, "Releasing sprint returns to walking speed")
	Input.action_release("move_forward")
	Input.action_press("move_forward")
	Input.action_press("move_right")
	for frame in range(30):
		await get_tree().physics_frame
	var diagonal_speed := Vector2(player.velocity.x, player.velocity.z).length()
	_expect(absf(diagonal_speed - float(player.get("walk_speed"))) < 0.5, "Diagonal input is normalized to walking speed")
	Input.action_release("move_forward")
	Input.action_release("move_right")
	for frame in range(35):
		await get_tree().physics_frame
	var jump_origin_y := player.global_position.y
	var jump_event := InputEventAction.new()
	jump_event.action = "jump"
	jump_event.pressed = true
	player.call("_unhandled_input", jump_event)
	_expect(float(player.get("_jump_buffer_left")) > 0.0, "Mapped Space input reaches the player's jump buffer")
	player.call("_physics_process", 1.0 / 60.0)
	_expect(player.velocity.y > 24.0, "Space action applies grounded jump velocity")
	_expect(player.get("animation_state") == &"jump_start", "Jump selects the jump-start animation state")
	for frame in range(10):
		await get_tree().physics_frame
	_expect(player.global_position.y > jump_origin_y + 0.5, "Jump rises under gravity-driven physics")
	_expect(player.get("animation_state") == &"jump_ascending", "Upward motion selects the jump-ascending state")
	var falling_velocity_before_repress := player.velocity.y
	var vertical_before_air_press := player.velocity.y
	player.call("queue_jump")
	await get_tree().physics_frame
	_expect(player.velocity.y < falling_velocity_before_repress and player.velocity.y < vertical_before_air_press, "Airborne jump press cannot reset vertical velocity")
	var landed := false
	var observed_falling := false
	var fall_started := false
	var falling_frames := 0
	for frame in range(360):
		await get_tree().physics_frame
		if player.get("animation_state") == &"jump_falling":
			observed_falling = true
			fall_started = true
		if fall_started:
			falling_frames += 1
		if player.is_on_floor():
			landed = true
			break
	_expect(observed_falling, "Downward motion selects the jump-falling state")
	_expect(falling_frames > 0 and falling_frames <= 150, "Descent uses faster gravity and reaches landing promptly")
	_expect(landed, "Jump lands back on the starting ground")
	_expect(player.get("animation_state") == &"landing", "Ground contact selects the landing recovery state")
	player.global_position += Vector3.UP * 100.0
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	player.velocity.y = -42.0
	player.call("_physics_process", 0.1)
	_expect(is_equal_approx(player.velocity.y, -40.0), "Downward velocity clamps to the 40.0 unit-per-second terminal speed")
	player.global_position = player.get("respawn_position")
	player.velocity = Vector3.ZERO
	for frame in range(10):
		await get_tree().physics_frame

	var stat_widgets: Dictionary = world.get("stat_widgets")
	_expect(stat_widgets.size() == 4, "HUD registers all four survival bars")
	_expect(survival.get_signal_connection_list("stat_changed").size() == 1, "HUD has one stat signal connection")
	var health_widget: Dictionary = stat_widgets[&"health"]
	var health_bar: ProgressBar = health_widget["bar"]
	_expect(health_bar.is_inside_tree(), "Survival bars are attached and renderable")
	_expect(world.get_node("TestControlsHUD/Hotbar").is_inside_tree(), "Hotbar is attached and renderable")
	survival.set("critical_threshold", 80.0)
	survival.call("damage_health", 25.0)
	_expect(is_equal_approx(health_bar.value, 75.0), "HUD health bar follows survival changes")
	var health_fill := health_bar.get_theme_stylebox("fill") as StyleBoxFlat
	_expect(health_fill.bg_color.is_equal_approx(Color(0.86, 0.22, 0.15)), "HUD uses the configured critical threshold")

	var loaded_chunks: Dictionary = generator.get("loaded_chunks")
	_expect(loaded_chunks.size() > 0 and loaded_chunks.size() < 25, "Streamer leaves authored-footprint tiles to the authored map")
	for loaded_key in loaded_chunks.keys():
		_expect(not bool(generator.call("_chunk_overlaps_authored_area", loaded_key)), "Streamed chunk does not overlap authored footprint")
	var old_key: Vector2i = loaded_chunks.keys()[0]
	var old_chunk: Node3D = loaded_chunks[old_key]
	player.global_position += Vector3(5200.0, 0.0, 0.0)
	generator.call("_sync_chunks", false)
	var updated_chunks: Dictionary = generator.get("loaded_chunks")
	_expect(updated_chunks.size() == 25, "Crossing chunks preserves the configured loaded count")
	_expect(not updated_chunks.has(old_key), "Distant chunks leave the active registry")
	var sample_key: Vector2i = updated_chunks.keys()[0]
	var repeated_chunk_a: Node3D = generator.call("_build_chunk", sample_key)
	var repeated_chunk_b: Node3D = generator.call("_build_chunk", sample_key)
	var grass_a := repeated_chunk_a.find_child("GeneratedGrass", true, false) as MultiMeshInstance3D
	var grass_b := repeated_chunk_b.find_child("GeneratedGrass", true, false) as MultiMeshInstance3D
	_expect(grass_a != null and grass_b != null and grass_a.multimesh.get_instance_transform(0).is_equal_approx(grass_b.multimesh.get_instance_transform(0)), "Chunk foliage generation is deterministic")
	repeated_chunk_a.free()
	repeated_chunk_b.free()
	await get_tree().process_frame
	_expect(not is_instance_valid(old_chunk), "Unloaded chunk is freed")

	var death_overlay := world.get_node("TestControlsHUD/DeathOverlay") as ColorRect
	survival.call("damage_health", 100.0)
	_expect(bool(player.get("is_dead")), "Zero health disables player movement")
	_expect(death_overlay.visible, "Death interface appears")
	var dead_position := player.global_position
	player.velocity = Vector3(100.0, 0.0, 0.0)
	player.call("_physics_process", 0.1)
	_expect(player.global_position.is_equal_approx(dead_position) and player.velocity.is_zero_approx(), "Dead player physics does not move the character")
	_expect(player.get("animation_state") == &"dead", "Dead state selects the death pose")
	player.call("respawn_after_death")
	_expect(not bool(player.get("is_dead")), "Player leaves the death state on respawn")
	_expect(player.get("animation_state") == &"idle", "Respawn resets the character animation state")
	_expect(not death_overlay.visible, "Respawn hides the death interface")
	_expect(is_equal_approx(float(survival.get("health")), 100.0), "Death respawn restores health")
	_expect(player.global_position.is_equal_approx(player.get("respawn_position")), "Death respawn restores authored position")
	_expect((camera.get("focus_point") as Vector3).is_equal_approx(player.global_position + Vector3.UP * float(camera.get("focus_height"))), "Third-person camera focus resets at survivor height")
	survival.set("hunger", 42.0)
	player.global_position.y = -100.0
	player.call("_physics_process", 0.1)
	_expect(player.global_position.is_equal_approx(player.get("respawn_position")), "Fall detection restores the player position")
	_expect(is_equal_approx(float(survival.get("hunger")), 42.0), "Ordinary fall respawn preserves survival stats")

	var start_distance := float(camera.get("distance"))
	var start_yaw := float(camera.get("yaw"))
	Input.action_press("camera_rotate_left")
	camera.call("_process", 0.2)
	Input.action_release("camera_rotate_left")
	_expect(float(camera.get("yaw")) < start_yaw, "Mapped camera-left input rotates the camera")
	var zoom_event := InputEventMouseButton.new()
	zoom_event.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom_event.pressed = true
	camera.call("_unhandled_input", zoom_event)
	camera.call("_process", 0.1)
	_expect(float(camera.get("distance")) < start_distance, "Camera zoom eases toward its target")
	_expect(float(camera.get("distance")) >= float(camera.get("min_distance")), "Camera zoom stays above its minimum")
	var focus_point: Vector3 = camera.get("focus_point")
	var camera_offset := camera.global_position - focus_point
	_expect(camera_offset.z > 0.0 and camera_offset.y > 0.0, "Third-person camera stays behind and above the survivor")
	var obstruction := StaticBody3D.new()
	obstruction.name = "CameraCollisionTestObstacle"
	var obstruction_shape := CollisionShape3D.new()
	var obstruction_box := BoxShape3D.new()
	obstruction_box.size = Vector3(18.0, 18.0, 18.0)
	obstruction_shape.shape = obstruction_box
	obstruction.add_child(obstruction_shape)
	var ray_direction := camera_offset.normalized()
	world.add_child(obstruction)
	obstruction.global_position = focus_point + ray_direction * 55.0
	await get_tree().physics_frame
	camera.call("_update_transform")
	_expect(float(camera.get("effective_distance")) < float(camera.get("distance")), "Camera collision pulls the view in front of solid cover")
	obstruction.queue_free()
	_finish(world)

func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS ", description)
	else:
		failures += 1
		push_error("FAIL " + description)

func _lowest_visual_world_y(visual_root: Node3D) -> float:
	var lowest := INF
	for node in visual_root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var bounds := mesh_node.get_aabb()
		for corner_index in range(8):
			var corner := Vector3(
				bounds.position.x + (bounds.size.x if corner_index & 1 else 0.0),
				bounds.position.y + (bounds.size.y if corner_index & 2 else 0.0),
				bounds.position.z + (bounds.size.z if corner_index & 4 else 0.0)
			)
			lowest = minf(lowest, mesh_node.to_global(corner).y)
	return lowest

func _finish(world: Node = null) -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	await get_tree().process_frame
	print("WORLD_STABILITY_TEST failures=", failures)
	get_tree().quit(1 if failures > 0 else 0)

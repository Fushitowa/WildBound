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
	_expect(city != null, "Authored abandoned city core loads")
	_expect(world.get_tree().get_nodes_in_group("world_regions").size() == 7, "All seven authored world regions remain present")
	if city != null:
		var city_buildings := world.get_tree().get_nodes_in_group("city_buildings")
		_expect(city_buildings.size() >= 28, "City contains distinct collidable buildings across its districts")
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
	_expect(world.get_tree().get_nodes_in_group("player").size() == 1, "World contains exactly one active player")
	var visual_root := player.get_node_or_null("SurvivorVisual") as Node3D
	_expect(visual_root != null and visual_root.visible, "Survivor visual root is visible")
	var character_meshes: Array[Node] = []
	if visual_root != null:
		character_meshes = visual_root.find_children("*", "MeshInstance3D", true, false)
	_expect(character_meshes.size() >= 20, "Survivor has a complete modular 3D mesh")
	_expect(player.scale.is_equal_approx(Vector3.ONE * 0.8), "Survivor uses a readable world scale")
	_expect(player.global_position.is_equal_approx(player.get("respawn_position")), "Player starts at its configured spawn position")
	_expect(camera.get("follow_target") == player, "Camera targets the active player")
	var collision := player.get_node_or_null("PlayerCollider") as CollisionShape3D
	_expect(collision != null and collision.shape is CapsuleShape3D, "Player has a capsule collider")
	for frame in range(6):
		await get_tree().physics_frame
	_expect(player.is_on_floor(), "Player settles onto the starting ground")

	var survival: Node = player.get_node("SurvivalComponent")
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
	_expect(loaded_chunks.size() == 25, "Streamer loads the configured 5 by 5 chunk radius")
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
	player.call("respawn_after_death")
	_expect(not bool(player.get("is_dead")), "Player leaves the death state on respawn")
	_expect(not death_overlay.visible, "Respawn hides the death interface")
	_expect(is_equal_approx(float(survival.get("health")), 100.0), "Death respawn restores health")
	_expect(player.global_position.is_equal_approx(player.get("respawn_position")), "Death respawn restores authored position")
	_expect((camera.get("focus_point") as Vector3).is_equal_approx(player.global_position), "Camera focus resets with the player")
	survival.set("hunger", 42.0)
	player.global_position.y = -100.0
	player.call("_physics_process", 0.1)
	_expect(player.global_position.is_equal_approx(player.get("respawn_position")), "Fall detection restores the player position")
	_expect(is_equal_approx(float(survival.get("hunger")), 42.0), "Ordinary fall respawn preserves survival stats")

	var start_distance := float(camera.get("distance"))
	var zoom_event := InputEventMouseButton.new()
	zoom_event.button_index = MOUSE_BUTTON_WHEEL_UP
	zoom_event.pressed = true
	camera.call("_unhandled_input", zoom_event)
	camera.call("_process", 0.1)
	_expect(float(camera.get("distance")) < start_distance, "Camera zoom eases toward its target")
	_expect(float(camera.get("distance")) >= float(camera.get("min_distance")), "Camera zoom stays above its minimum")
	_finish(world)

func _expect(condition: bool, description: String) -> void:
	if condition:
		print("PASS ", description)
	else:
		failures += 1
		push_error("FAIL " + description)

func _finish(world: Node = null) -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	await get_tree().process_frame
	print("WORLD_STABILITY_TEST failures=", failures)
	get_tree().quit(1 if failures > 0 else 0)

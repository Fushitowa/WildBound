extends Node3D

const CameraRig = preload("res://world/scripts/top_down_camera.gd")
const SURVIVAL_SCRIPT = preload("res://world/scripts/survival/survival_component.gd")

var rng := RandomNumberGenerator.new()
var materials: Dictionary = {}
var survival_component: Node
var stat_widgets: Dictionary = {}
var death_overlay: ColorRect

func _ready() -> void:
	scale = Vector3.ONE * 2.5
	rng.seed = 8132026
	_create_environment()
	_create_terrain()
	_create_regions()
	_create_roads_and_river()
	_create_city_core()
	_create_landmarks()
	_create_abandoned_set_dressing()
	_create_vegetation()
	_create_player()
	_create_camera()
	_create_procedural_extension()

func _create_environment() -> void:
	var env := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_SKY
	settings.sky = Sky.new()
	settings.sky.sky_material = ProceduralSkyMaterial.new()
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color(0.57, 0.65, 0.61)
	settings.ambient_light_energy = 0.8
	settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	settings.fog_enabled = true
	settings.fog_light_color = Color(0.38, 0.47, 0.42)
	settings.fog_light_energy = 0.52
	settings.fog_density = 0.00018
	env.environment = settings
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.name = "LateAfternoonSun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.85, 0.68)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _create_terrain() -> void:
	# The central authored map owns a stable ground surface. Wilderness chunks begin
	# beyond this aligned footprint, so streamed tiles never draw over authored content.
	var authored_ground := MeshInstance3D.new()
	authored_ground.name = "AuthoredWorldGround"
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(1872.0, 0.1, 1872.0)
	authored_ground.mesh = ground_mesh
	authored_ground.position.y = -0.05
	authored_ground.material_override = _material(Color(0.28, 0.36, 0.24), 1.0)
	add_child(authored_ground)

	var ground_collision := StaticBody3D.new()
	ground_collision.name = "StartingAreaGroundCollision"
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(1872.0, 4.0, 1872.0)
	ground_shape.shape = ground_box
	ground_shape.position.y = -2.0
	ground_collision.add_child(ground_shape)
	add_child(ground_collision)

	# Low ridges give the forest and facility approaches a little silhouette variation.
	for ridge in [
		[Vector3(-690, 0, -410), Vector3(280, 28, 90), -12.0],
		[Vector3(30, 0, -570), Vector3(360, 20, 70), 8.0],
		[Vector3(600, 0, -270), Vector3(220, 18, 80), -18.0]
	]:
		var hill := _box("TerrainRidge", ridge[1], ridge[0] + Vector3(0, -3, 0), Color(0.25, 0.33, 0.21))
		hill.rotation_degrees.y = ridge[2]

func _create_regions() -> void:
	_region("Rural Countryside", Vector3(-590, 0, 360), Vector2(510, 420), Color(0.28, 0.38, 0.23))
	_region("Abandoned Town", Vector3(-215, 0, 165), Vector2(410, 360), Color(0.35, 0.37, 0.29))
	_region("Dense Forest", Vector3(-585, 0, -330), Vector2(540, 430), Color(0.14, 0.28, 0.19))
	_region("Research Facility", Vector3(-80, 0, -355), Vector2(360, 290), Color(0.33, 0.36, 0.31))
	_region("Military Facility", Vector3(370, 0, -390), Vector2(390, 300), Color(0.32, 0.35, 0.29))
	_region("Industrial Wasteland", Vector3(435, 0, 105), Vector2(410, 390), Color(0.37, 0.34, 0.26))
	_region("Chemical Exclusion Zone", Vector3(665, 0, 480), Vector2(330, 310), Color(0.34, 0.32, 0.23))

func _region(label: String, center: Vector3, size: Vector2, color: Color) -> void:
	var patch := _box("Region_" + label.replace(" ", ""), Vector3(size.x, 0.1, size.y), center + Vector3(0, 0.05, 0), color)
	patch.add_to_group("world_regions")
	patch.material_override = _material(color, 0.92)

func _create_roads_and_river() -> void:
	_ribbon("CountyRoad", [Vector3(-820, 0, 470), Vector3(-590, 0, 360), Vector3(-430, 0, 300), Vector3(-215, 0, 165), Vector3(-130, 0, -80), Vector3(-80, 0, -355)], 20.0, Color(0.29, 0.28, 0.24))
	_ribbon("EasternHighway", [Vector3(-215, 0, 165), Vector3(40, 0, 185), Vector3(250, 0, 150), Vector3(435, 0, 105), Vector3(540, 0, 320), Vector3(665, 0, 480)], 24.0, Color(0.27, 0.27, 0.25))
	_ribbon("ForestServiceRoad", [Vector3(-585, 0, -330), Vector3(-375, 0, -270), Vector3(-80, 0, -355), Vector3(150, 0, -420), Vector3(370, 0, -390)], 15.0, Color(0.32, 0.31, 0.25))
	_ribbon("RailSpur", [Vector3(-300, 0, 225), Vector3(5, 0, 275), Vector3(275, 0, 240), Vector3(435, 0, 105)], 8.0, Color(0.20, 0.21, 0.19))

	_ribbon("ContaminatedRiver", [Vector3(250, 0, -690), Vector3(285, 0, -440), Vector3(350, 0, -170), Vector3(420, 0, 50), Vector3(515, 0, 270), Vector3(625, 0, 580), Vector3(700, 0, 700)], 74.0, Color(0.20, 0.34, 0.32))
	_bridge(Vector3(355, 0, -155), "Northern Service Bridge")
	_bridge(Vector3(448, 0, 112), "Central Highway Bridge")

func _create_landmarks() -> void:
	_building("Farmstead", Vector3(-690, 0, 395), Vector3(66, 28, 48), Color(0.43, 0.36, 0.26), true)
	_building("Barn", Vector3(-490, 0, 480), Vector3(90, 38, 65), Color(0.39, 0.27, 0.21), true)
	_building("Hunting Cabin", Vector3(-685, 0, -430), Vector3(54, 25, 45), Color(0.32, 0.25, 0.19), true)
	_building("Research Block", Vector3(-80, 0, -370), Vector3(106, 42, 75), Color(0.43, 0.45, 0.42), true)
	_building("Military Barracks", Vector3(315, 0, -425), Vector3(86, 31, 52), Color(0.31, 0.36, 0.30), true)
	_building("Watchtower", Vector3(465, 0, -340), Vector3(24, 68, 24), Color(0.31, 0.34, 0.29), false)
	_building("Chemical Works", Vector3(490, 0, 145), Vector3(112, 46, 84), Color(0.36, 0.35, 0.29), false)
	_building("Tank Farm", Vector3(365, 0, 70), Vector3(88, 25, 60), Color(0.39, 0.35, 0.27), false)
	_building("Emergency Shelter", Vector3(690, 0, 520), Vector3(52, 28, 42), Color(0.41, 0.39, 0.32), false)
	_building("Water Tower", Vector3(-500, 0, 275), Vector3(18, 80, 18), Color(0.45, 0.43, 0.36), false)

func _create_city_core() -> void:
	var city_script: Script = load("res://world/scripts/urban_city_builder.gd")
	var city := Node3D.new()
	city.name = "AbandonedCityCore"
	city.set_script(city_script)
	add_child(city)

func _create_abandoned_set_dressing() -> void:
	_wrecked_vehicle(Vector3(-375, 0, 185), Color(0.32, 0.29, 0.23), -0.28)
	_wrecked_vehicle(Vector3(-170, 0, 315), Color(0.27, 0.31, 0.31), 0.65)
	_wrecked_vehicle(Vector3(-520, 0, 290), Color(0.39, 0.25, 0.18), -0.9)
	_wrecked_vehicle(Vector3(70, 0, 190), Color(0.29, 0.32, 0.27), 0.12)
	_wrecked_vehicle(Vector3(455, 0, 280), Color(0.34, 0.29, 0.22), -0.4)
	_rubble(Vector3(-315, 0, 305), 24, 28.0)
	_rubble(Vector3(-120, 0, 315), 17, 22.0)
	_rubble(Vector3(555, 0, 185), 28, 48.0)
	_rubble(Vector3(640, 0, 440), 18, 38.0)
	_rusted_barrels(Vector3(410, 0, 190), 9)

func _wrecked_vehicle(vehicle_position: Vector3, color: Color, yaw: float) -> void:
	var vehicle := StaticBody3D.new()
	vehicle.name = "AbandonedVehicle"
	vehicle.add_to_group("world_obstacles")
	vehicle.add_to_group("world_vehicles")
	vehicle.position = vehicle_position
	vehicle.rotation.y = yaw
	var collision := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = Vector3(28.0, 15.0, 22.0)
	collision.shape = hull
	collision.position.y = 10.0
	vehicle.add_child(collision)
	add_child(vehicle)

	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(28.0, 9.0, 14.0)
	body.mesh = body_mesh
	body.position = Vector3(0.0, 7.0, 0.0)
	body.rotation_degrees.z = -4.0
	body.material_override = _material(color.darkened(0.12), 0.95)
	vehicle.add_child(body)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(13.0, 7.0, 11.0)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(-1.0, 14.0, 0.0)
	cabin.material_override = _material(Color(0.13, 0.16, 0.15), 0.98)
	vehicle.add_child(cabin)

	for wheel_x in [-9.5, 9.5]:
		for wheel_z in [-7.0, 7.0]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 3.5
			wheel_mesh.bottom_radius = 3.5
			wheel_mesh.height = 2.5
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(wheel_x, 3.6, wheel_z)
			wheel.rotation.z = PI * 0.5
			wheel.material_override = _material(Color(0.10, 0.10, 0.09), 1.0)
			vehicle.add_child(wheel)

	var broken_window := MeshInstance3D.new()
	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(0.7, 4.0, 7.0)
	broken_window.mesh = glass_mesh
	broken_window.position = Vector3(6.0, 14.0, -0.5)
	broken_window.material_override = _material(Color(0.07, 0.09, 0.08), 0.9)
	vehicle.add_child(broken_window)

func _rubble(center: Vector3, count: int, radius: float) -> void:
	for i in range(count):
		var piece := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(rng.randf_range(4.0, 15.0), rng.randf_range(2.0, 8.0), rng.randf_range(4.0, 13.0))
		piece.mesh = mesh
		piece.position = center + Vector3(rng.randf_range(-radius, radius), mesh.size.y * 0.5, rng.randf_range(-radius, radius))
		piece.rotation = Vector3(rng.randf_range(-0.16, 0.16), rng.randf_range(0.0, TAU), rng.randf_range(-0.16, 0.16))
		var stone := Color(0.32, 0.32, 0.28).lerp(Color(0.40, 0.30, 0.22), rng.randf())
		piece.material_override = _material(stone, 1.0)
		piece.name = "BrokenMasonry"
		add_child(piece)

func _rusted_barrels(center: Vector3, count: int) -> void:
	for i in range(count):
		var barrel := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 3.0
		mesh.bottom_radius = 3.4
		mesh.height = 9.0
		barrel.mesh = mesh
		barrel.position = center + Vector3(rng.randf_range(-35.0, 35.0), 4.5, rng.randf_range(-30.0, 30.0))
		barrel.rotation.z = rng.randf_range(-0.3, 0.3)
		barrel.material_override = _material(Color(0.39, 0.22, 0.13), 0.95)
		barrel.name = "RustyChemicalDrum"
		add_child(barrel)

func _create_vegetation() -> void:
	for i in range(300):
		var x := rng.randf_range(-850.0, -350.0)
		var z := rng.randf_range(-560.0, -100.0)
		if Vector2(x + 585.0, z + 330.0).length() > 92.0:
			_tree(Vector3(x, 0, z), rng.randf_range(0.8, 1.35), rng.randf() < 0.72)
	for i in range(85):
		var x := rng.randf_range(-830.0, 120.0)
		var z := rng.randf_range(70.0, 670.0)
		if not _inside_town(x, z):
			_tree(Vector3(x, 0, z), rng.randf_range(0.55, 1.0), rng.randf() < 0.38)
	for i in range(40):
		var x := rng.randf_range(440.0, 810.0)
		var z := rng.randf_range(345.0, 630.0)
		_tree(Vector3(x, 0, z), rng.randf_range(0.65, 1.1), false, true)
	_create_forest_floor()

func _inside_town(x: float, z: float) -> bool:
	return x > -430.0 and x < 5.0 and z > -20.0 and z < 340.0

func _create_camera() -> void:
	var camera := CameraRig.new()
	camera.name = "TopDownCamera"
	camera.top_level = true
	camera.min_distance = 48.0
	camera.max_distance = 360.0
	# Keep the survivor readable while leaving enough space to scan the street ahead.
	camera.distance = 120.0
	camera.zoom_speed = 18.0
	camera.follow_angle_degrees = 24.0
	camera.follow_smoothing = 8.0
	camera.follow_target = get_node("PlayerSurvivor")
	add_child(camera)

func _create_player() -> void:
	var player_script: Script = load("res://world/scripts/player_survivor.gd")
	var player := CharacterBody3D.new()
	player.set_script(player_script)
	player.top_level = true
	player.scale = Vector3.ONE * 0.8
	player.position = player.get("respawn_position")
	survival_component = Node.new()
	survival_component.name = "SurvivalComponent"
	survival_component.set_script(SURVIVAL_SCRIPT)
	player.add_child(survival_component)
	_create_hud()
	survival_component.connect("stat_changed", _on_stat_changed)
	survival_component.connect("critical_state_changed", _on_critical_state_changed)
	player.connect("died", _on_player_died)
	player.connect("respawned_from_death", _on_player_respawned)
	add_child(player)

func _create_procedural_extension() -> void:
	var generator_script: Script = load("res://world/scripts/procedural_world.gd")
	var generator := Node3D.new()
	generator.name = "InfiniteWorldStreamer"
	generator.set_script(generator_script)
	generator.top_level = true
	generator.set("chunk_size", 780.0)
	generator.set("authored_area_half_extents", Vector2(2340.0, 2340.0))
	generator.set("player", get_node("PlayerSurvivor"))
	add_child(generator)

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TestControlsHUD"
	var meters := _hud_panel(Vector2(18, -205), Vector2(360, -20), Vector2(342, 185))
	layer.add_child(meters)
	var meter_box := VBoxContainer.new()
	meter_box.add_theme_constant_override("separation", 7)
	meters.add_child(meter_box)
	var title := Label.new()
	title.text = "FIELD STATUS  /  COUNTY ROAD"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.80, 0.82, 0.68))
	meter_box.add_child(title)
	_add_meter(meter_box, &"health", "HEALTH", Color(0.73, 0.28, 0.22))
	_add_meter(meter_box, &"stamina", "STAMINA", Color(0.74, 0.72, 0.39))
	_add_meter(meter_box, &"hunger", "HUNGER", Color(0.66, 0.61, 0.37))
	_add_meter(meter_box, &"thirst", "THIRST", Color(0.38, 0.63, 0.68))

	var hotbar := _hud_panel(Vector2(-220, -86), Vector2(220, -18), Vector2(0, 0.5))
	hotbar.name = "Hotbar"
	hotbar.anchor_left = 0.5
	hotbar.anchor_right = 0.5
	hotbar.offset_left = -220
	hotbar.offset_right = 220
	hotbar.offset_top = -86
	hotbar.offset_bottom = -18
	layer.add_child(hotbar)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	hotbar.add_child(slots)
	for item in ["1  /  HATCHET", "2  /  WRAP", "3  /  EMPTY", "4  /  EMPTY", "5  /  EMPTY"]:
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(78, 54)
		slot.add_theme_stylebox_override("panel", _hud_style(Color(0.09, 0.11, 0.10, 0.92), Color(0.50, 0.48, 0.36, 0.82)))
		var slot_label := Label.new()
		slot_label.text = item
		slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot_label.add_theme_font_size_override("font_size", 11)
		slot_label.add_theme_color_override("font_color", Color(0.82, 0.81, 0.70))
		slot.add_child(slot_label)
		slots.add_child(slot)

	var controls := Label.new()
	controls.text = "WASD MOVE  ·  SHIFT SPRINT  ·  SPACE JUMP  ·  Q/E ROTATE  ·  WHEEL ZOOM  ·  F ENTER/EXIT  ·  R RESPAWN"
	controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	controls.offset_left = -650
	controls.offset_top = 20
	controls.offset_right = -20
	controls.offset_bottom = 46
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.add_theme_font_size_override("font_size", 12)
	controls.add_theme_color_override("font_color", Color(0.82, 0.83, 0.76))
	layer.add_child(controls)
	death_overlay = _create_death_overlay()
	layer.add_child(death_overlay)
	add_child(layer)
	for stat_name in [&"health", &"stamina", &"hunger", &"thirst"]:
		_on_stat_changed(stat_name, float(survival_component.call("get_value", stat_name)), float(survival_component.call("get_maximum", stat_name)))
	if bool(survival_component.get("is_dead")):
		_on_player_died()

func _hud_panel(offset: Vector2, bottom_right: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = offset.x
	panel.offset_top = offset.y
	panel.offset_right = bottom_right.x
	panel.offset_bottom = bottom_right.y
	panel.custom_minimum_size = size
	panel.add_theme_stylebox_override("panel", _hud_style(Color(0.055, 0.07, 0.065, 0.88), Color(0.38, 0.42, 0.35, 0.82)))
	return panel

func _hud_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _add_meter(parent: VBoxContainer, stat_name: StringName, title: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 66
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.75, 0.76, 0.70))
	row.add_child(label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(175, 13)
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _hud_style(Color(0.15, 0.16, 0.14), Color(0.25, 0.26, 0.23)))
	bar.add_theme_stylebox_override("fill", _hud_style(color, color.lightened(0.15)))
	row.add_child(bar)
	var value_label := Label.new()
	value_label.custom_minimum_size.x = 52
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 10)
	value_label.add_theme_color_override("font_color", Color(0.86, 0.86, 0.79))
	row.add_child(value_label)
	parent.add_child(row)
	stat_widgets[stat_name] = {"bar": bar, "value_label": value_label, "color": color}

func _on_stat_changed(stat_name: StringName, current: float, maximum: float) -> void:
	if not stat_widgets.has(stat_name):
		return
	var widget: Dictionary = stat_widgets[stat_name]
	var bar: ProgressBar = widget["bar"]
	var value_label: Label = widget["value_label"]
	var fraction := 0.0 if maximum <= 0.0 else clampf(current / maximum, 0.0, 1.0)
	bar.value = fraction * 100.0
	value_label.text = "%d / %d" % [roundi(current), roundi(maximum)]

func _on_critical_state_changed(stat_name: StringName, is_critical: bool) -> void:
	_update_stat_style(stat_name, is_critical)

func _update_stat_style(stat_name: StringName, is_critical: bool) -> void:
	if not stat_widgets.has(stat_name):
		return
	var widget: Dictionary = stat_widgets[stat_name]
	var bar: ProgressBar = widget["bar"]
	var value_label: Label = widget["value_label"]
	var base_color: Color = widget["color"]
	var fill_color := Color(0.86, 0.22, 0.15) if is_critical else base_color
	bar.add_theme_stylebox_override("fill", _hud_style(fill_color, fill_color.lightened(0.18)))
	value_label.add_theme_color_override("font_color", fill_color.lightened(0.25) if is_critical else Color(0.86, 0.86, 0.79))

func _create_death_overlay() -> ColorRect:
	var overlay := ColorRect.new()
	overlay.name = "DeathOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.015, 0.02, 0.018, 0.82)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340.0, 160.0)
	panel.add_theme_stylebox_override("panel", _hud_style(Color(0.07, 0.08, 0.07, 0.98), Color(0.48, 0.31, 0.23)))
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)
	var title := Label.new()
	title.text = "SURVIVOR LOST"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.84, 0.38, 0.28))
	content.add_child(title)
	var message := Label.new()
	message.text = "The wasteland claimed another life."
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_color_override("font_color", Color(0.82, 0.82, 0.75))
	content.add_child(message)
	var button := Button.new()
	button.text = "RESPAWN AT COUNTY ROAD"
	button.pressed.connect(_on_respawn_pressed)
	content.add_child(button)
	return overlay

func _on_player_died() -> void:
	if is_instance_valid(death_overlay):
		death_overlay.visible = true

func _on_respawn_pressed() -> void:
	var player := get_node_or_null("PlayerSurvivor")
	if player != null:
		player.call("respawn_after_death")
	if is_instance_valid(death_overlay):
		death_overlay.visible = false

func _on_player_respawned() -> void:
	if is_instance_valid(death_overlay):
		death_overlay.visible = false

func _create_forest_floor() -> void:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.05
	blade.bottom_radius = 0.52
	blade.height = 4.8
	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color(0.35, 0.43, 0.25)
	grass_material.vertex_color_use_as_albedo = true
	grass_material.roughness = 1.0
	blade.material = grass_material

	var grass := MultiMesh.new()
	grass.transform_format = MultiMesh.TRANSFORM_3D
	grass.use_colors = true
	grass.mesh = blade
	grass.instance_count = 2200
	for i in range(grass.instance_count):
		var x := rng.randf_range(-820.0, -350.0)
		var z := rng.randf_range(-555.0, -105.0)
		var height_scale := rng.randf_range(0.55, 1.45)
		var instance_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * height_scale)
		grass.set_instance_transform(i, Transform3D(instance_basis, Vector3(x, 2.3 * height_scale, z)))
		grass.set_instance_color(i, Color(rng.randf_range(0.68, 1.18), rng.randf_range(0.72, 1.14), rng.randf_range(0.62, 0.96)))
	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.name = "ForestGrass"
	grass_instance.multimesh = grass
	add_child(grass_instance)

	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 1.0
	shrub_mesh.height = 2.0
	var shrub_material := _material(Color(0.20, 0.32, 0.19), 1.0)
	shrub_mesh.material = shrub_material
	var shrubs := MultiMesh.new()
	shrubs.transform_format = MultiMesh.TRANSFORM_3D
	shrubs.instance_count = 250
	shrubs.mesh = shrub_mesh
	for i in range(shrubs.instance_count):
		var x := rng.randf_range(-825.0, -355.0)
		var z := rng.randf_range(-560.0, -105.0)
		var spread := rng.randf_range(3.5, 8.0)
		var instance_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(spread, rng.randf_range(1.2, 2.6), spread))
		shrubs.set_instance_transform(i, Transform3D(instance_basis, Vector3(x, 3.0, z)))
	var shrub_instance := MultiMeshInstance3D.new()
	shrub_instance.name = "ForestUnderstory"
	shrub_instance.multimesh = shrubs
	add_child(shrub_instance)

func _building(label: String, building_position: Vector3, size: Vector3, color: Color, accessible: bool) -> void:
	var parent := Node3D.new()
	parent.name = label.replace(" ", "")
	parent.position = building_position
	add_child(parent)

	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(size.x, size.y, size.z)
	body.mesh = body_mesh
	body.position.y = size.y * 0.5
	body.material_override = _material(color, 0.86)
	parent.add_child(body)

	var roof := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(size.x * 1.08, maxf(3.0, size.y * 0.12), size.z * 1.08)
	roof.mesh = roof_mesh
	roof.position.y = size.y + maxf(3.0, size.y * 0.06)
	roof.material_override = _material(color.darkened(0.22), 0.9)
	parent.add_child(roof)

	if accessible:
		_building_details(parent, size, color)
	var building_body := StaticBody3D.new()
	building_body.name = "BuildingCollision"
	building_body.add_to_group("world_obstacles")
	var building_shape := CollisionShape3D.new()
	var building_box := BoxShape3D.new()
	building_box.size = size
	building_shape.shape = building_box
	building_shape.position.y = size.y * 0.5
	building_body.add_child(building_shape)
	parent.add_child(building_body)

func _building_details(parent: Node3D, size: Vector3, color: Color) -> void:
	# Open door gaps and floor markers make selected buildings readable as interior blockouts.
	var door := MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(minf(10.0, size.x * 0.2), size.y * 0.48, 2.0)
	door.mesh = door_mesh
	door.position = Vector3(0, size.y * 0.24, size.z * 0.5 + 1.0)
	door.material_override = _material(Color(0.12, 0.13, 0.12), 1.0)
	parent.add_child(door)

	var floor_marker := MeshInstance3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(size.x * 0.82, 0.6, size.z * 0.80)
	floor_marker.mesh = floor_mesh
	floor_marker.position.y = 0.5
	floor_marker.material_override = _material(color.lightened(0.25), 0.95)
	parent.add_child(floor_marker)

func _bridge(bridge_position: Vector3, label: String) -> void:
	var bridge := _box("Bridge", Vector3(56, 5, 94), bridge_position + Vector3(0, 2, 0), Color(0.37, 0.35, 0.30))
	bridge.rotation_degrees.y = -20.0

func _start_marker(marker_position: Vector3) -> void:
	var marker := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 13.0
	mesh.bottom_radius = 13.0
	mesh.height = 8.0
	marker.mesh = mesh
	marker.position = marker_position + Vector3(0, 5, 0)
	marker.material_override = _material(Color(0.78, 0.68, 0.32), 0.6)
	add_child(marker)
	_label("START", marker_position + Vector3(0, 27, -25), 19, Color(1.0, 0.90, 0.55))

func _tree(tree_position: Vector3, scale: float, pine: bool, dead: bool = false) -> void:
	var tree := Node3D.new()
	tree.position = tree_position
	tree.scale = Vector3.ONE * scale
	add_child(tree)

	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 2.6
	trunk_mesh.bottom_radius = 4.2
	trunk_mesh.height = 28.0
	trunk.mesh = trunk_mesh
	trunk.position.y = 14.0
	trunk.material_override = _material(Color(0.26, 0.20, 0.15), 1.0)
	tree.add_child(trunk)

	if pine:
		for layer in range(3):
			var crown := MeshInstance3D.new()
			var crown_mesh := CylinderMesh.new()
			crown_mesh.top_radius = 0.0
			crown_mesh.bottom_radius = 17.0 - layer * 2.5
			crown_mesh.height = 35.0
			crown.mesh = crown_mesh
			crown.position.y = 30.0 + layer * 17.0
			crown.material_override = _material(Color(0.22, 0.30, 0.22) if not dead else Color(0.31, 0.28, 0.23), 1.0)
			tree.add_child(crown)
	else:
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 22.0
		crown_mesh.height = 42.0
		crown.mesh = crown_mesh
		crown.position.y = 43.0
		crown.material_override = _material(Color(0.26, 0.37, 0.23) if not dead else Color(0.35, 0.29, 0.22), 1.0)
		tree.add_child(crown)

func _box(label: String, size: Vector3, box_position: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = box_position
	instance.material_override = _material(color, 0.96)
	add_child(instance)
	return instance

func _ribbon(label: String, points: Array[Vector3], width: float, color: Color) -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(points.size()):
		var tangent: Vector3
		if i == 0:
			tangent = points[1] - points[0]
		elif i == points.size() - 1:
			tangent = points[i] - points[i - 1]
		else:
			tangent = points[i + 1] - points[i - 1]
		var side := Vector3(-tangent.z, 0.0, tangent.x).normalized() * width * 0.5
		vertices.append(points[i] + side + Vector3(0, 0.25, 0))
		vertices.append(points[i] - side + Vector3(0, 0.25, 0))
		if i < points.size() - 1:
			var base := i * 2
			indices.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var path := MeshInstance3D.new()
	path.name = label
	path.mesh = mesh
	path.material_override = _material(color, 1.0)
	add_child(path)

func _label(text: String, label_position: Vector3, size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.35
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = color
	label.position = label_position
	add_child(label)

func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), str(roughness)]
	if materials.has(key):
		return materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	materials[key] = material
	return material

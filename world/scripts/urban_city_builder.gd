extends Node3D

## Builds the authored city core. Coordinates are local to the scaled world builder.
## City windows and reclaiming vegetation are batched to limit mobile draw calls.

var city_materials: Dictionary = {}
var window_transforms: Array[Transform3D] = []
var tree_transforms: Array[Transform3D] = []
var tree_colors: Array[Color] = []
var ivy_transforms: Array[Transform3D] = []
var sample_box_batches: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 49127
	_build_roads()
	_build_downtown()
	_build_residential()
	_build_commercial()
	_build_hospital()
	_build_industrial()
	_build_public_infrastructure()
	_build_abandoned_traffic()
	_build_city_vegetation()
	_flush_batched_details()

func _build_roads() -> void:
	# A connected street grid links the west residential blocks to downtown and the east industry.
	for z in [-70.0, 55.0, 180.0, 305.0, 430.0]:
		_road(Vector3(-250.0, 0.0, z), Vector3(700.0, 0.0, z), 16.0, z == 55.0)
	for x in [-470.0, -340.0, -205.0, -70.0, 65.0, 200.0]:
		_road(Vector3(x, 0.0, -120.0), Vector3(x, 0.0, 500.0), 14.0, x == -70.0)
	# Tie the northern city avenue into the existing county road / research route.
	var research_connector := _road(Vector3(-122.0, 0.0, -120.0), Vector3(-70.0, 0.0, -120.0), 14.0, true)
	research_connector.name = "CountyToResearchConnector"
	# A wider bypass curves around the city toward the established industrial and exclusion regions.
	_road(Vector3(65.0, 0.0, 430.0), Vector3(250.0, 0.0, 470.0), 20.0, true)
	_road(Vector3(200.0, 0.0, 470.0), Vector3(410.0, 0.0, 390.0), 20.0, true)
	_road(Vector3(410.0, 0.0, 390.0), Vector3(520.0, 0.0, 240.0), 20.0, true)
	# Sidewalk islands, crossings, and damaged lane markings at key junctions.
	for center in [Vector3(-205.0, 0.0, 55.0), Vector3(-70.0, 0.0, 180.0), Vector3(65.0, 0.0, 305.0)]:
		_box("DamagedCrosswalk", Vector3(14.0, 0.12, 28.0), center + Vector3(0.0, 0.46, 0.0), Color(0.59, 0.57, 0.48))

func _road(start: Vector3, finish: Vector3, width: float, arterial: bool) -> MeshInstance3D:
	var road := MeshInstance3D.new()
	road.name = "CityArterial" if arterial else "CityStreet"
	var direction := finish - start
	var length := Vector2(direction.x, direction.z).length()
	var asphalt := BoxMesh.new()
	asphalt.size = Vector3(width, 0.5, length)
	road.mesh = asphalt
	road.position = (start + finish) * 0.5 + Vector3(0.0, 0.15, 0.0)
	road.rotation.y = -atan2(direction.x, direction.z)
	road.material_override = _material(Color(0.19, 0.20, 0.19) if arterial else Color(0.23, 0.23, 0.21), 0.98)
	add_child(road)
	_attach_static_box_collision(road, "RoadSurfaceCollision", asphalt.size, "city_road_surfaces")
	for side in [-1.0, 1.0]:
		var sidewalk := MeshInstance3D.new()
		var walk_mesh := BoxMesh.new()
		walk_mesh.size = Vector3(3.0, 0.7, length)
		sidewalk.mesh = walk_mesh
		sidewalk.position = road.position + Vector3(side * (width * 0.5 + 1.7), 0.0, 0.0).rotated(Vector3.UP, road.rotation.y)
		sidewalk.rotation.y = road.rotation.y
		sidewalk.material_override = _material(Color(0.39, 0.38, 0.33), 0.95)
		add_child(sidewalk)
		_attach_static_box_collision(sidewalk, "SidewalkSurfaceCollision", walk_mesh.size, "city_sidewalk_surfaces")
	if arterial:
		var centerline := MeshInstance3D.new()
		var line_mesh := BoxMesh.new()
		line_mesh.size = Vector3(0.65, 0.08, length * 0.78)
		centerline.mesh = line_mesh
		centerline.position = road.position + Vector3(0.0, 0.3, 0.0)
		centerline.rotation.y = road.rotation.y
		centerline.material_override = _material(Color(0.61, 0.51, 0.28), 1.0)
		add_child(centerline)
	return road

func _attach_static_box_collision(parent: Node3D, label: String, size: Vector3, group_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.add_to_group(group_name)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return body

func _build_downtown() -> void:
	var towers: Array[Dictionary] = [
		{"name":"Civic Office Tower", "at":Vector3(-140, 0, -12), "size":Vector3(72, 112, 58), "color":Color(0.34,0.36,0.35), "floors":8},
		{"name":"Collapsed Finance Tower", "at":Vector3(-12, 0, -15), "size":Vector3(78, 82, 62), "color":Color(0.31,0.32,0.30), "floors":6},
		{"name":"Central Apartments", "at":Vector3(118, 0, 15), "size":Vector3(64, 94, 55), "color":Color(0.39,0.37,0.32), "floors":7},
		{"name":"Old City Hotel", "at":Vector3(-148, 0, 114), "size":Vector3(72, 72, 55), "color":Color(0.40,0.34,0.29), "floors":5},
		{"name":"Overgrown Office Block", "at":Vector3(-4, 0, 114), "size":Vector3(82, 65, 58), "color":Color(0.32,0.36,0.34), "floors":5, "ivy":true},
		{"name":"Parking Structure", "at":Vector3(125, 0, 128), "size":Vector3(74, 38, 66), "color":Color(0.35,0.34,0.30), "floors":3}
	]
	for spec in towers:
		_building(spec)
	_add_rooftop_unit(Vector3(-140, 112, -12), Vector3(23, 11, 18), Color(0.23,0.25,0.24))
	_add_rooftop_unit(Vector3(118, 94, 15), Vector3(18, 9, 15), Color(0.26,0.27,0.25))
	_build_church(Vector3(-278, 0, 34))

func _build_residential() -> void:
	var homes: Array[Dictionary] = [
		{"name":"Maple Street House", "at":Vector3(-416,0,105), "size":Vector3(42,20,34), "color":Color(0.46,0.39,0.31), "floors":2, "interior":true},
		{"name":"Corner Family Home", "at":Vector3(-380,0,245), "size":Vector3(48,23,38), "color":Color(0.43,0.43,0.37), "floors":2, "ivy":true, "interior":true},
		{"name":"Riverside Duplex", "at":Vector3(-286,0,245), "size":Vector3(53,27,39), "color":Color(0.39,0.40,0.36), "floors":2},
		{"name":"Damaged Apartment House", "at":Vector3(-410,0,380), "size":Vector3(60,42,46), "color":Color(0.36,0.38,0.36), "floors":3, "ivy":true},
		{"name":"North Block Apartments", "at":Vector3(-280,0,380), "size":Vector3(68,48,48), "color":Color(0.40,0.36,0.31), "floors":4},
		{"name":"Garden District Home", "at":Vector3(-150,0,380), "size":Vector3(46,23,35), "color":Color(0.48,0.42,0.33), "floors":2, "interior":true}
	]
	for spec in homes:
		_building(spec)
		_add_garage(spec["at"] + Vector3(-35.0, 0.0, 4.0))
	# A single residential block is the quality sample for the next environment pass.
	_build_residential_quality_sample(Vector3(-380.0, 0.0, 245.0), Vector3(48.0, 23.0, 38.0))
	for yard in [Vector3(-445,0,150), Vector3(-360,0,185), Vector3(-322,0,300), Vector3(-195,0,360)]:
		_add_fence(yard, Vector2(52,38))
	_build_school(Vector3(-150, 0, 250))

func _build_residential_quality_sample(at: Vector3, house_size: Vector3) -> void:
	var sample := Node3D.new()
	sample.name = "ResidentialQualitySample"
	sample.add_to_group("environment_quality_samples")
	add_child(sample)
	# Weathered concrete plinth and a simple covered entry give the house readable depth.
	_add_sample_box(sample, "FoundationPlinth", Vector3(house_size.x + 2.0, 1.8, house_size.z + 2.0), at + Vector3(0.0, 0.9, 0.0), Color(0.30, 0.30, 0.27))
	_add_sample_box(sample, "FrontPorchDeck", Vector3(17.0, 1.1, 8.0), at + Vector3(0.0, 1.2, -house_size.z * 0.5 - 4.0), Color(0.34, 0.30, 0.24))
	_add_sample_box(sample, "PorchCanopy", Vector3(20.0, 1.1, 7.5), at + Vector3(0.0, 7.8, -house_size.z * 0.5 - 3.7), Color(0.25, 0.25, 0.22))
	var porch_collision := StaticBody3D.new()
	porch_collision.name = "ResidentialSamplePorchCollision"
	var porch_shape := CollisionShape3D.new()
	var porch_box := BoxShape3D.new()
	porch_box.size = Vector3(17.0, 1.1, 8.0)
	porch_shape.shape = porch_box
	porch_shape.position = at + Vector3(0.0, 1.2, -house_size.z * 0.5 - 4.0)
	porch_collision.add_child(porch_shape)
	var porch_ramp := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(10.0, 0.6, 8.0)
	porch_ramp.shape = ramp_box
	porch_ramp.position = at + Vector3(0.0, 1.075, -house_size.z * 0.5 - 8.0)
	porch_ramp.rotation.x = atan2(1.35, 8.0)
	porch_collision.add_child(porch_ramp)
	sample.add_child(porch_collision)
	for x_offset in [-8.0, 8.0]:
		_add_sample_box(sample, "PorchSupport", Vector3(0.8, 7.0, 0.8), at + Vector3(x_offset, 4.1, -house_size.z * 0.5 - 6.5), Color(0.32, 0.29, 0.23))
	for step_index in range(2):
		_add_sample_box(sample, "WornFrontStep", Vector3(10.0 - float(step_index) * 2.0, 0.7, 2.0), at + Vector3(0.0, 0.45 + float(step_index) * 0.7, -house_size.z * 0.5 - 8.0 + float(step_index) * 1.7), Color(0.38, 0.36, 0.31))
	# Sills and boarded panes layer onto the existing broken-window batch.
	for x_offset in [-15.0, 15.0]:
		_add_sample_box(sample, "CrackedWindowSill", Vector3(10.0, 0.8, 1.1), at + Vector3(x_offset, 7.2, -house_size.z * 0.5 - 0.6), Color(0.31, 0.30, 0.26))
		_add_sample_box(sample, "WeatheredWindowShutter", Vector3(1.4, 7.0, 0.8), at + Vector3(x_offset - 5.3, 10.4, -house_size.z * 0.5 - 0.7), Color(0.25, 0.24, 0.20))
	# A short broken fence and a tipped bin imply an abandoned domestic space.
	for index in range(5):
		var post_x := at.x + 21.0 + float(index) * 4.2
		_add_sample_box(sample, "BrokenFencePost", Vector3(0.9, 3.6 if index != 2 else 1.8, 0.9), Vector3(post_x, 1.8 if index != 2 else 0.9, at.z + 14.0), Color(0.27, 0.24, 0.19))
	_add_sample_car(sample, Vector3(-370.0, 0.0, 280.0), Color(0.31, 0.30, 0.25))
	_add_sample_tree(sample, Vector3(-447.0, 0.0, 267.0), 1.0)
	_add_sample_tree(sample, Vector3(-347.0, 0.0, 272.0), 0.82)
	_add_sample_road_wear(sample)
	sample.set_meta("road_crack_mark_count", 3)
	_flush_sample_box_batches()

func _add_sample_box(parent: Node3D, label: String, size: Vector3, at: Vector3, color: Color, rotation: Vector3 = Vector3.ZERO) -> void:
	var parent_id := parent.get_instance_id()
	if not sample_box_batches.has(parent_id):
		sample_box_batches[parent_id] = {"parent": parent, "transforms": [], "colors": []}
	var batch: Dictionary = sample_box_batches[parent_id]
	var transforms: Array = batch["transforms"]
	var colors: Array = batch["colors"]
	transforms.append(Transform3D(Basis.from_euler(rotation).scaled(size), at))
	colors.append(color)
	batch["transforms"] = transforms
	batch["colors"] = colors
	sample_box_batches[parent_id] = batch

func _flush_sample_box_batches() -> void:
	for batch_value in sample_box_batches.values():
		var batch: Dictionary = batch_value
		var parent := batch["parent"] as Node3D
		var transforms: Array = batch["transforms"]
		var colors: Array = batch["colors"]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		var unit_box := BoxMesh.new()
		unit_box.size = Vector3.ONE
		multi.mesh = unit_box
		multi.instance_count = transforms.size()
		for index in range(transforms.size()):
			multi.set_instance_transform(index, transforms[index])
			multi.set_instance_color(index, colors[index])
		var details := MultiMeshInstance3D.new()
		details.name = "ProceduralDetailBatch"
		details.multimesh = multi
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.96
		details.material_override = material
		parent.add_child(details)
	sample_box_batches.clear()

func _add_sample_car(parent: Node3D, at: Vector3, body_color: Color) -> void:
	var car := VehicleBody3D.new()
	car.set_script(load("res://world/scripts/driveable_pickup.gd"))
	car.name = "AbandonedSamplePickup"
	car.add_to_group("world_obstacles")
	car.add_to_group("world_vehicles")
	car.add_to_group("drivable_vehicles")
	car.position = at
	car.rotation.y = PI * 0.5
	car.mass = 1800.0
	var hull := CollisionShape3D.new()
	var hull_shape := BoxShape3D.new()
	hull_shape.size = Vector3(31.0, 12.0, 15.0)
	hull.shape = hull_shape
	hull.position.y = 6.0
	car.add_child(hull)
	_add_sample_box(car, "RustyPickupBody", Vector3(31.0, 6.0, 14.0), Vector3(0.0, 4.0, 0.0), body_color, Vector3(0.0, 0.0, -0.025))
	_add_sample_box(car, "CabinRoof", Vector3(15.0, 1.2, 12.0), Vector3(-1.0, 13.6, 0.0), body_color.darkened(0.18))
	_add_sample_box(car, "WindshieldFrame", Vector3(1.1, 6.0, 12.0), Vector3(-8.2, 10.0, 0.0), Color(0.16, 0.19, 0.18))
	_add_sample_box(car, "RearCabinFrame", Vector3(1.0, 6.0, 12.0), Vector3(6.2, 10.0, 0.0), Color(0.16, 0.19, 0.18))
	_add_sample_box(car, "CabinGlass", Vector3(11.5, 4.3, 0.35), Vector3(-1.0, 10.6, -6.0), Color(0.20, 0.27, 0.27))
	_add_sample_box(car, "CabinGlass", Vector3(11.5, 4.3, 0.35), Vector3(-1.0, 10.6, 6.0), Color(0.20, 0.27, 0.27))
	_add_sample_box(car, "Dashboard", Vector3(3.0, 2.2, 10.5), Vector3(-7.0, 7.8, 0.0), Color(0.15, 0.16, 0.14))
	_add_sample_box(car, "DriverSeat", Vector3(4.0, 5.0, 4.5), Vector3(-1.5, 8.2, -3.4), Color(0.18, 0.16, 0.13))
	_add_sample_box(car, "PassengerSeat", Vector3(4.0, 5.0, 4.5), Vector3(-1.5, 8.2, 3.4), Color(0.18, 0.16, 0.13))
	_add_sample_box(car, "SteeringColumn", Vector3(2.7, 1.1, 0.8), Vector3(-4.0, 9.0, -3.2), Color(0.10, 0.11, 0.10))
	_add_sample_box(car, "PickupBed", Vector3(10.0, 1.0, 11.0), Vector3(9.0, 7.5, 0.0), Color(0.20, 0.20, 0.17))
	_add_sample_box(car, "FrontBumper", Vector3(1.3, 1.3, 15.5), Vector3(-16.0, 2.4, 0.0), Color(0.23, 0.23, 0.21))
	_add_sample_box(car, "RearBumper", Vector3(1.2, 1.2, 15.5), Vector3(16.0, 2.4, 0.0), Color(0.23, 0.23, 0.21))
	for side in [-1.0, 1.0]:
		for axle_x in [-10.5, 10.5]:
			var wheel := VehicleWheel3D.new()
			wheel.name = "PickupWheel"
			wheel.position = Vector3(side * 6.6, 3.0, axle_x)
			wheel.wheel_radius = 3.0
			wheel.wheel_rest_length = 1.4
			wheel.suspension_travel = 1.2
			wheel.suspension_stiffness = 24.0
			wheel.damping_compression = 3.0
			wheel.damping_relaxation = 4.0
			wheel.wheel_friction_slip = 2.8
			wheel.use_as_traction = axle_x > 0.0
			wheel.use_as_steering = axle_x < 0.0
			car.add_child(wheel)
			var tire := MeshInstance3D.new()
			var tire_mesh := CylinderMesh.new()
			tire_mesh.top_radius = 3.0
			tire_mesh.bottom_radius = 3.0
			tire_mesh.height = 1.8
			tire.mesh = tire_mesh
			tire.position = Vector3(axle_x, 3.0, side * 7.0)
			tire.rotation.x = PI * 0.5
			tire.material_override = _material(Color(0.08, 0.09, 0.085), 1.0)
			car.add_child(tire)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 1.0
			hub_mesh.bottom_radius = 1.0
			hub_mesh.height = 2.0
			hub.mesh = hub_mesh
			hub.rotation.x = PI * 0.5
			hub.position = Vector3(axle_x, 3.0, side * 7.9)
			hub.material_override = _material(Color(0.34, 0.32, 0.27), 0.8)
			car.add_child(hub)
	_add_sample_box(car, "BrokenTailgate", Vector3(1.0, 6.0, 12.0), Vector3(16.0, 7.0, 0.0), Color(0.24, 0.23, 0.19))
	var interaction_area := Area3D.new()
	interaction_area.name = "VehicleInteractionArea"
	interaction_area.position.y = 7.0
	var interaction_shape := CollisionShape3D.new()
	var interaction_box := BoxShape3D.new()
	interaction_box.size = Vector3(42.0, 18.0, 28.0)
	interaction_shape.shape = interaction_box
	interaction_area.add_child(interaction_shape)
	car.add_child(interaction_area)
	parent.add_child(car)

func _add_sample_tree(parent: Node3D, at: Vector3, tree_scale: float) -> void:
	var tree := StaticBody3D.new()
	tree.name = "OvergrownStreetTree"
	tree.add_to_group("environment_sample_trees")
	tree.position = at
	tree.scale = Vector3.ONE * tree_scale
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 1.4
	trunk_mesh.bottom_radius = 2.4
	trunk_mesh.height = 18.0
	trunk.mesh = trunk_mesh
	trunk.position.y = 9.0
	trunk.material_override = _material(Color(0.25, 0.20, 0.15), 1.0)
	tree.add_child(trunk)
	var trunk_hit := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 2.3
	trunk_shape.height = 18.0
	trunk_hit.shape = trunk_shape
	trunk_hit.position.y = 9.0
	tree.add_child(trunk_hit)
	for branch_index in range(3):
		var branch := MeshInstance3D.new()
		var branch_mesh := CylinderMesh.new()
		branch_mesh.top_radius = 0.45
		branch_mesh.bottom_radius = 0.8
		branch_mesh.height = 13.0
		branch.mesh = branch_mesh
		branch.position = Vector3(float(branch_index - 1) * 3.0, 14.0 + float(branch_index % 2) * 3.0, float((branch_index % 2) * 3 - 1))
		branch.rotation.z = deg_to_rad(-25.0 + float(branch_index) * 15.0)
		branch.rotation.x = deg_to_rad(18.0 * float(branch_index - 1))
		branch.material_override = trunk.material_override
		tree.add_child(branch)
	for crown_index in range(5):
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 8.0 if crown_index == 0 else 6.2
		crown_mesh.height = crown_mesh.radius * 1.8
		crown.mesh = crown_mesh
		var angle := float(crown_index) * TAU / 5.0
		crown.position = Vector3(cos(angle) * (2.0 if crown_index else 0.0), 23.0 + float(crown_index % 2) * 4.0, sin(angle) * (2.0 if crown_index else 0.0))
		crown.material_override = _material(Color(0.18 + 0.025 * float(crown_index), 0.27 + 0.025 * float(crown_index), 0.17), 1.0)
		tree.add_child(crown)
	parent.add_child(tree)

func _add_sample_road_wear(parent: Node3D) -> void:
	# Flat marks stay flush to the asphalt so the player cannot snag on decorative cracks.
	for crack in [
		[Vector3(-447.0, 0.42, 301.0), Vector3(12.0, 0.08, 0.45), -0.28],
		[Vector3(-421.0, 0.42, 307.0), Vector3(9.0, 0.08, 0.4), 0.36],
		[Vector3(-394.0, 0.42, 299.0), Vector3(14.0, 0.08, 0.5), -0.12]
	]:
		_add_sample_box(parent, "AsphaltCrack", crack[1], crack[0], Color(0.10, 0.11, 0.105), Vector3(0.0, float(crack[2]), 0.0))
	for patch_index in range(3):
		_add_sample_box(parent, "AsphaltRepair", Vector3(5.0 + float(patch_index), 0.07, 3.5), Vector3(-458.0 + float(patch_index) * 18.0, 0.43, 312.0), Color(0.16, 0.17, 0.16))

func _build_commercial() -> void:
	var shops: Array[Dictionary] = [
		{"name":"County Supermarket", "at":Vector3(-284,0,-84), "size":Vector3(92,31,64), "color":Color(0.43,0.39,0.32), "floors":2, "sign":Color(0.52,0.25,0.17), "interior_type":"market"},
		{"name":"Corner Pharmacy", "at":Vector3(-418,0,-85), "size":Vector3(56,24,42), "color":Color(0.46,0.44,0.38), "floors":2, "sign":Color(0.40,0.48,0.42)},
		{"name":"Old Diner", "at":Vector3(-145,0,-88), "size":Vector3(56,22,40), "color":Color(0.46,0.35,0.27), "floors":1, "sign":Color(0.53,0.31,0.20)},
		{"name":"City Market Arcade", "at":Vector3(-414,0,-5), "size":Vector3(78,29,44), "color":Color(0.39,0.40,0.37), "floors":2, "ivy":true},
		{"name":"Bus Depot", "at":Vector3(120,0,-84), "size":Vector3(82,30,52), "color":Color(0.38,0.38,0.34), "floors":2}
	]
	for spec in shops:
		_building(spec)
	_add_sign(Vector3(-284, 29, -50), Vector3(58, 10, 1.4), Color(0.47,0.23,0.14), "MARKET")
	_add_sign(Vector3(-418, 22, -63), Vector3(30, 7, 1.4), Color(0.35,0.46,0.40), "PHARMACY")
	_add_shopping_cart(Vector3(-348,0,-45))
	_add_parking_lot(Vector3(140,0,-156), Vector2(170,92))

func _build_hospital() -> void:
	_building({"name":"St. Brigid Regional Hospital", "at":Vector3(-2,0,245), "size":Vector3(112,68,76), "color":Color(0.48,0.47,0.41), "floors":5, "ivy":true, "sign":Color(0.55,0.19,0.16)})
	_building({"name":"Hospital Outpatient Wing", "at":Vector3(84,0,202), "size":Vector3(58,30,44), "color":Color(0.47,0.46,0.40), "floors":2, "interior_type":"hospital"})
	_building({"name":"Medical Records Annex", "at":Vector3(82,0,294), "size":Vector3(48,25,36), "color":Color(0.39,0.42,0.40), "floors":2})
	_add_sign(Vector3(-2, 62, 206), Vector3(42, 9, 1.5), Color(0.55,0.19,0.16), "HOSPITAL")
	_add_parking_lot(Vector3(-5,0,338), Vector2(164,68))
	_vehicle(Vector3(-48,0,300), "Ambulance", Color(0.68,0.63,0.48), -0.12)
	_vehicle(Vector3(22,0,304), "Ambulance", Color(0.55,0.52,0.43), 0.35)

func _build_industrial() -> void:
	for spec in [
		{"name":"East Works Assembly Hall", "at":Vector3(294,0,170), "size":Vector3(104,42,78), "color":Color(0.34,0.35,0.32), "floors":2},
		{"name":"Freight Warehouse", "at":Vector3(432,0,220), "size":Vector3(96,37,68), "color":Color(0.39,0.36,0.30), "floors":2},
		{"name":"Loading Bay Warehouse", "at":Vector3(304,0,324), "size":Vector3(82,32,58), "color":Color(0.36,0.38,0.35), "floors":2},
		{"name":"City Power Substation", "at":Vector3(432,0,345), "size":Vector3(62,29,46), "color":Color(0.35,0.35,0.31), "floors":1}
	]:
		_building(spec)
	for point in [Vector3(384,0,126),Vector3(452,0,126)]:
		_add_fuel_tank(point, 19.0, 28.0)
	for i in range(7):
		_add_container(Vector3(340.0 + float(i % 4) * 31.0, 0.0, 400.0 + float(i / 4) * 24.0), Color(0.31,0.33,0.29) if i % 2 == 0 else Color(0.40,0.28,0.20))
	_vehicle(Vector3(324,0,250), "DeliveryTruck", Color(0.39,0.32,0.23), 1.12)

func _build_public_infrastructure() -> void:
	_building({"name":"Central Fire Station", "at":Vector3(-520,0,30), "size":Vector3(66,29,45), "color":Color(0.40,0.37,0.32), "floors":2, "sign":Color(0.50,0.22,0.16)})
	_building({"name":"Police Annex", "at":Vector3(194,0,30), "size":Vector3(58,30,42), "color":Color(0.32,0.36,0.37), "floors":2})
	_add_sign(Vector3(-520, 26, 53), Vector3(35, 6, 1.2), Color(0.50,0.22,0.16), "FIRE / RESCUE")
	_add_water_tower(Vector3(244,0,345))
	_add_communications_mast(Vector3(-530,0,420))
	_build_civic_green()

func _build_civic_green() -> void:
	# Preserve a legible open block between the residential streets and industrial bypass.
	var park := MeshInstance3D.new()
	park.name = "CivicGreenSpace"
	var ground := BoxMesh.new()
	ground.size = Vector3(76.0, 0.35, 70.0)
	park.mesh = ground
	park.position = Vector3(130.0, 0.0, 365.0)
	park.material_override = _material(Color(0.20, 0.31, 0.20), 1.0)
	add_child(park)
	for path_spec in [
		[Vector3(130.0, 0.22, 330.0), Vector3(130.0, 0.22, 400.0)],
		[Vector3(92.0, 0.22, 365.0), Vector3(168.0, 0.22, 365.0)]
	]:
		var path := MeshInstance3D.new()
		path.name = "CivicGreenWalk"
		var paving := BoxMesh.new()
		var start: Vector3 = path_spec[0]
		var finish: Vector3 = path_spec[1]
		paving.size = Vector3(3.0, 0.15, Vector2(start.x - finish.x, start.z - finish.z).length())
		path.mesh = paving
		path.position = (start + finish) * 0.5
		path.rotation.y = -atan2(finish.x - start.x, finish.z - start.z)
		path.material_override = _material(Color(0.43, 0.42, 0.35), 1.0)
		add_child(path)

func _build_abandoned_traffic() -> void:
	for data in [
		[Vector3(-330,0,55), Color(0.33,0.30,0.24), 0.10, "Car"],
		[Vector3(-96,0,55), Color(0.28,0.32,0.31), -0.28, "Pickup"],
		[Vector3(-205,0,183), Color(0.38,0.28,0.21), 0.95, "Bus"],
		[Vector3(-352,0,-20), Color(0.33,0.35,0.33), -1.10, "Car"],
		[Vector3(64,0,180), Color(0.31,0.34,0.30), 0.42, "PoliceCar"],
		[Vector3(190,0,278), Color(0.36,0.31,0.25), -0.55, "DeliveryTruck"],
		[Vector3(-165,0,430), Color(0.34,0.31,0.25), 1.45, "Car"]
	]:
		_vehicle(data[0], data[3], data[1], data[2])
	for point in [Vector3(-70,0,58),Vector3(-205,0,184),Vector3(65,0,306)]:
		_add_traffic_signal(point)
	_add_rubble(Vector3(-70,0,60), 12)
	_add_rubble(Vector3(65,0,305), 16)

func _building(spec: Dictionary) -> void:
	var at: Vector3 = spec["at"]
	var size: Vector3 = spec["size"]
	var color: Color = spec["color"]
	var height := size.y
	var structure := StaticBody3D.new()
	structure.name = str(spec["name"]).replace(" ", "") + "Collision"
	structure.add_to_group("city_buildings")
	structure.add_to_group("world_obstacles")
	structure.set_meta("landmark_name", spec["name"])
	structure.position = at
	var interior_type := str(spec.get("interior_type", "house" if bool(spec.get("interior", false)) else ""))
	if interior_type == "house":
		_build_house_interior(structure, at, size, color)
	elif interior_type != "":
		_build_public_interior(structure, at, size, color, interior_type)
	else:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(size.x, height, size.z)
		shape.shape = box
		shape.position.y = height * 0.5
		structure.add_child(shape)
	add_child(structure)
	if interior_type == "":
		var shell := MeshInstance3D.new()
		var shell_mesh := BoxMesh.new()
		shell_mesh.size = size
		shell.mesh = shell_mesh
		shell.position = at + Vector3(0.0, height * 0.5, 0.0)
		shell.material_override = _material(color, 0.94)
		add_child(shell)
	var roof := MeshInstance3D.new()
	roof.name = "BuildingRoof"
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(size.x + 2.0, 2.0, size.z + 2.0)
	roof.mesh = roof_mesh
	roof.position = at + Vector3(0.0, height + 1.0, 0.0)
	roof.material_override = _material(color.darkened(0.25), 0.99)
	add_child(roof)
	if interior_type == "":
		_add_door(at + Vector3(0.0, minf(height * 0.20, 8.0), -size.z * 0.5 - 0.55), maxf(3.0, size.y * 0.24))
	else:
		_add_house_entry_frame(at, size, color)
	_add_facade_windows(at, size, int(spec.get("floors", maxi(1, floori(height / 13.0)))))
	if spec.has("sign"):
		_add_sign(at + Vector3(0.0, height * 0.82, -size.z * 0.5 - 1.1), Vector3(minf(size.x * 0.7, 46.0), 6.0, 1.4), spec["sign"], "")
	if bool(spec.get("ivy", false)):
		for i in range(5):
			var x := at.x + rng.randf_range(-size.x * 0.42, size.x * 0.42)
			var y := rng.randf_range(5.0, height * 0.82)
			ivy_transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.3, rng.randf_range(3.0, 8.0), 0.55)), at + Vector3(x, y, -size.z * 0.5 - 1.0)))
	_add_roof_damage(at, size, height)
	_add_rubble(at + Vector3(size.x * 0.58, 0.0, size.z * 0.42), 4 if height < 45.0 else 8)

func _build_house_interior(structure: StaticBody3D, at: Vector3, size: Vector3, color: Color) -> void:
	# Maple Street House is a one-story exploration sample with a real doorway and room-scale collision.
	_add_local_structure_box(structure, "HouseInteriorFloor", Vector3(size.x - 2.0, 0.8, size.z - 2.0), Vector3(0.0, 0.4, 0.0), Color(0.28, 0.26, 0.22), true)
	var wall_thickness := 1.2
	var wall_height := size.y
	var front_z := -size.z * 0.5
	var door_width := 8.0
	var side_width := (size.x - door_width) * 0.5
	_add_local_structure_box(structure, "HouseFrontWallLeft", Vector3(side_width, wall_height, wall_thickness), Vector3(-(door_width + side_width) * 0.5, wall_height * 0.5, front_z), color.darkened(0.12), true)
	_add_local_structure_box(structure, "HouseFrontWallRight", Vector3(side_width, wall_height, wall_thickness), Vector3((door_width + side_width) * 0.5, wall_height * 0.5, front_z), color.darkened(0.12), true)
	_add_local_structure_box(structure, "HouseBackWall", Vector3(size.x, wall_height, wall_thickness), Vector3(0.0, wall_height * 0.5, size.z * 0.5), color.darkened(0.12), true)
	_add_local_structure_box(structure, "HouseLeftWall", Vector3(wall_thickness, wall_height, size.z), Vector3(-size.x * 0.5, wall_height * 0.5, 0.0), color.darkened(0.08), true)
	_add_local_structure_box(structure, "HouseRightWall", Vector3(wall_thickness, wall_height, size.z), Vector3(size.x * 0.5, wall_height * 0.5, 0.0), color.darkened(0.08), true)
	# A low partition separates the sleeping area while leaving a broad walk-through.
	_add_local_structure_box(structure, "BedroomPartitionNorth", Vector3(1.0, 11.0, 8.0), Vector3(4.5, 5.5, 12.0), color.darkened(0.20), true)
	_add_local_structure_box(structure, "BedroomPartitionSouth", Vector3(1.0, 11.0, 6.0), Vector3(4.5, 5.5, -12.0), color.darkened(0.20), true)
	_add_furniture(structure, "LivingRoomSofa", Vector3(13.0, 5.0, 5.0), Vector3(-12.0, 2.9, -8.0), Color(0.30, 0.23, 0.18))
	_add_furniture(structure, "SofaBack", Vector3(13.0, 4.0, 1.2), Vector3(-12.0, 6.8, -10.0), Color(0.25, 0.19, 0.15))
	_add_furniture(structure, "CoffeeTable", Vector3(8.0, 2.0, 5.0), Vector3(-11.0, 1.8, -1.0), Color(0.27, 0.20, 0.14))
	_add_furniture(structure, "MediaConsole", Vector3(10.0, 4.0, 2.0), Vector3(-12.0, 2.8, 8.0), Color(0.19, 0.18, 0.15))
	_add_furniture(structure, "Television", Vector3(7.0, 4.0, 0.7), Vector3(-12.0, 7.0, 7.0), Color(0.07, 0.09, 0.09), false)
	_add_furniture(structure, "DiningTable", Vector3(9.0, 2.2, 6.0), Vector3(1.0, 2.0, -1.0), Color(0.30, 0.23, 0.16))
	for chair_offset in [Vector3(-5.5, 0.0, 0.0), Vector3(5.5, 0.0, 0.0), Vector3(0.0, 0.0, -4.5), Vector3(0.0, 0.0, 4.5)]:
		_add_furniture(structure, "DiningChair", Vector3(2.5, 3.5, 2.5), Vector3(1.0, 1.75, -1.0) + chair_offset, Color(0.24, 0.20, 0.15))
	_add_furniture(structure, "KitchenCounter", Vector3(11.0, 4.0, 3.0), Vector3(-10.0, 2.8, 12.0), Color(0.32, 0.29, 0.23))
	_add_furniture(structure, "KitchenCupboards", Vector3(11.0, 5.0, 2.5), Vector3(-10.0, 8.0, 14.0), Color(0.36, 0.32, 0.25))
	_add_furniture(structure, "AbandonedRefrigerator", Vector3(4.0, 8.0, 4.0), Vector3(-17.0, 4.4, 12.0), Color(0.36, 0.38, 0.34))
	_add_furniture(structure, "BedroomBedFrame", Vector3(12.0, 2.0, 8.0), Vector3(12.0, 1.5, 9.0), Color(0.25, 0.20, 0.15))
	_add_furniture(structure, "BedroomMattress", Vector3(11.0, 2.0, 7.0), Vector3(12.0, 3.5, 9.0), Color(0.47, 0.43, 0.35))
	_add_furniture(structure, "BedroomDresser", Vector3(5.0, 6.0, 3.0), Vector3(17.0, 3.8, -8.0), Color(0.29, 0.23, 0.17))
	_add_furniture(structure, "BathroomVanity", Vector3(5.0, 4.0, 3.0), Vector3(14.0, 2.8, -14.0), Color(0.38, 0.38, 0.33))
	_add_furniture(structure, "BathroomToilet", Vector3(3.0, 3.5, 4.0), Vector3(18.0, 2.5, -14.0), Color(0.54, 0.52, 0.45))
	structure.set_meta("interior_floor_area", size.x * size.z)
	_register_roof_fade_area(at, size)

func _build_public_interior(structure: StaticBody3D, at: Vector3, size: Vector3, color: Color, interior_type: String) -> void:
	_add_local_structure_box(structure, "PublicInteriorFloor", Vector3(size.x - 2.0, 0.8, size.z - 2.0), Vector3(0.0, 0.4, 0.0), Color(0.29, 0.28, 0.24), true)
	var wall_height := size.y
	var door_width := 10.0
	var segment_width := (size.x - door_width) * 0.5
	var front_z := -size.z * 0.5
	_add_local_structure_box(structure, "InteriorFrontWallLeft", Vector3(segment_width, wall_height, 1.2), Vector3(-(door_width + segment_width) * 0.5, wall_height * 0.5, front_z), color.darkened(0.12), true)
	_add_local_structure_box(structure, "InteriorFrontWallRight", Vector3(segment_width, wall_height, 1.2), Vector3((door_width + segment_width) * 0.5, wall_height * 0.5, front_z), color.darkened(0.12), true)
	_add_local_structure_box(structure, "InteriorRearWall", Vector3(size.x, wall_height, 1.2), Vector3(0.0, wall_height * 0.5, size.z * 0.5), color.darkened(0.12), true)
	_add_local_structure_box(structure, "InteriorLeftWall", Vector3(1.2, wall_height, size.z), Vector3(-size.x * 0.5, wall_height * 0.5, 0.0), color.darkened(0.08), true)
	_add_local_structure_box(structure, "InteriorRightWall", Vector3(1.2, wall_height, size.z), Vector3(size.x * 0.5, wall_height * 0.5, 0.0), color.darkened(0.08), true)
	if interior_type == "market":
		for row in range(3):
			var shelf_z := -8.0 + float(row) * 13.0
			for column in range(4):
				var shelf_x := -30.0 + float(column) * 18.0
				_add_furniture(structure, "RustedMarketAisleShelf", Vector3(12.0, 9.0, 3.0), Vector3(shelf_x, 4.9, shelf_z), Color(0.29, 0.28, 0.23))
		_add_furniture(structure, "CheckoutCounter", Vector3(12.0, 4.0, 4.0), Vector3(-32.0, 2.9, 23.0), Color(0.24, 0.20, 0.15))
		_add_furniture(structure, "ColdStorageCabinet", Vector3(7.0, 9.0, 8.0), Vector3(37.0, 5.4, 20.0), Color(0.34, 0.36, 0.33))
	else:
		for index in range(4):
			var bed_x := -18.0 + float(index % 2) * 34.0
			var bed_z := -9.0 + float(index / 2) * 18.0
			_add_furniture(structure, "AbandonedClinicBed", Vector3(12.0, 2.0, 5.0), Vector3(bed_x, 2.6, bed_z), Color(0.48, 0.45, 0.37))
			_add_furniture(structure, "ClinicBedFrame", Vector3(12.0, 1.0, 5.5), Vector3(bed_x, 1.1, bed_z), Color(0.27, 0.29, 0.27))
		_add_furniture(structure, "ClinicReceptionDesk", Vector3(18.0, 5.0, 5.0), Vector3(0.0, 3.4, -15.0), Color(0.27, 0.26, 0.22))
	_add_house_entry_frame(at, size, color)
	structure.set_meta("interior_floor_area", size.x * size.z)
	_register_roof_fade_area(at, size)

func _register_roof_fade_area(at: Vector3, size: Vector3) -> void:
	var roof_fade_area := Area3D.new()
	roof_fade_area.name = "InteriorRoofFadeArea"
	roof_fade_area.add_to_group("interior_roof_fade_areas")
	roof_fade_area.position = at
	var area_shape := CollisionShape3D.new()
	var area_box := BoxShape3D.new()
	area_box.size = Vector3(size.x - 2.0, size.y + 2.0, size.z - 2.0)
	area_shape.shape = area_box
	area_shape.position.y = size.y * 0.5
	roof_fade_area.add_child(area_shape)
	add_child(roof_fade_area)
	roof_fade_area.body_entered.connect(_on_house_entered.bind(at, size))
	roof_fade_area.body_exited.connect(_on_house_exited.bind(at, size))

func _add_local_structure_box(parent: StaticBody3D, label: String, box_size: Vector3, at: Vector3, color: Color, collidable: bool) -> void:
	var visual := MeshInstance3D.new()
	visual.name = label
	var mesh := BoxMesh.new()
	mesh.size = box_size
	visual.mesh = mesh
	visual.position = at
	visual.material_override = _material(color, 0.98)
	parent.add_child(visual)
	if collidable:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box_size
		collision.shape = shape
		collision.position = at
		parent.add_child(collision)

func _add_furniture(parent: StaticBody3D, label: String, box_size: Vector3, at: Vector3, color: Color, collidable: bool = true) -> void:
	_add_local_structure_box(parent, label, box_size, at, color, collidable)

func _add_house_entry_frame(at: Vector3, size: Vector3, color: Color) -> void:
	var door_z := at.z - size.z * 0.5 - 0.12
	_box("HouseDoorJambLeft", Vector3(1.0, 9.0, 1.0), Vector3(at.x - 4.0, 4.5, door_z), color.darkened(0.35))
	_box("HouseDoorJambRight", Vector3(1.0, 9.0, 1.0), Vector3(at.x + 4.0, 4.5, door_z), color.darkened(0.35))
	_box("HouseDoorLintel", Vector3(9.0, 1.0, 1.0), Vector3(at.x, 9.0, door_z), color.darkened(0.35))

func _on_house_entered(body: Node3D, at: Vector3, size: Vector3) -> void:
	if body.is_in_group("player"):
		_set_house_roof_visible(at, size, false)

func _on_house_exited(body: Node3D, at: Vector3, size: Vector3) -> void:
	if body.is_in_group("player"):
		_set_house_roof_visible(at, size, true)

func _set_house_roof_visible(at: Vector3, size: Vector3, visible_state: bool) -> void:
	for roof in get_children():
		if roof is MeshInstance3D and roof.position.distance_to(at + Vector3(0.0, size.y + 1.0, 0.0)) < 0.1:
			roof.visible = visible_state

func _add_facade_windows(at: Vector3, size: Vector3, floors: int) -> void:
	var columns := clampi(floori(size.x / 13.0), 2, 8)
	var rows := clampi(floors, 1, 8)
	for face in [-1.0, 1.0]:
		for row in range(rows):
			for column in range(columns):
				var x: float = at.x - size.x * 0.39 + float(column) * (size.x * 0.78 / maxf(float(columns - 1), 1.0))
				var y: float = 5.0 + float(row) * maxf((size.y - 10.0) / float(maxi(rows, 1)), 7.0)
				var z: float = at.z + float(face) * (size.z * 0.5 + 0.38)
				window_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
		for row in range(rows):
			for column in range(clampi(floori(size.z / 13.0), 2, 6)):
				var z: float = at.z - size.z * 0.32 + float(column) * (size.z * 0.64 / maxf(float(clampi(floori(size.z / 13.0), 2, 6) - 1), 1.0))
				var y: float = 5.0 + float(row) * maxf((size.y - 10.0) / float(maxi(rows, 1)), 7.0)
				var x: float = at.x + float(face) * (size.x * 0.5 + 0.38)
				window_transforms.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, y, z)))

func _add_roof_damage(at: Vector3, size: Vector3, height: float) -> void:
	var debris_count := 3 if height < 40.0 else 5
	for i in range(debris_count):
		var piece := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(rng.randf_range(5.0, 12.0), rng.randf_range(1.0, 3.0), rng.randf_range(4.0, 9.0))
		piece.mesh = mesh
		piece.position = at + Vector3(rng.randf_range(-size.x * 0.4, size.x * 0.4), height + 2.2, rng.randf_range(-size.z * 0.4, size.z * 0.4))
		piece.rotation.y = rng.randf_range(0.0, TAU)
		piece.material_override = _material(Color(0.30,0.31,0.29), 1.0)
		add_child(piece)
	if height > 55.0 or rng.randf() < 0.28:
		var rooftop_tree := Transform3D(Basis.IDENTITY.scaled(Vector3(1.2, rng.randf_range(1.8, 3.1), 1.2)), at + Vector3(rng.randf_range(-size.x*0.35,size.x*0.35), height + 4.0, rng.randf_range(-size.z*0.35,size.z*0.35)))
		tree_transforms.append(rooftop_tree)
		tree_colors.append(Color(0.36,0.46,0.31))

func _flush_batched_details() -> void:
	_add_multimesh("BrokenWindows", _box_mesh(Vector3(7.0, 5.0, 0.7)), window_transforms, _material(Color(0.12,0.16,0.16), 0.72))
	_add_multimesh("ReclaimedIvy", _box_mesh(Vector3.ONE), ivy_transforms, _material(Color(0.19,0.32,0.20), 0.95))
	_add_multimesh("UrbanTrees", _tree_mesh(), tree_transforms, _material(Color(0.22,0.31,0.20), 0.96), tree_colors)

func _add_multimesh(label: String, mesh: Mesh, transforms: Array[Transform3D], material: Material, colors: Array[Color] = []) -> void:
	if transforms.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = not colors.is_empty()
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
		if not colors.is_empty():
			multi.set_instance_color(index, colors[index])
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multi
	instance.material_override = material
	add_child(instance)

func _build_church(at: Vector3) -> void:
	_building({"name":"Old St. Agnes Church", "at":at, "size":Vector3(58,39,82), "color":Color(0.46,0.43,0.37), "floors":3})
	_add_rooftop_unit(at + Vector3(0.0, 48.0, -8.0), Vector3(12.0, 46.0, 12.0), Color(0.42,0.39,0.34))
	var steeple := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 9.0
	cone.height = 20.0
	steeple.mesh = cone
	steeple.position = at + Vector3(0.0, 80.0, -8.0)
	steeple.material_override = _material(Color(0.31,0.28,0.24), 0.97)
	add_child(steeple)

func _build_school(at: Vector3) -> void:
	_building({"name":"Westside Public School", "at":at, "size":Vector3(88,32,55), "color":Color(0.45,0.40,0.34), "floors":2, "ivy":true})
	_add_playground(at + Vector3(-58.0,0.0,15.0))

func _add_door(at: Vector3, height: float) -> void:
	_box("BuildingEntrance", Vector3(7.0,height,1.1), at + Vector3(0.0,height*0.5,0.0), Color(0.12,0.14,0.13))

func _add_sign(at: Vector3, size: Vector3, color: Color, text: String) -> void:
	_box("WeatheredLandmarkSign", size, at, color)
	if text.is_empty():
		return
	var label := Label3D.new()
	label.name = "LandmarkSignText"
	label.text = text
	label.font_size = 30
	label.pixel_size = 0.075
	label.position = at + Vector3(0.0, 0.4, -size.z * 0.5 - 0.45)
	label.modulate = Color(0.88, 0.84, 0.69)
	add_child(label)

func _add_rooftop_unit(at: Vector3, size: Vector3, color: Color) -> void:
	_box("RooftopMechanicalUnit", size, at + Vector3(0.0,size.y*0.5,0.0), color)

func _add_garage(at: Vector3) -> void:
	var garage := StaticBody3D.new()
	garage.name = "ResidentialGarage"
	garage.add_to_group("world_obstacles")
	garage.position = at
	var mesh := BoxMesh.new()
	mesh.size = Vector3(23,12,22)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = 6.0
	visual.material_override = _material(Color(0.40,0.37,0.31), 0.98)
	garage.add_child(visual)
	var shape := CollisionShape3D.new()
	var collision := BoxShape3D.new()
	collision.size = mesh.size
	shape.shape = collision
	shape.position.y = 6.0
	garage.add_child(shape)
	add_child(garage)

func _add_fence(center: Vector3, size: Vector2) -> void:
	var fence_mesh := BoxMesh.new()
	fence_mesh.size = Vector3(size.x, 3.2, 0.8)
	var fence := MeshInstance3D.new()
	fence.mesh = fence_mesh
	fence.position = center + Vector3(0.0,1.6,size.y*0.5)
	fence.material_override = _material(Color(0.31,0.29,0.24), 1.0)
	add_child(fence)
	for side in [-1.0,1.0]:
		var end := MeshInstance3D.new()
		var end_mesh := BoxMesh.new()
		end_mesh.size = Vector3(0.8,3.2,size.y)
		end.mesh = end_mesh
		end.position = center + Vector3(side*size.x*0.5,1.6,0.0)
		end.material_override = fence.material_override
		add_child(end)
	var fence_collision := StaticBody3D.new()
	fence_collision.name = "ResidentialFenceCollision"
	fence_collision.add_to_group("city_fences")
	fence_collision.add_to_group("world_obstacles")
	fence_collision.position = center
	_add_local_box_collision(fence_collision, Vector3(size.x, 3.2, 0.8), Vector3(0.0, 1.6, size.y * 0.5))
	for side in [-1.0, 1.0]:
		_add_local_box_collision(fence_collision, Vector3(0.8, 3.2, size.y), Vector3(side * size.x * 0.5, 1.6, 0.0))
	add_child(fence_collision)

func _add_local_box_collision(parent: Node3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	parent.add_child(shape)
	return shape

func _add_parking_lot(at: Vector3, size: Vector2) -> void:
	var asphalt := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x,0.35,size.y)
	asphalt.mesh = mesh
	asphalt.position = at + Vector3(0.0,0.18,0.0)
	asphalt.material_override = _material(Color(0.22,0.23,0.22), 1.0)
	add_child(asphalt)
	for row in range(2):
		for stall in range(5):
			var mark := MeshInstance3D.new()
			var stripe := BoxMesh.new()
			stripe.size = Vector3(0.55,0.1,9.0)
			mark.mesh = stripe
			mark.position = at + Vector3(-size.x*0.38 + float(stall)*size.x*0.18,0.42,-size.y*0.3 + float(row)*size.y*0.58)
			mark.material_override = _material(Color(0.53,0.50,0.41), 1.0)
			add_child(mark)

func _vehicle(at: Vector3, kind: String, color: Color, yaw: float) -> void:
	var dimensions := Vector3(37.0,10.0,17.0)
	if kind == "Bus": dimensions = Vector3(64.0,16.0,20.0)
	elif kind == "DeliveryTruck": dimensions = Vector3(48.0,16.0,19.0)
	elif kind == "Ambulance": dimensions = Vector3(39.0,13.0,17.0)
	elif kind == "Pickup": dimensions = Vector3(39.0,11.0,18.0)
	var vehicle := StaticBody3D.new()
	vehicle.name = "Abandoned" + kind
	vehicle.add_to_group("world_obstacles")
	vehicle.add_to_group("world_vehicles")
	vehicle.position = at
	vehicle.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var collision := BoxShape3D.new()
	collision.size = Vector3(dimensions.x, dimensions.y + 5.0, dimensions.z)
	shape.shape = collision
	shape.position.y = (dimensions.y + 5.0) * 0.5
	vehicle.add_child(shape)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = dimensions
	body.mesh = body_mesh
	body.position.y = dimensions.y * 0.5
	body.material_override = _material(color.darkened(0.16), 0.96)
	vehicle.add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(dimensions.x*0.42,dimensions.y*0.52,dimensions.z*0.82)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(-dimensions.x*0.06,dimensions.y*1.24,0.0)
	cabin.material_override = _material(Color(0.11,0.14,0.14), 0.88)
	vehicle.add_child(cabin)
	add_child(vehicle)

func _add_container(at: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "RustedShippingContainer"
	body.add_to_group("world_obstacles")
	body.position = at
	var mesh := BoxMesh.new()
	mesh.size = Vector3(27.0,12.0,9.0)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = 6.0
	visual.material_override = _material(color, 0.98)
	body.add_child(visual)
	var shape := CollisionShape3D.new()
	var collision := BoxShape3D.new()
	collision.size = mesh.size
	shape.shape = collision
	shape.position.y = 6.0
	body.add_child(shape)
	add_child(body)

func _add_fuel_tank(at: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.name = "IndustrialFuelTank"
	body.add_to_group("world_obstacles")
	body.position = at
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position.y = height*0.5
	visual.material_override = _material(Color(0.39,0.36,0.29),0.99)
	body.add_child(visual)
	var shape := CollisionShape3D.new()
	var collision := CylinderShape3D.new()
	collision.radius = radius
	collision.height = height
	shape.shape = collision
	shape.position.y = height*0.5
	body.add_child(shape)
	add_child(body)

func _add_water_tower(at: Vector3) -> void:
	var tower := Node3D.new()
	tower.name = "WaterTower"
	tower.position = at
	var legs := _material(Color(0.27,0.29,0.28),0.95)
	for x in [-10.0,10.0]:
		for z in [-10.0,10.0]:
			var leg := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.9
			mesh.bottom_radius = 1.5
			mesh.height = 40.0
			leg.mesh = mesh
			leg.position = Vector3(x,20.0,z)
			leg.material_override = legs
			tower.add_child(leg)
	var tank := MeshInstance3D.new()
	var tank_mesh := SphereMesh.new()
	tank_mesh.radius = 17.0
	tank_mesh.height = 22.0
	tank.mesh = tank_mesh
	tank.position.y = 48.0
	tank.material_override = _material(Color(0.39,0.38,0.32),0.98)
	tower.add_child(tank)
	add_child(tower)

func _add_communications_mast(at: Vector3) -> void:
	var mast := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.7
	mesh.bottom_radius = 2.0
	mesh.height = 86.0
	mast.mesh = mesh
	mast.position = at + Vector3(0.0,43.0,0.0)
	mast.material_override = _material(Color(0.27,0.29,0.27),0.92)
	add_child(mast)
	for y in [18.0,38.0,58.0]:
		var dish := MeshInstance3D.new()
		var dish_mesh := SphereMesh.new()
		dish_mesh.radius = 7.0
		dish_mesh.height = 3.0
		dish.mesh = dish_mesh
		dish.position = at + Vector3(0.0,y,0.0)
		dish.material_override = mast.material_override
		add_child(dish)

func _add_traffic_signal(at: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.5
	mesh.bottom_radius = 0.8
	mesh.height = 15.0
	pole.mesh = mesh
	pole.position = at + Vector3(7.0,7.5,7.0)
	pole.material_override = _material(Color(0.26,0.27,0.25),0.9)
	add_child(pole)
	var head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(2.5,6.0,2.5)
	head.mesh = head_mesh
	head.position = at + Vector3(7.0,14.0,7.0)
	head.material_override = _material(Color(0.12,0.14,0.13),0.8)
	add_child(head)

func _add_shopping_cart(at: Vector3) -> void:
	var cart := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(8.0,4.5,5.0)
	cart.mesh = mesh
	cart.position = at + Vector3(0.0,3.0,0.0)
	cart.rotation.y = -0.35
	cart.material_override = _material(Color(0.35,0.38,0.35),0.9)
	add_child(cart)

func _add_playground(at: Vector3) -> void:
	for x in [-12.0,12.0]:
		var post := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.8
		mesh.bottom_radius = 0.8
		mesh.height = 13.0
		post.mesh = mesh
		post.position = at + Vector3(x,6.5,0.0)
		post.material_override = _material(Color(0.37,0.24,0.15),0.96)
		add_child(post)
	var bar := MeshInstance3D.new()
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(27.0,1.5,1.5)
	bar.mesh = bar_mesh
	bar.position = at + Vector3(0.0,12.5,0.0)
	bar.material_override = _material(Color(0.39,0.27,0.18),0.95)
	add_child(bar)

func _add_rubble(at: Vector3, count: int) -> void:
	for index in range(count):
		var piece := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(rng.randf_range(3.0,10.0),rng.randf_range(1.0,4.0),rng.randf_range(3.0,8.0))
		piece.mesh = mesh
		piece.position = at + Vector3(rng.randf_range(-22.0,22.0),mesh.size.y*0.5,rng.randf_range(-22.0,22.0))
		piece.rotation.y = rng.randf_range(0.0,TAU)
		piece.material_override = _material(Color(0.35,0.34,0.30),1.0)
		add_child(piece)

func _build_city_vegetation() -> void:
	for point in [Vector3(-500,0,120),Vector3(-455,0,290),Vector3(-330,0,325),Vector3(-240,0,300),Vector3(-110,0,365),Vector3(35,0,385),Vector3(250,0,435),Vector3(505,0,365)]:
		for index in range(3):
			var offset := Vector3(rng.randf_range(-17.0,17.0),0.0,rng.randf_range(-17.0,17.0))
			var scale := rng.randf_range(0.75,1.25)
			tree_transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(scale,scale,scale)),point+offset+Vector3(0.0,14.0*scale,0.0)))
			tree_colors.append(Color(rng.randf_range(0.75,1.08),rng.randf_range(0.83,1.1),rng.randf_range(0.70,0.98)))

func _tree_mesh() -> Mesh:
	var tree := SphereMesh.new()
	tree.radius = 9.0
	tree.height = 24.0
	return tree

func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

func _box(label: String, size: Vector3, at: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _material(color, 0.97)
	add_child(instance)

func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var key := "%s_%0.2f" % [color.to_html(), roughness]
	if city_materials.has(key):
		return city_materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	city_materials[key] = material
	return material

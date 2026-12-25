extends Node3D

const CameraRig = preload("res://world/top_down_camera.gd")

var rng := RandomNumberGenerator.new()
var materials: Dictionary = {}

func _ready() -> void:
    rng.seed = 8132026
    _create_environment()
    _create_terrain()
    _create_regions()
    _create_roads_and_river()
    _create_landmarks()
    _create_vegetation()
    _create_player()
    _create_camera()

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
    env.environment = settings
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.name = "LateAfternoonSun"
    sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
    sun.light_color = Color(1.0, 0.85, 0.68)
    sun.light_energy = 1.15
    add_child(sun)

func _create_terrain() -> void:
    var ground := _box("BaseTerrain", Vector3(1700.0, 12.0, 1500.0), Vector3(0.0, -6.0, 0.0), Color(0.20, 0.29, 0.19))
    ground.name = "BaseTerrain"
    var ground_body := StaticBody3D.new()
    ground_body.name = "GroundCollision"
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(1700.0, 12.0, 1500.0)
    ground_shape.shape = ground_box
    ground_shape.position = Vector3(0.0, -6.0, 0.0)
    ground_body.add_child(ground_shape)
    add_child(ground_body)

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
    patch.material_override = _material(color, 0.92)
    _label(label.to_upper(), center + Vector3(0, 5.0, -size.y * 0.40), 34, Color(0.92, 0.91, 0.79))

func _create_roads_and_river() -> void:
    _ribbon("CountyRoad", [Vector3(-820, 0, 470), Vector3(-590, 0, 360), Vector3(-430, 0, 300), Vector3(-215, 0, 165), Vector3(-130, 0, -80), Vector3(-80, 0, -355)], 20.0, Color(0.29, 0.28, 0.24))
    _ribbon("EasternHighway", [Vector3(-215, 0, 165), Vector3(40, 0, 185), Vector3(250, 0, 150), Vector3(435, 0, 105), Vector3(540, 0, 320), Vector3(665, 0, 480)], 24.0, Color(0.27, 0.27, 0.25))
    _ribbon("ForestServiceRoad", [Vector3(-585, 0, -330), Vector3(-375, 0, -270), Vector3(-80, 0, -355), Vector3(150, 0, -420), Vector3(370, 0, -390)], 15.0, Color(0.32, 0.31, 0.25))
    _ribbon("RailSpur", [Vector3(-300, 0, 225), Vector3(5, 0, 275), Vector3(275, 0, 240), Vector3(435, 0, 105)], 8.0, Color(0.20, 0.21, 0.19))

    _ribbon("ContaminatedRiver", [Vector3(250, 0, -690), Vector3(285, 0, -440), Vector3(350, 0, -170), Vector3(420, 0, 50), Vector3(515, 0, 270), Vector3(625, 0, 580), Vector3(700, 0, 700)], 74.0, Color(0.20, 0.34, 0.32))
    _bridge(Vector3(355, 0, -155), "Northern Service Bridge")
    _bridge(Vector3(448, 0, 112), "Central Highway Bridge")
    _label("NORTH", Vector3(0, 8, -700), 30, Color(0.84, 0.87, 0.82))
    _label("SOUTH", Vector3(0, 8, 700), 30, Color(0.84, 0.87, 0.82))

func _create_landmarks() -> void:
    _building("Grocery Store", Vector3(-300, 0, 80), Vector3(82, 34, 60), Color(0.39, 0.34, 0.28), true)
    _building("Town Clinic", Vector3(-80, 0, 90), Vector3(66, 30, 52), Color(0.49, 0.45, 0.38), true)
    _building("Police Station", Vector3(-80, 0, 260), Vector3(72, 32, 55), Color(0.29, 0.34, 0.37), true)
    _building("Collapsed Apartments", Vector3(-315, 0, 270), Vector3(88, 50, 56), Color(0.34, 0.33, 0.29), false)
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

    _start_marker(Vector3(-430, 0, 220))

func _create_vegetation() -> void:
    for i in range(110):
        var x := rng.randf_range(-850.0, -350.0)
        var z := rng.randf_range(-560.0, -100.0)
        if Vector2(x + 585.0, z + 330.0).length() < 185.0:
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

func _inside_town(x: float, z: float) -> bool:
    return x > -430.0 and x < 5.0 and z > -20.0 and z < 340.0

func _create_camera() -> void:
    var camera := CameraRig.new()
    camera.name = "TopDownCamera"
    camera.position = Vector3(0, 900, 700)
    add_child(camera)
    camera.follow_target = get_node("PlayerSurvivor")

func _create_player() -> void:
    var player_script: Script = load("res://world/player_survivor.gd")
    var player := CharacterBody3D.new()
    player.set_script(player_script)
    player.position = Vector3(-430.0, 14.0, 220.0)
    add_child(player)
    _create_hud()

func _create_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "TestControlsHUD"
    var label := Label.new()
    label.text = "WILDBOUND  /  SURVIVOR TEST\nWASD move   Shift sprint   Q / E rotate   Mouse wheel zoom"
    label.position = Vector2(22.0, 18.0)
    label.add_theme_font_size_override("font_size", 18)
    label.add_theme_color_override("font_color", Color(0.91, 0.91, 0.82))
    label.add_theme_color_override("font_shadow_color", Color(0.05, 0.06, 0.05, 0.9))
    label.add_theme_constant_override("shadow_offset_x", 2)
    label.add_theme_constant_override("shadow_offset_y", 2)
    layer.add_child(label)
    add_child(layer)

func _building(label: String, position: Vector3, size: Vector3, color: Color, accessible: bool) -> void:
    var parent := Node3D.new()
    parent.name = label.replace(" ", "")
    parent.position = position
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
    var building_shape := CollisionShape3D.new()
    var building_box := BoxShape3D.new()
    building_box.size = size
    building_shape.shape = building_box
    building_shape.position.y = size.y * 0.5
    building_body.add_child(building_shape)
    parent.add_child(building_body)
    _label(label, position + Vector3(0, size.y + 16.0, size.z * 0.65), 17, Color(0.93, 0.91, 0.79))

func _building_details(parent: Node3D, size: Vector3, color: Color) -> void:
    # Open door gaps and floor markers make selected buildings readable as interior blockouts.
    var door := MeshInstance3D.new()
    var door_mesh := BoxMesh.new()
    door_mesh.size = Vector3(minf(10.0, size.x * 0.2), size.y * 0.48, 2.0)
    door.mesh = door_mesh
    door.position = Vector3(0, size.y * 0.24, size.z * 0.5 + 1.0)
    door.material_override = _material(Color(0.12, 0.13, 0.12), 1.0)
    parent.add_child(door)

    var floor := MeshInstance3D.new()
    var floor_mesh := BoxMesh.new()
    floor_mesh.size = Vector3(size.x * 0.82, 0.6, size.z * 0.80)
    floor.mesh = floor_mesh
    floor.position.y = 0.5
    floor.material_override = _material(color.lightened(0.25), 0.95)
    parent.add_child(floor)

func _bridge(position: Vector3, label: String) -> void:
    var bridge := _box("Bridge", Vector3(56, 5, 94), position + Vector3(0, 2, 0), Color(0.37, 0.35, 0.30))
    bridge.rotation_degrees.y = -20.0
    _label(label, position + Vector3(0, 15, 60), 16, Color(0.92, 0.87, 0.70))

func _start_marker(position: Vector3) -> void:
    var marker := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 13.0
    mesh.bottom_radius = 13.0
    mesh.height = 8.0
    marker.mesh = mesh
    marker.position = position + Vector3(0, 5, 0)
    marker.material_override = _material(Color(0.78, 0.68, 0.32), 0.6)
    add_child(marker)
    _label("START", position + Vector3(0, 27, -25), 19, Color(1.0, 0.90, 0.55))

func _tree(position: Vector3, scale: float, pine: bool, dead: bool = false) -> void:
    var tree := Node3D.new()
    tree.position = position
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

func _box(label: String, size: Vector3, position: Vector3, color: Color) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = position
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

func _label(text: String, position: Vector3, size: int, color: Color) -> void:
    var label := Label3D.new()
    label.text = text
    label.font_size = size
    label.pixel_size = 0.35
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.no_depth_test = true
    label.modulate = color
    label.position = position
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


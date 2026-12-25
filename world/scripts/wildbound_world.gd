extends Node3D

const CameraRig = preload("res://world/scripts/top_down_camera.gd")
const SURVIVOR = preload("res://world/scripts/player_survivor.gd")
const MAP_PATH := "res://world/data/philippines_country.json"
const MAP_ORIGIN := Vector2(122.5, 12.0)
const MAP_SCALE := 86.0

var rng := RandomNumberGenerator.new()
var materials: Dictionary = {}

func _ready() -> void:
    rng.seed = 8132026
    var map_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
    for place_data in map_data.get("places", []):
        _places_cache.append({"lon": place_data.lon, "lat": place_data.lat})
    _create_environment()
    _create_ocean()
    _create_islands(map_data.get("islands", []))
    _create_city_markers(map_data.get("places", []))
    _create_player()
    _create_camera()
    _create_map_hud()

func _create_environment() -> void:
    var env := WorldEnvironment.new()
    var settings := Environment.new()
    settings.background_mode = Environment.BG_COLOR
    settings.background_color = Color(0.035, 0.095, 0.13)
    settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    settings.ambient_light_color = Color(0.67, 0.76, 0.71)
    settings.ambient_light_energy = 0.9
    settings.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = settings
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.name = "CloudedTropicalSun"
    sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
    sun.light_color = Color(0.91, 0.84, 0.69)
    sun.light_energy = 1.0
    sun.shadow_enabled = true
    add_child(sun)

func _create_ocean() -> void:
    var ocean := MeshInstance3D.new()
    ocean.name = "PhilippineSea"
    var plane := PlaneMesh.new()
    plane.size = Vector2(12000.0, 14500.0)
    ocean.mesh = plane
    ocean.position = Vector3(0.0, -4.0, 0.0)
    ocean.material_override = _material(Color(0.035, 0.16, 0.20), 0.58)
    add_child(ocean)

func _create_islands(islands: Array) -> void:
    for island_data in islands:
        var points: PackedVector2Array = _coordinates_to_world(island_data.get("points", []))
        if points.size() < 3:
            continue
        _create_island_surface(String(island_data.get("name", "Island")), points)

func _create_island_surface(island_name: String, points: PackedVector2Array) -> void:
    var triangles := Geometry2D.triangulate_polygon(points)
    if triangles.is_empty():
        push_warning("Could not triangulate Philippine island outline: " + island_name)
        return

    var vertices := PackedVector3Array()
    var indices := PackedInt32Array()
    var colors := PackedColorArray()
    for point in points:
        vertices.append(Vector3(point.x, 0.0, point.y))
        colors.append(_terrain_color(point))
    for index in triangles:
        indices.append(index)

    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var land_material := _material(Color.WHITE, 0.96)
    land_material.vertex_color_use_as_albedo = true
    land_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    mesh.surface_set_material(0, land_material)

    var island := MeshInstance3D.new()
    island.name = island_name.replace(" ", "")
    island.mesh = mesh
    island.position.y = 0.5
    add_child(island)

    var collision_body := StaticBody3D.new()
    collision_body.name = "IslandGround_" + island.name
    var collision := CollisionShape3D.new()
    var shape := ConcavePolygonShape3D.new()
    var faces := PackedVector3Array()
    for triangle_index in triangles:
        faces.append(Vector3(points[triangle_index].x, 0.0, points[triangle_index].y))
    shape.set_faces(faces)
    collision.shape = shape
    collision_body.add_child(collision)
    add_child(collision_body)

    _scatter_abandoned_growth(island_name, points)

func _coordinates_to_world(coordinates: Array) -> PackedVector2Array:
    var result := PackedVector2Array()
    for coordinate in coordinates:
        var longitude := float(coordinate[0])
        var latitude := float(coordinate[1])
        var x := (longitude - MAP_ORIGIN.x) * cos(deg_to_rad(MAP_ORIGIN.y)) * MAP_SCALE
        var z := (MAP_ORIGIN.y - latitude) * MAP_SCALE
        result.append(Vector2(x, z))
    return result

func _terrain_color(point: Vector2) -> Color:
    var noise := sin(point.x * 0.0061) * cos(point.y * 0.0043)
    var contamination := clampf((point.x + point.y * 0.25 - 450.0) / 2800.0, 0.0, 0.24)
    return Color(0.21 + noise * 0.035 - contamination * 0.12, 0.34 + noise * 0.045 - contamination * 0.16, 0.22 + noise * 0.025 - contamination * 0.07)

func _scatter_abandoned_growth(island_name: String, outline: PackedVector2Array) -> void:
    if island_name != "Luzon" and island_name != "Mindanao" and island_name != "Visayas":
        return
    var bounds := _bounds(outline)
    var center := (bounds.position + bounds.size * 0.5)
    var tree_mesh := _tree_mesh()
    var trees := MultiMesh.new()
    trees.transform_format = MultiMesh.TRANSFORM_3D
    trees.use_colors = true
    trees.mesh = tree_mesh
    var accepted: Array[Vector3] = []
    var colors: Array[Color] = []
    var attempts := 0
    while accepted.size() < 120 and attempts < 900:
        attempts += 1
        var candidate := Vector2(rng.randf_range(bounds.position.x, bounds.end.x), rng.randf_range(bounds.position.y, bounds.end.y))
        if not Geometry2D.is_point_in_polygon(candidate, outline):
            continue
        if _near_city(candidate):
            continue
        if candidate.distance_to(center) < minf(bounds.size.x, bounds.size.y) * 0.12:
            continue
        accepted.append(Vector3(candidate.x, 3.0, candidate.y))
        var tint := rng.randf_range(0.72, 1.12)
        colors.append(Color(tint, tint * 0.94, tint * 0.80))
    trees.instance_count = accepted.size()
    for i in range(accepted.size()):
        var scale := rng.randf_range(0.65, 1.45)
        var tree_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale)
        trees.set_instance_transform(i, Transform3D(tree_basis, accepted[i]))
        trees.set_instance_color(i, colors[i])
    var forest := MultiMeshInstance3D.new()
    forest.name = "ReclaimedTropicalForest_" + island_name.replace(" ", "")
    forest.multimesh = trees
    add_child(forest)

func _tree_mesh() -> Mesh:
    var trunk := CylinderMesh.new()
    trunk.top_radius = 1.3
    trunk.bottom_radius = 2.0
    trunk.height = 26.0
    trunk.material = _material(Color(0.25, 0.18, 0.12), 1.0)
    var canopy := SphereMesh.new()
    canopy.radius = 10.0
    canopy.height = 20.0
    canopy.material = _material(Color(0.24, 0.35, 0.22), 1.0)
    var combined := ArrayMesh.new()
    var trunk_arrays := trunk.surface_get_arrays(0)
    combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, trunk_arrays)
    combined.surface_set_material(0, trunk.material)
    var canopy_arrays := canopy.surface_get_arrays(0)
    var vertices: PackedVector3Array = canopy_arrays[Mesh.ARRAY_VERTEX]
    for i in range(vertices.size()):
        vertices[i].y += 21.0
    canopy_arrays[Mesh.ARRAY_VERTEX] = vertices
    combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, canopy_arrays)
    combined.surface_set_material(1, canopy.material)
    return combined

func _near_city(point: Vector2) -> bool:
    for place in _places_cache:
        var city_position := _coordinates_to_world([[place.lon, place.lat]])[0]
        if city_position.distance_to(point) < 82.0:
            return true
    return false

var _places_cache: Array[Dictionary] = []

func _create_city_markers(places: Array) -> void:
    for item in places:
        var place: Dictionary = item
        var city_position := _coordinates_to_world([[place.lon, place.lat]])[0]
        var is_capital := place.kind == "capital"
        _create_ruined_city(place.name, city_position, is_capital)

func _create_ruined_city(city_name: String, city_position: Vector2, is_capital: bool) -> void:
    var city := Node3D.new()
    city.name = "RuinedCity_" + city_name.replace(" ", "")
    city.position = Vector3(city_position.x, 1.5, city_position.y)
    add_child(city)

    var block_count := 12 if is_capital else 7
    var radius := 48.0 if is_capital else 30.0
    for i in range(block_count):
        var angle := TAU * float(i) / float(block_count) + rng.randf_range(-0.18, 0.18)
        var distance := rng.randf_range(10.0, radius)
        var footprint := Vector2(rng.randf_range(6.0, 14.0), rng.randf_range(5.0, 12.0))
        var ruin := MeshInstance3D.new()
        var building := BoxMesh.new()
        building.size = Vector3(footprint.x, rng.randf_range(6.0, 18.0), footprint.y)
        ruin.mesh = building
        ruin.position = Vector3(cos(angle) * distance, building.size.y * 0.5, sin(angle) * distance)
        ruin.rotation.y = rng.randf_range(0.0, TAU)
        ruin.material_override = _material(Color(0.31, 0.30, 0.25), 0.98)
        city.add_child(ruin)

    var beacon := MeshInstance3D.new()
    var marker := CylinderMesh.new()
    marker.top_radius = 5.0 if is_capital else 3.3
    marker.bottom_radius = marker.top_radius
    marker.height = 3.0
    beacon.mesh = marker
    beacon.material_override = _material(Color(0.78, 0.59, 0.29), 0.85)
    city.add_child(beacon)
    _label(city_name, Vector3(city_position.x, 24.0, city_position.y), 22 if is_capital else 16, Color(0.88, 0.86, 0.72))

func _create_player() -> void:
    var player := CharacterBody3D.new()
    player.set_script(SURVIVOR)
    var manila := _coordinates_to_world([[120.9842, 14.5995]])[0]
    player.position = Vector3(manila.x, 1.0, manila.y)
    player.set("respawn_position", player.position)
    player.scale = Vector3.ONE * 0.85
    add_child(player)

func _create_camera() -> void:
    var camera := CameraRig.new()
    camera.name = "TopDownCamera"
    camera.min_distance = 450.0
    camera.max_distance = 2400.0
    camera.distance = 1750.0
    camera.top_down_angle = 76.0
    camera.move_speed = 680.0
    camera.follow_target = get_node("PlayerSurvivor")
    add_child(camera)

func _create_map_hud() -> void:
    var layer := CanvasLayer.new()
    var title := Label.new()
    title.text = "WILDBOUND  /  THE PHILIPPINES  /  AFTER THE FALL"
    title.position = Vector2(22.0, 18.0)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color(0.86, 0.86, 0.74))
    layer.add_child(title)
    var controls := Label.new()
    controls.text = "WASD / ARROWS MOVE  ·  SHIFT SPRINT  ·  Q/E ROTATE  ·  WHEEL ZOOM  ·  R RESPAWN"
    controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    controls.offset_left = -600.0
    controls.offset_top = 18.0
    controls.offset_right = -20.0
    controls.offset_bottom = 44.0
    controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    controls.add_theme_font_size_override("font_size", 12)
    controls.add_theme_color_override("font_color", Color(0.83, 0.84, 0.77))
    layer.add_child(controls)
    add_child(layer)

func _bounds(points: PackedVector2Array) -> Rect2:
    var min_x := INF
    var max_x := -INF
    var min_y := INF
    var max_y := -INF
    for point in points:
        min_x = minf(min_x, point.x)
        max_x = maxf(max_x, point.x)
        min_y = minf(min_y, point.y)
        max_y = maxf(max_y, point.y)
    return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))

func _label(text: String, label_position: Vector3, size: int, color: Color) -> void:
    var label := Label3D.new()
    label.text = text
    label.font_size = size
    label.pixel_size = 0.5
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

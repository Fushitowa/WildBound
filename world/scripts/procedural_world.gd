extends Node3D

@export var player: Node3D
@export var chunk_size: float = 260.0
@export_range(1, 5) var render_radius: int = 2
@export var world_seed: int = 183741
@export var terrain_segments: int = 12

var loaded_chunks: Dictionary = {}
var current_chunk := Vector2i(2147483647, 2147483647)
var height_noise := FastNoiseLite.new()
var biome_noise := FastNoiseLite.new()
var tree_trunk_mesh: CylinderMesh
var tree_crown_meshes: Array[CylinderMesh] = []
var grass_mesh: CylinderMesh
var shrub_mesh: SphereMesh
var trunk_material: StandardMaterial3D
var leaf_material: StandardMaterial3D
var grass_material: StandardMaterial3D
var shrub_material: StandardMaterial3D

func _ready() -> void:
    height_noise.seed = world_seed
    height_noise.frequency = 0.0027
    height_noise.fractal_octaves = 4
    height_noise.fractal_gain = 0.48
    biome_noise.seed = world_seed + 17
    biome_noise.frequency = 0.0009
    biome_noise.fractal_octaves = 3
    _create_shared_meshes()
    _sync_chunks(true)

func _process(_delta: float) -> void:
    if is_instance_valid(player):
        _sync_chunks(false)

func _sync_chunks(force: bool) -> void:
    if not is_instance_valid(player):
        return
    var player_chunk := Vector2i(
        floori(player.global_position.x / chunk_size),
        floori(player.global_position.z / chunk_size)
    )
    if not force and player_chunk == current_chunk:
        return
    current_chunk = player_chunk

    var wanted: Dictionary = {}
    for z in range(player_chunk.y - render_radius, player_chunk.y + render_radius + 1):
        for x in range(player_chunk.x - render_radius, player_chunk.x + render_radius + 1):
            var key := Vector2i(x, z)
            wanted[key] = true
            if not loaded_chunks.has(key):
                loaded_chunks[key] = _build_chunk(key)
                add_child(loaded_chunks[key])

    for key in loaded_chunks.keys():
        if not wanted.has(key):
            var old_chunk: Node3D = loaded_chunks[key]
            loaded_chunks.erase(key)
            old_chunk.queue_free()

func _create_shared_meshes() -> void:
    trunk_material = _standard_material(Color(0.25, 0.18, 0.12))
    leaf_material = _standard_material(Color(0.21, 0.34, 0.23))
    leaf_material.vertex_color_use_as_albedo = true
    grass_material = _standard_material(Color(0.37, 0.46, 0.27))
    grass_material.vertex_color_use_as_albedo = true
    shrub_material = _standard_material(Color(0.24, 0.36, 0.22))
    shrub_material.vertex_color_use_as_albedo = true

    tree_trunk_mesh = CylinderMesh.new()
    tree_trunk_mesh.top_radius = 1.7
    tree_trunk_mesh.bottom_radius = 2.8
    tree_trunk_mesh.height = 36.0
    tree_trunk_mesh.material = trunk_material

    for data in [[0.0, 18.0, 37.0], [0.0, 18.0, 38.0], [0.0, 17.0, 39.0]]:
        var crown := CylinderMesh.new()
        crown.top_radius = data[0]
        crown.bottom_radius = data[1]
        crown.height = data[2]
        crown.material = leaf_material
        tree_crown_meshes.append(crown)

    grass_mesh = CylinderMesh.new()
    grass_mesh.top_radius = 0.03
    grass_mesh.bottom_radius = 0.45
    grass_mesh.height = 4.5
    grass_mesh.material = grass_material

    shrub_mesh = SphereMesh.new()
    shrub_mesh.radius = 1.0
    shrub_mesh.height = 2.0
    shrub_mesh.material = shrub_material

func _build_chunk(key: Vector2i) -> Node3D:
    var chunk := Node3D.new()
    chunk.name = "WorldChunk_%d_%d" % [key.x, key.y]
    chunk.position = Vector3(key.x * chunk_size, 0.0, key.y * chunk_size)
    chunk.add_child(_create_terrain_mesh(key))

    var seed_rng := RandomNumberGenerator.new()
    seed_rng.seed = int(hash(Vector3i(key.x, world_seed, key.y)))
    var chunk_min_x := key.x * chunk_size
    var chunk_min_z := key.y * chunk_size
    var center_x := chunk_min_x + chunk_size * 0.5
    var center_z := chunk_min_z + chunk_size * 0.5
    var in_authored_start := absf(center_x) < 900.0 and absf(center_z) < 780.0

    var trees: Array[Vector3] = []
    var tree_scales: Array[float] = []
    var tree_tints: Array[Color] = []
    if not in_authored_start:
        var density := int(lerpf(22.0, 54.0, (biome_noise.get_noise_2d(center_x, center_z) + 1.0) * 0.5))
        for i in range(density):
            var x := chunk_min_x + seed_rng.randf_range(14.0, chunk_size - 14.0)
            var z := chunk_min_z + seed_rng.randf_range(14.0, chunk_size - 14.0)
            var scale := seed_rng.randf_range(0.75, 1.28)
            trees.append(Vector3(x - chunk_min_x, _terrain_height(x, z), z - chunk_min_z))
            tree_scales.append(scale)
            var variation := seed_rng.randf_range(0.76, 1.18)
            var contaminated := x > 550.0 and z > 250.0
            var tint := Color(variation * (0.76 if contaminated else 1.0), variation * (0.87 if contaminated else 1.0), variation * (0.78 if contaminated else 1.0))
            tree_tints.append(tint)
    _add_tree_instances(chunk, trees, tree_scales, tree_tints)
    _add_ground_cover(chunk, key, seed_rng)
    return chunk

func _create_terrain_mesh(key: Vector2i) -> MeshInstance3D:
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var colors := PackedColorArray()
    var indices := PackedInt32Array()
    var stride := terrain_segments + 1
    var min_x := key.x * chunk_size
    var min_z := key.y * chunk_size

    for z in range(stride):
        for x in range(stride):
            var world_x := min_x + float(x) / terrain_segments * chunk_size
            var world_z := min_z + float(z) / terrain_segments * chunk_size
            var height := 0.0
            vertices.append(Vector3(float(x) / terrain_segments * chunk_size, height, float(z) / terrain_segments * chunk_size))
            normals.append(Vector3.UP)
            var shade := height_noise.get_noise_2d(world_x + 731.0, world_z - 419.0) * 0.035
            colors.append(Color(0.28 + shade, 0.36 + shade, 0.24 + shade, 1.0))

    for z in range(terrain_segments):
        for x in range(terrain_segments):
            var a := z * stride + x
            var b := a + 1
            var c := a + stride
            var d := c + 1
            indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var terrain_material := _standard_material(Color.WHITE)
    terrain_material.vertex_color_use_as_albedo = true
    mesh.surface_set_material(0, terrain_material)

    var terrain := MeshInstance3D.new()
    terrain.name = "GeneratedTerrain"
    terrain.mesh = mesh

    var center_x := (key.x + 0.5) * chunk_size
    var center_z := (key.y + 0.5) * chunk_size
    var is_starting_area := absf(center_x) < 900.0 and absf(center_z) < 780.0
    if not is_starting_area:
        var body := StaticBody3D.new()
        body.name = "FlatTerrainCollision"
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = Vector3(chunk_size, 2.0, chunk_size)
        collision.shape = shape
        collision.position.y = -1.0
        body.add_child(collision)
        terrain.add_child(body)
    return terrain

func _edge_blend(world_x: float, world_z: float) -> float:
    var outside_x := maxf(0.0, absf(world_x) - 760.0)
    var outside_z := maxf(0.0, absf(world_z) - 650.0)
    return clampf(maxf(outside_x, outside_z) / 310.0, 0.0, 1.0)

func _terrain_height(_world_x: float, _world_z: float) -> float:
    return 0.0

func _add_tree_instances(chunk: Node3D, positions: Array[Vector3], scales: Array[float], tints: Array[Color]) -> void:
    if positions.is_empty():
        return
    _add_multi_mesh(chunk, "TreeTrunks", tree_trunk_mesh, positions, scales, tints, 18.0)
    _add_multi_mesh(chunk, "CanopyLower", tree_crown_meshes[0], positions, scales, tints, 38.0)
    _add_multi_mesh(chunk, "CanopyMiddle", tree_crown_meshes[1], positions, scales, tints, 54.0)
    _add_multi_mesh(chunk, "CanopyUpper", tree_crown_meshes[2], positions, scales, tints, 68.0)

func _add_multi_mesh(parent: Node3D, label: String, mesh: Mesh, positions: Array[Vector3], scales: Array[float], tints: Array[Color], y_offset: float) -> void:
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.use_colors = true
    multi.mesh = mesh
    multi.instance_count = positions.size()
    for i in range(positions.size()):
        var scale := scales[i]
        var instance_basis := Basis(Vector3.UP, float(i) * 2.399).scaled(Vector3.ONE * scale)
        var origin := positions[i] + Vector3(0.0, y_offset * scale, 0.0)
        multi.set_instance_transform(i, Transform3D(instance_basis, origin))
        multi.set_instance_color(i, tints[i])
    var instances := MultiMeshInstance3D.new()
    instances.name = label
    instances.multimesh = multi
    parent.add_child(instances)

func _add_ground_cover(chunk: Node3D, key: Vector2i, rng: RandomNumberGenerator) -> void:
    var grass_count := 480
    var grass_multi := MultiMesh.new()
    grass_multi.transform_format = MultiMesh.TRANSFORM_3D
    grass_multi.use_colors = true
    grass_multi.mesh = grass_mesh
    grass_multi.instance_count = grass_count
    for i in range(grass_count):
        var x := rng.randf_range(0.0, chunk_size)
        var z := rng.randf_range(0.0, chunk_size)
        var scale := rng.randf_range(0.6, 1.6)
        var instance_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale)
        var ground_y := _terrain_height(key.x * chunk_size + x, key.y * chunk_size + z)
        grass_multi.set_instance_transform(i, Transform3D(instance_basis, Vector3(x, ground_y + 2.25 * scale, z)))
        grass_multi.set_instance_color(i, Color(rng.randf_range(0.75, 1.14), rng.randf_range(0.74, 1.12), rng.randf_range(0.68, 1.0)))
    var grass_instance := MultiMeshInstance3D.new()
    grass_instance.name = "GeneratedGrass"
    grass_instance.multimesh = grass_multi
    chunk.add_child(grass_instance)

    var shrub_count := 18
    var shrub_multi := MultiMesh.new()
    shrub_multi.transform_format = MultiMesh.TRANSFORM_3D
    shrub_multi.use_colors = true
    shrub_multi.mesh = shrub_mesh
    shrub_multi.instance_count = shrub_count
    for i in range(shrub_count):
        var x := rng.randf_range(0.0, chunk_size)
        var z := rng.randf_range(0.0, chunk_size)
        var spread := rng.randf_range(3.0, 7.0)
        var instance_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(spread, rng.randf_range(1.0, 2.2), spread))
        var ground_y := _terrain_height(key.x * chunk_size + x, key.y * chunk_size + z)
        shrub_multi.set_instance_transform(i, Transform3D(instance_basis, Vector3(x, ground_y + 2.0, z)))
        shrub_multi.set_instance_color(i, Color(rng.randf_range(0.75, 1.2), rng.randf_range(0.78, 1.18), rng.randf_range(0.68, 0.98)))
    var shrubs := MultiMeshInstance3D.new()
    shrubs.name = "GeneratedUnderstory"
    shrubs.multimesh = shrub_multi
    chunk.add_child(shrubs)

func _standard_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.96
    return material

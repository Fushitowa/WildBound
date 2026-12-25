extends CharacterBody3D

signal died
signal respawned_from_death

@export var walk_speed: float = 4.2
@export var sprint_speed: float = 7.0
@export_range(10.0, 120.0, 1.0) var acceleration: float = 48.0
@export var turn_speed: float = 9.0
@export var respawn_position := Vector3(-1075.0, 0.05, 550.0)

var camera_rig: Camera3D
var survival: Node
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var visual_root: Node3D
var visual_materials: Dictionary = {}
var is_dead: bool = false

func _ready() -> void:
    name = "PlayerSurvivor"
    add_to_group("player")
    camera_rig = get_tree().get_first_node_in_group("world_camera") as Camera3D
    survival = get_node_or_null("SurvivalComponent")
    if survival != null:
        survival.connect("died", _on_survival_died)
        if bool(survival.get("is_dead")):
            _on_survival_died()
    _build_survivor_visual()
    _build_collision()

func _physics_process(delta: float) -> void:
    if is_dead:
        velocity = Vector3.ZERO
        return
    if global_position.y < -80.0:
        _respawn(false)
        return
    if not is_instance_valid(camera_rig):
        camera_rig = get_tree().get_first_node_in_group("world_camera") as Camera3D
    var input := Vector2(
        float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
        float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
    )
    if input.length_squared() > 1.0:
        input = input.normalized()

    var yaw := 0.0
    if camera_rig != null:
        yaw = float(camera_rig.get("yaw"))
    var forward := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, yaw)
    var right := Vector3.RIGHT.rotated(Vector3.UP, yaw)
    var direction := right * input.x + forward * -input.y
    if direction.length_squared() > 1.0:
        direction = direction.normalized()

    var sprint_requested := Input.is_key_pressed(KEY_SHIFT) and direction.length_squared() > 0.02
    var sprinting := sprint_requested
    if survival != null:
        sprinting = bool(survival.call("update_stamina", delta, sprint_requested))
    var speed := sprint_speed if sprinting else walk_speed
    var target_velocity := direction * speed
    velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
    velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif velocity.y < 0.0:
        velocity.y = 0.0

    move_and_slide()
    if direction.length_squared() > 0.02:
        var desired_yaw := atan2(-direction.x, -direction.z)
        var turn_weight := 1.0 - exp(-turn_speed * delta)
        visual_root.rotation.y = lerp_angle(visual_root.rotation.y, desired_yaw, turn_weight)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
        _respawn(is_dead)

func respawn_after_death() -> void:
    if is_dead:
        _respawn(true)

func _respawn(restore_stats: bool) -> void:
    is_dead = false
    if is_instance_valid(visual_root):
        visual_root.visible = true
    global_position = respawn_position
    velocity = Vector3.ZERO
    if is_instance_valid(camera_rig):
        camera_rig.set("focus_point", global_position)
    if restore_stats and survival != null:
        survival.call("reset_for_respawn")
        respawned_from_death.emit()

func _on_survival_died() -> void:
    if is_dead:
        return
    is_dead = true
    velocity = Vector3.ZERO
    died.emit()

func _build_collision() -> void:
    safe_margin = 0.08
    floor_snap_length = 4.0
    var capsule := CapsuleShape3D.new()
    capsule.radius = 3.5
    capsule.height = 22.0
    var collider := CollisionShape3D.new()
    collider.name = "PlayerCollider"
    collider.shape = capsule
    collider.position.y = capsule.height * 0.5
    add_child(collider)

func _build_survivor_visual() -> void:
    visual_root = Node3D.new()
    visual_root.name = "SurvivorVisual"
    add_child(visual_root)

    var jacket := Color(0.19, 0.25, 0.22)
    var jacket_trim := Color(0.27, 0.32, 0.27)
    var vest := Color(0.29, 0.27, 0.20)
    var trousers := Color(0.17, 0.19, 0.18)
    var boots := Color(0.105, 0.10, 0.085)
    var skin := Color(0.62, 0.43, 0.32)
    var hair := Color(0.11, 0.095, 0.075)
    var pack := Color(0.31, 0.28, 0.19)
    var cloth_dark := Color(0.13, 0.15, 0.14)

    # This container is the visual replacement point for a future rigged character scene.
    _capsule("Jacket", 2.55, 11.0, Vector3(0.0, 10.1, 0.0), jacket)
    _box("FieldVest", Vector3(4.25, 7.2, 1.05), Vector3(0.0, 10.2, -1.65), vest)
    _box("VestStrapLeft", Vector3(0.62, 6.8, 0.4), Vector3(-1.45, 10.3, -2.2), vest.lightened(0.09))
    _box("VestStrapRight", Vector3(0.62, 6.8, 0.4), Vector3(1.45, 10.3, -2.2), vest.lightened(0.09))
    _box("ChestPouch", Vector3(1.75, 1.8, 0.95), Vector3(1.2, 8.4, -2.25), pack)
    _capsule("Neck", 0.9, 1.8, Vector3(0.0, 15.8, 0.0), skin)
    _sphere("Head", 1.95, Vector3(0.0, 18.25, 0.0), skin)
    _sphere("Hair", 1.98, Vector3(0.0, 19.55, 0.30), hair)
    _box("Scarf", Vector3(3.8, 1.2, 2.5), Vector3(0.0, 15.2, -0.2), Color(0.40, 0.19, 0.13))

    for side in [-1.0, 1.0]:
        _capsule("Sleeve", 1.15, 8.2, Vector3(side * 3.05, 10.7, 0.0), jacket_trim, Vector3(0.0, 0.0, side * -0.16))
        _sphere("Glove", 0.95, Vector3(side * 3.55, 6.25, -0.12), cloth_dark)
        _capsule("TrouserLeg", 1.25, 8.0, Vector3(side * 1.25, 4.25, 0.12), trousers)
        _box("Boot", Vector3(2.4, 1.8, 4.1), Vector3(side * 1.25, 1.1, -0.65), boots)

    _box("Backpack", Vector3(4.9, 6.9, 3.0), Vector3(0.0, 10.5, 2.85), pack)
    _box("PackTopFlap", Vector3(5.1, 1.3, 3.2), Vector3(0.0, 14.5, 2.85), pack.lightened(0.1))
    _box("Belt", Vector3(5.0, 1.0, 3.1), Vector3(0.0, 6.55, 0.0), cloth_dark)
    _box("UtilityPouch", Vector3(1.55, 2.1, 1.35), Vector3(-2.65, 6.7, -0.7), pack.darkened(0.08))

func _capsule(label: String, radius: float, height: float, at: Vector3, color: Color, tilt: Vector3 = Vector3.ZERO) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = label
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    mesh_instance.mesh = mesh
    mesh_instance.position = at
    mesh_instance.rotation = tilt
    mesh_instance.material_override = _material(color)
    visual_root.add_child(mesh_instance)

func _sphere(label: String, radius: float, at: Vector3, color: Color) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = label
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh_instance.mesh = mesh
    mesh_instance.position = at
    mesh_instance.material_override = _material(color)
    visual_root.add_child(mesh_instance)

func _box(label: String, size: Vector3, at: Vector3, color: Color) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = at
    mesh_instance.material_override = _material(color)
    visual_root.add_child(mesh_instance)

func _material(color: Color) -> StandardMaterial3D:
    var key := color.to_html()
    if visual_materials.has(key):
        return visual_materials[key]
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    visual_materials[key] = material
    return material

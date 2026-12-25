extends CharacterBody3D

signal died
signal respawned_from_death

@export var walk_speed: float = 4.2
@export var sprint_speed: float = 7.0
@export_range(10.0, 120.0, 1.0) var acceleration: float = 48.0
@export var turn_speed: float = 9.0
@export var respawn_position := Vector3(-430.0, 1.0, 220.0)

var camera_rig: Camera3D
var survival: Node
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var visual_root: Node3D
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
    capsule.radius = 3.8
    capsule.height = 23.0
    var collider := CollisionShape3D.new()
    collider.shape = capsule
    collider.position.y = 12.0
    add_child(collider)

func _build_survivor_visual() -> void:
    visual_root = Node3D.new()
    visual_root.name = "SurvivorVisual"
    add_child(visual_root)

    var coat := Color(0.20, 0.27, 0.23)
    var coat_light := Color(0.29, 0.35, 0.28)
    var pants := Color(0.20, 0.22, 0.21)
    var boots := Color(0.12, 0.12, 0.11)
    var skin := Color(0.66, 0.48, 0.36)
    var hair := Color(0.14, 0.12, 0.10)
    var pack := Color(0.34, 0.30, 0.20)

    _capsule("Jacket", 3.25, 10.0, Vector3(0.0, 10.0, 0.0), coat)
    _capsule("Neck", 1.15, 2.0, Vector3(0.0, 16.1, 0.0), skin)
    _sphere("Head", 2.8, Vector3(0.0, 19.4, 0.0), skin)
    _sphere("Hair", 2.85, Vector3(0.0, 21.1, 0.35), hair)
    _box("Scarf", Vector3(3.0, 1.2, 2.5), Vector3(0.0, 15.2, -0.25), Color(0.44, 0.20, 0.13))

    for side in [-1.0, 1.0]:
        _capsule("Sleeve", 1.5, 8.5, Vector3(side * 4.2, 10.8, 0.0), coat_light, Vector3(0.0, 0.0, side * -0.12))
        _sphere("Glove", 1.5, Vector3(side * 4.5, 6.2, -0.1), boots)
        _capsule("TrouserLeg", 1.8, 7.3, Vector3(side * 1.75, 3.7, 0.15), pants)
        _box("Boot", Vector3(3.1, 2.3, 5.0), Vector3(side * 1.75, 1.2, -0.8), boots)

    _box("Backpack", Vector3(5.4, 7.4, 3.4), Vector3(0.0, 10.5, 3.0), pack)
    _box("PackTopFlap", Vector3(5.8, 1.4, 3.6), Vector3(0.0, 14.3, 3.0), pack.lightened(0.1))
    _box("Belt", Vector3(6.0, 1.1, 4.2), Vector3(0.0, 6.4, 0.0), Color(0.12, 0.13, 0.11))
    _box("RadioPouch", Vector3(2.0, 3.0, 1.4), Vector3(3.8, 7.5, -1.0), Color(0.28, 0.27, 0.20))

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
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    return material

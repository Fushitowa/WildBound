extends CharacterBody3D

signal died
signal respawned_from_death

@export_range(1.0, 20.0, 0.1) var walk_speed: float = 8.0
@export_range(2.0, 24.0, 0.1) var sprint_speed: float = 15.0
@export_range(10.0, 80.0, 1.0) var acceleration: float = 48.0
@export var turn_speed: float = 9.0
@export_range(3.0, 16.0, 0.1) var jump_velocity: float = 9.0
@export_range(0.0, 0.3, 0.01) var coyote_time: float = 0.12
@export_range(0.0, 0.3, 0.01) var jump_buffer_time: float = 0.12
@export var respawn_position := Vector3(-1075.0, 0.05, 550.0)

var camera_rig: Camera3D
var survival: Node
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var visual_root: Node3D
var visual_materials: Dictionary = {}
var is_dead: bool = false
var animation_state: StringName = &"idle"
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var _coyote_time_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _jump_start_left: float = 0.0
var _landing_recovery_left: float = 0.0
var _gait_phase: float = 0.0
var _idle_phase: float = 0.0
var _sprinting: bool = false

signal animation_state_changed(state: StringName)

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
        _set_animation_state(&"dead")
        _animate_limbs(delta, false, 0.0, false)
        visual_root.rotation.z = lerpf(visual_root.rotation.z, PI * 0.5, 1.0 - exp(-5.0 * delta))
        return
    if global_position.y < -80.0:
        _respawn(false)
        return
    if not is_instance_valid(camera_rig):
        camera_rig = get_tree().get_first_node_in_group("world_camera") as Camera3D
    var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")

    var yaw := 0.0
    if camera_rig != null:
        yaw = float(camera_rig.get("yaw"))
    var forward := Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, yaw)
    var right := Vector3.RIGHT.rotated(Vector3.UP, yaw)
    var direction := right * input.x - forward * input.y
    if direction.length_squared() > 1.0:
        direction = direction.normalized()

    var sprint_requested := Input.is_action_pressed("sprint") and direction.length_squared() > 0.02
    _sprinting = sprint_requested
    if survival != null:
        _sprinting = bool(survival.call("update_stamina", delta, sprint_requested))
    var speed := sprint_speed if _sprinting else walk_speed
    var target_velocity := direction * speed
    velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
    velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

    _jump_buffer_left = maxf(0.0, _jump_buffer_left - delta)

    var grounded_before_move := is_on_floor()
    if grounded_before_move:
        _coyote_time_left = coyote_time
    else:
        _coyote_time_left = maxf(0.0, _coyote_time_left - delta)

    if _jump_buffer_left > 0.0 and _coyote_time_left > 0.0:
        velocity.y = jump_velocity
        _jump_buffer_left = 0.0
        _coyote_time_left = 0.0
        _jump_start_left = 0.12
        _landing_recovery_left = 0.0
        grounded_before_move = false

    if not grounded_before_move or velocity.y > 0.0:
        velocity.y -= gravity * delta
    elif velocity.y < 0.0:
        velocity.y = 0.0

    move_and_slide()
    var grounded_after_move := is_on_floor()
    if not grounded_before_move and grounded_after_move and velocity.y <= 0.0:
        _landing_recovery_left = 0.18
        velocity.y = 0.0
    _jump_start_left = maxf(0.0, _jump_start_left - delta)
    _landing_recovery_left = maxf(0.0, _landing_recovery_left - delta)

    if direction.length_squared() > 0.02:
        var desired_yaw := atan2(-direction.x, -direction.z)
        var turn_weight := 1.0 - exp(-turn_speed * delta)
        visual_root.rotation.y = lerp_angle(visual_root.rotation.y, desired_yaw, turn_weight)

    _update_animation_state(grounded_after_move)
    _animate_limbs(delta, grounded_after_move, Vector2(velocity.x, velocity.z).length(), _sprinting)

func _unhandled_input(event: InputEvent) -> void:
    var is_echo := event is InputEventKey and (event as InputEventKey).echo
    if event.is_action_pressed("jump") and not is_echo:
        queue_jump()
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
        _respawn(is_dead)

func queue_jump() -> void:
    if not is_dead:
        _jump_buffer_left = jump_buffer_time

func respawn_after_death() -> void:
    if is_dead:
        _respawn(true)

func _respawn(restore_stats: bool) -> void:
    is_dead = false
    if is_instance_valid(visual_root):
        visual_root.visible = true
        visual_root.rotation.z = 0.0
    global_position = respawn_position
    velocity = Vector3.ZERO
    _jump_buffer_left = 0.0
    _coyote_time_left = 0.0
    _jump_start_left = 0.0
    _landing_recovery_left = 0.0
    _sprinting = false
    _set_animation_state(&"idle")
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
    _jump_buffer_left = 0.0
    _sprinting = false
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
        var arm_pivot := Node3D.new()
        arm_pivot.name = "LeftArmPivot" if side < 0.0 else "RightArmPivot"
        arm_pivot.position = Vector3(side * 3.05, 14.0, 0.0)
        visual_root.add_child(arm_pivot)
        _capsule("Sleeve", 1.15, 8.2, Vector3(0.0, -3.3, 0.0), jacket_trim, Vector3(0.0, 0.0, side * -0.16), arm_pivot)
        _sphere("Glove", 0.95, Vector3(side * 0.5, -7.75, -0.12), cloth_dark, arm_pivot)

        var leg_pivot := Node3D.new()
        leg_pivot.name = "LeftLegPivot" if side < 0.0 else "RightLegPivot"
        leg_pivot.position = Vector3(side * 1.25, 7.5, 0.12)
        visual_root.add_child(leg_pivot)
        _capsule("TrouserLeg", 1.25, 8.0, Vector3(0.0, -3.25, 0.0), trousers, Vector3.ZERO, leg_pivot)
        _box("Boot", Vector3(2.4, 1.8, 4.1), Vector3(0.0, -6.4, -0.65), boots, leg_pivot)

        if side < 0.0:
            left_arm_pivot = arm_pivot
            left_leg_pivot = leg_pivot
        else:
            right_arm_pivot = arm_pivot
            right_leg_pivot = leg_pivot

    _box("Backpack", Vector3(4.9, 6.9, 3.0), Vector3(0.0, 10.5, 2.85), pack)
    _box("PackTopFlap", Vector3(5.1, 1.3, 3.2), Vector3(0.0, 14.5, 2.85), pack.lightened(0.1))
    _box("Belt", Vector3(5.0, 1.0, 3.1), Vector3(0.0, 6.55, 0.0), cloth_dark)
    _box("UtilityPouch", Vector3(1.55, 2.1, 1.35), Vector3(-2.65, 6.7, -0.7), pack.darkened(0.08))

func _update_animation_state(grounded: bool) -> void:
    var next_state: StringName
    if _landing_recovery_left > 0.0:
        next_state = &"landing"
    elif not grounded:
        if _jump_start_left > 0.0:
            next_state = &"jump_start"
        elif velocity.y > 0.2:
            next_state = &"jump_ascending"
        else:
            next_state = &"jump_falling"
    elif Vector2(velocity.x, velocity.z).length() < 0.25:
        next_state = &"idle"
    elif _sprinting:
        next_state = &"sprinting"
    else:
        next_state = &"walking"
    _set_animation_state(next_state)

func _set_animation_state(next_state: StringName) -> void:
    if animation_state == next_state:
        return
    animation_state = next_state
    animation_state_changed.emit(animation_state)

func _animate_limbs(delta: float, grounded: bool, horizontal_speed: float, sprinting: bool) -> void:
    if not is_instance_valid(left_arm_pivot) or not is_instance_valid(right_arm_pivot):
        return
    if not is_instance_valid(left_leg_pivot) or not is_instance_valid(right_leg_pivot):
        return

    var left_arm_target := 0.0
    var right_arm_target := 0.0
    var left_leg_target := 0.0
    var right_leg_target := 0.0
    if animation_state == &"walking" or animation_state == &"sprinting":
        var gait_rate := 7.0 if not sprinting else 10.5
        var gait_amplitude := 0.34 if not sprinting else 0.52
        var movement_ratio := clampf(horizontal_speed / maxf(walk_speed, 0.01), 0.25, 1.4)
        _gait_phase = fposmod(_gait_phase + delta * gait_rate * movement_ratio, TAU)
        var swing := sin(_gait_phase) * gait_amplitude
        left_leg_target = swing
        right_leg_target = -swing
        left_arm_target = -swing * 0.78
        right_arm_target = swing * 0.78
    elif animation_state == &"jump_start" or animation_state == &"jump_ascending":
        left_arm_target = -0.42
        right_arm_target = -0.42
        left_leg_target = 0.20
        right_leg_target = 0.20
    elif animation_state == &"jump_falling":
        left_arm_target = 0.30
        right_arm_target = 0.30
        left_leg_target = -0.16
        right_leg_target = -0.16
    elif animation_state == &"landing":
        left_arm_target = 0.18
        right_arm_target = 0.18
        left_leg_target = -0.28
        right_leg_target = -0.28
    elif animation_state == &"dead":
        left_arm_target = -0.25
        right_arm_target = 0.25
        left_leg_target = 0.08
        right_leg_target = -0.08
    elif grounded:
        _idle_phase += delta
        left_arm_target = sin(_idle_phase * 1.3) * 0.018
        right_arm_target = -left_arm_target

    var blend := 1.0 - exp(-14.0 * delta)
    left_arm_pivot.rotation.x = lerpf(left_arm_pivot.rotation.x, left_arm_target, blend)
    right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, right_arm_target, blend)
    left_leg_pivot.rotation.x = lerpf(left_leg_pivot.rotation.x, left_leg_target, blend)
    right_leg_pivot.rotation.x = lerpf(right_leg_pivot.rotation.x, right_leg_target, blend)

func _capsule(label: String, radius: float, height: float, at: Vector3, color: Color, tilt: Vector3 = Vector3.ZERO, parent: Node3D = null) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = label
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    mesh_instance.mesh = mesh
    mesh_instance.position = at
    mesh_instance.rotation = tilt
    mesh_instance.material_override = _material(color)
    (visual_root if parent == null else parent).add_child(mesh_instance)

func _sphere(label: String, radius: float, at: Vector3, color: Color, parent: Node3D = null) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = label
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh_instance.mesh = mesh
    mesh_instance.position = at
    mesh_instance.material_override = _material(color)
    (visual_root if parent == null else parent).add_child(mesh_instance)

func _box(label: String, size: Vector3, at: Vector3, color: Color, parent: Node3D = null) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = at
    mesh_instance.material_override = _material(color)
    (visual_root if parent == null else parent).add_child(mesh_instance)

func _material(color: Color) -> StandardMaterial3D:
    var key := color.to_html()
    if visual_materials.has(key):
        return visual_materials[key]
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    visual_materials[key] = material
    return material

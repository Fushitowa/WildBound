extends CharacterBody3D

signal died
signal respawned_from_death

@export_range(1.0, 30.0, 0.1) var walk_speed: float = 20.0
@export_range(2.0, 40.0, 0.1) var sprint_speed: float = 35.0
@export_range(10.0, 80.0, 1.0) var acceleration: float = 48.0
@export var turn_speed: float = 9.0
@export_range(3.0, 30.0, 0.1) var jump_velocity: float = 25.0
@export_range(1.0, 2.5, 0.05) var descent_gravity_multiplier: float = 1.6
@export_range(5.0, 100.0, 1.0) var max_fall_speed: float = 40.0
@export_range(0.0, 0.3, 0.01) var coyote_time: float = 0.12
@export_range(0.0, 0.3, 0.01) var jump_buffer_time: float = 0.12
@export var respawn_position := Vector3(-1075.0, 0.05, 550.0)

var camera_rig: Camera3D
var survival: Node
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var visual_root: Node3D
var skeleton: Skeleton3D
var visual_materials: Dictionary = {}
var is_dead: bool = false
var animation_state: StringName = &"idle"
var _bone_indices: Dictionary = {}
var _coyote_time_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _jump_start_left: float = 0.0
var _landing_recovery_left: float = 0.0
var _gait_phase: float = 0.0
var _idle_phase: float = 0.0
var _sprinting: bool = false
var current_vehicle: VehicleBody3D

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
    if is_instance_valid(current_vehicle):
        velocity = Vector3.ZERO
        return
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
        var applied_gravity := gravity
        if velocity.y < 0.0:
            applied_gravity *= descent_gravity_multiplier
        velocity.y -= applied_gravity * delta
        if velocity.y < 0.0:
            velocity.y = maxf(velocity.y, -max_fall_speed)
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
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
        if is_instance_valid(current_vehicle):
            _exit_vehicle()
        else:
            _try_enter_vehicle()
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
        _respawn(is_dead)

func _try_enter_vehicle() -> void:
    if is_dead:
        return
    var nearest: VehicleBody3D
    var nearest_distance := 42.0
    for candidate in get_tree().get_nodes_in_group("drivable_vehicles"):
        if not candidate is VehicleBody3D:
            continue
        var vehicle := candidate as VehicleBody3D
        var candidate_distance := global_position.distance_to(vehicle.global_position)
        if candidate_distance < nearest_distance:
            nearest = vehicle
            nearest_distance = candidate_distance
    if nearest == null:
        return
    current_vehicle = nearest
    visible = false
    collision_layer = 0
    collision_mask = 0
    current_vehicle.call("set_driver_active", true)
    if not is_instance_valid(camera_rig):
        camera_rig = get_tree().get_first_node_in_group("world_camera") as Camera3D
    if is_instance_valid(camera_rig):
        camera_rig.set("follow_target", current_vehicle)

func _exit_vehicle() -> void:
    if not is_instance_valid(current_vehicle):
        current_vehicle = null
        return
    var vehicle := current_vehicle
    vehicle.call("set_driver_active", false)
    var exit_direction := vehicle.global_transform.basis.x.normalized()
    global_position = vehicle.global_position + exit_direction * 25.0 + Vector3.UP * 2.0
    velocity = vehicle.linear_velocity
    visible = true
    collision_layer = 1
    collision_mask = 1
    current_vehicle = null
    if not is_instance_valid(camera_rig):
        camera_rig = get_tree().get_first_node_in_group("world_camera") as Camera3D
    if is_instance_valid(camera_rig):
        camera_rig.set("follow_target", self)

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
        camera_rig.set("focus_point", global_position + Vector3.UP * float(camera_rig.get("focus_height")))
    if restore_stats and survival != null:
        survival.call("reset_for_respawn")
        respawned_from_death.emit()

func _on_survival_died() -> void:
    if is_dead:
        return
    if is_instance_valid(current_vehicle):
        _exit_vehicle()
    is_dead = true
    velocity = Vector3.ZERO
    _jump_buffer_left = 0.0
    _sprinting = false
    died.emit()

func _build_collision() -> void:
    safe_margin = 0.08
    floor_snap_length = 4.0
    collision_layer = 1
    collision_mask = 1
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
    _build_humanoid_skeleton()

    var jacket := Color(0.19, 0.25, 0.22)
    var jacket_trim := Color(0.27, 0.32, 0.27)
    var vest := Color(0.29, 0.27, 0.20)
    var trousers := Color(0.17, 0.19, 0.18)
    var boots := Color(0.105, 0.10, 0.085)
    var skin := Color(0.62, 0.43, 0.32)
    var hair := Color(0.11, 0.095, 0.075)
    var pack := Color(0.31, 0.28, 0.19)
    var cloth_dark := Color(0.13, 0.15, 0.14)

    # Bone-attached limb geometry uses this rig; a skinned production mesh can replace it later.
    _capsule("Jacket", 2.55, 11.0, Vector3(0.0, 10.1, 0.0), jacket)
    _capsule("Shirt", 1.70, 8.8, Vector3(0.0, 10.1, -0.10), Color(0.31, 0.34, 0.30))
    _box("FieldVest", Vector3(4.25, 7.2, 1.05), Vector3(0.0, 10.2, -1.65), vest)
    _box("VestStrapLeft", Vector3(0.62, 6.8, 0.4), Vector3(-1.45, 10.3, -2.2), vest.lightened(0.09))
    _box("VestStrapRight", Vector3(0.62, 6.8, 0.4), Vector3(1.45, 10.3, -2.2), vest.lightened(0.09))
    _box("ChestPouch", Vector3(1.75, 1.8, 0.95), Vector3(1.2, 8.4, -2.25), pack)
    _capsule("Neck", 0.9, 1.8, Vector3(0.0, 15.8, 0.0), skin)
    _sphere("Head", 1.95, Vector3(0.0, 18.25, 0.0), skin)
    _ellipsoid("HairCap", Vector3(2.02, 1.16, 1.82), Vector3(0.0, 19.65, 0.18), hair)
    _sphere("EarLeft", 0.38, Vector3(-1.75, 18.2, 0.0), skin)
    _sphere("EarRight", 0.38, Vector3(1.75, 18.2, 0.0), skin)
    _sphere("SideburnLeft", 0.42, Vector3(-1.48, 18.35, -0.68), hair)
    _sphere("SideburnRight", 0.42, Vector3(1.48, 18.35, -0.68), hair)
    for side in [-1.0, 1.0]:
        _sphere("EyeWhite", 0.28, Vector3(side * 0.7, 18.62, -1.74), Color(0.82, 0.78, 0.68))
        _sphere("Iris", 0.15, Vector3(side * 0.7, 18.62, -1.98), Color(0.24, 0.20, 0.13))
        _sphere("Pupil", 0.075, Vector3(side * 0.7, 18.62, -2.105), Color(0.045, 0.035, 0.025))
        _box("Brow", Vector3(0.72, 0.17, 0.28), Vector3(side * 0.7, 19.02, -1.77), hair)
    _capsule("NoseBridge", 0.23, 1.1, Vector3(0.0, 18.12, -1.82), skin)
    _sphere("NoseTip", 0.3, Vector3(0.0, 17.85, -2.02), skin)
    _box("Mouth", Vector3(0.72, 0.12, 0.20), Vector3(0.0, 17.48, -1.86), Color(0.22, 0.11, 0.09))
    _ellipsoid("JawStubble", Vector3(0.78, 0.48, 0.54), Vector3(0.0, 16.98, -1.12), Color(0.22, 0.18, 0.14))
    _box("Scarf", Vector3(3.8, 1.2, 2.5), Vector3(0.0, 15.2, -0.2), Color(0.40, 0.19, 0.13))

    for side in [-1.0, 1.0]:
        var side_name := "Left" if side < 0.0 else "Right"
        var arm_attachment := _create_bone_attachment(side_name + "ArmAttachment", side_name + "UpperArm")
        _capsule("ShoulderSleeve", 1.35, 4.2, Vector3(0.0, -0.2, 0.0), jacket, Vector3(0.0, 0.0, side * -0.14), arm_attachment)
        _capsule("UpperArmSleeve", 1.18, 5.7, Vector3(0.0, -2.15, 0.0), jacket_trim, Vector3(0.0, 0.0, side * -0.08), arm_attachment)
        _sphere("ElbowPad", 1.02, Vector3(0.0, -3.9, 0.12), vest, arm_attachment)
        var forearm_attachment := _create_bone_attachment(side_name + "ForearmAttachment", side_name + "LowerArm")
        _capsule("ForearmSleeve", 1.02, 5.2, Vector3(0.0, -1.85, 0.0), jacket_trim, Vector3(0.0, 0.0, side * 0.07), forearm_attachment)
        _box("ForearmWrap", Vector3(1.9, 0.9, 1.8), Vector3(0.0, -3.45, -0.04), cloth_dark, forearm_attachment)
        var hand_attachment := _create_bone_attachment(side_name + "HandAttachment", side_name + "Hand")
        _box("GlovePalm", Vector3(1.65, 1.85, 1.4), Vector3(0.0, -0.65, -0.14), cloth_dark, hand_attachment)
        _box("GloveThumb", Vector3(0.62, 1.2, 1.15), Vector3(side * 0.82, -0.38, -0.2), cloth_dark, hand_attachment)
        _box("GloveKnuckleGuard", Vector3(1.5, 0.45, 1.25), Vector3(0.0, -0.18, -0.82), jacket, hand_attachment)

        var leg_attachment := _create_bone_attachment(side_name + "LegAttachment", side_name + "UpperLeg")
        _capsule("TrouserLeg", 1.25, 8.0, Vector3(0.0, -3.25, 0.0), trousers, Vector3.ZERO, leg_attachment)
        var foot_attachment := _create_bone_attachment(side_name + "FootAttachment", side_name + "Foot")
        _box("Boot", Vector3(2.4, 1.8, 4.1), Vector3(0.0, 0.3, 0.0), boots, foot_attachment)
        _box("BootSole", Vector3(2.5, 0.65, 4.25), Vector3(0.0, -0.5, 0.0), cloth_dark, foot_attachment)

    _box("Backpack", Vector3(4.9, 6.9, 3.0), Vector3(0.0, 10.5, 2.85), pack)
    _box("PackTopFlap", Vector3(5.1, 1.3, 3.2), Vector3(0.0, 14.5, 2.85), pack.lightened(0.1))
    _box("Belt", Vector3(5.0, 1.0, 3.1), Vector3(0.0, 6.55, 0.0), cloth_dark)
    _box("UtilityPouch", Vector3(1.55, 2.1, 1.35), Vector3(-2.65, 6.7, -0.7), pack.darkened(0.08))
    _box("BeltBuckle", Vector3(1.1, 1.0, 0.35), Vector3(0.0, 6.55, -1.65), Color(0.47, 0.40, 0.25))
    _box("BackpackSidePouchLeft", Vector3(1.55, 2.65, 2.0), Vector3(-2.85, 9.0, 2.7), pack.darkened(0.1))
    _box("BackpackSidePouchRight", Vector3(1.55, 2.65, 2.0), Vector3(2.85, 9.0, 2.7), pack.darkened(0.1))

func _build_humanoid_skeleton() -> void:
    skeleton = Skeleton3D.new()
    skeleton.name = "SurvivorSkeleton"
    visual_root.add_child(skeleton)

    var root_bone := _add_bone("Root", -1, Vector3.ZERO)
    var pelvis := _add_bone("Pelvis", root_bone, Vector3(0.0, 7.5, 0.0))
    var spine := _add_bone("Spine", pelvis, Vector3(0.0, 3.0, 0.0))
    var chest := _add_bone("Chest", spine, Vector3(0.0, 1.5, 0.0))
    var neck := _add_bone("Neck", chest, Vector3(0.0, 3.8, 0.0))
    _add_bone("Head", neck, Vector3(0.0, 2.4, 0.0))

    for side in [-1.0, 1.0]:
        var side_name := "Left" if side < 0.0 else "Right"
        var upper_arm := _add_bone(side_name + "UpperArm", chest, Vector3(side * 3.05, 2.0, 0.0))
        var lower_arm := _add_bone(side_name + "LowerArm", upper_arm, Vector3(0.0, -4.0, 0.0))
        _add_bone(side_name + "Hand", lower_arm, Vector3(0.0, -3.5, -0.12))
        var upper_leg := _add_bone(side_name + "UpperLeg", pelvis, Vector3(side * 1.25, 0.0, 0.12))
        var lower_leg := _add_bone(side_name + "LowerLeg", upper_leg, Vector3(0.0, -3.25, 0.0))
        _add_bone(side_name + "Foot", lower_leg, Vector3(0.0, -3.25, -0.65))

    # Bone rests are authored above. Explicitly apply them before BoneAttachment3D
    # children update so the limb meshes start at their intended human joints.
    skeleton.reset_bone_poses()
    skeleton.force_update_all_bone_transforms()

func _add_bone(bone_name: String, parent_index: int, local_position: Vector3) -> int:
    var bone_index := skeleton.add_bone(bone_name)
    skeleton.set_bone_parent(bone_index, parent_index)
    skeleton.set_bone_rest(bone_index, Transform3D(Basis.IDENTITY, local_position))
    _bone_indices[bone_name] = bone_index
    return bone_index

func _create_bone_attachment(attachment_name: String, bone_name: String) -> BoneAttachment3D:
    var attachment := BoneAttachment3D.new()
    attachment.name = attachment_name
    attachment.bone_name = bone_name
    skeleton.add_child(attachment)
    return attachment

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
    if not is_instance_valid(skeleton):
        return

    var left_arm_target := 0.0
    var right_arm_target := 0.0
    var left_forearm_target := 0.14
    var right_forearm_target := 0.14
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
        left_forearm_target = 0.24 if sprinting else 0.18
        right_forearm_target = 0.24 if sprinting else 0.18
    elif animation_state == &"jump_start" or animation_state == &"jump_ascending":
        left_arm_target = -0.42
        right_arm_target = -0.42
        left_forearm_target = 0.32
        right_forearm_target = 0.32
        left_leg_target = 0.20
        right_leg_target = 0.20
    elif animation_state == &"jump_falling":
        left_arm_target = 0.30
        right_arm_target = 0.30
        left_forearm_target = 0.38
        right_forearm_target = 0.38
        left_leg_target = -0.16
        right_leg_target = -0.16
    elif animation_state == &"landing":
        left_arm_target = 0.18
        right_arm_target = 0.18
        left_forearm_target = 0.42
        right_forearm_target = 0.42
        left_leg_target = -0.28
        right_leg_target = -0.28
    elif animation_state == &"dead":
        left_arm_target = -0.25
        right_arm_target = 0.25
        left_forearm_target = 0.28
        right_forearm_target = 0.28
        left_leg_target = 0.08
        right_leg_target = -0.08
    elif grounded:
        _idle_phase += delta
        left_arm_target = sin(_idle_phase * 1.3) * 0.018
        right_arm_target = -left_arm_target
        left_forearm_target = 0.14 + sin(_idle_phase * 0.9) * 0.025
        right_forearm_target = left_forearm_target

    var blend := 1.0 - exp(-14.0 * delta)
    _blend_bone_rotation("LeftUpperArm", left_arm_target, blend)
    _blend_bone_rotation("RightUpperArm", right_arm_target, blend)
    _blend_bone_rotation("LeftLowerArm", left_forearm_target, blend)
    _blend_bone_rotation("RightLowerArm", right_forearm_target, blend)
    _blend_bone_rotation("LeftUpperLeg", left_leg_target, blend)
    _blend_bone_rotation("RightUpperLeg", right_leg_target, blend)
    # Keep the boot soles level while the upper legs swing, preventing toe clipping.
    _blend_bone_rotation("LeftFoot", -left_leg_target, blend)
    _blend_bone_rotation("RightFoot", -right_leg_target, blend)
    var breathing := sin(_idle_phase * 1.3) * 0.012 if animation_state == &"idle" else 0.0
    _blend_bone_rotation("Chest", breathing, blend)

func _blend_bone_rotation(bone_name: String, target_angle: float, weight: float) -> void:
    var bone_index := int(_bone_indices.get(bone_name, -1))
    if bone_index < 0:
        return
    var current_rotation := skeleton.get_bone_pose_rotation(bone_index)
    var target_rotation := Quaternion(Vector3.RIGHT, target_angle)
    skeleton.set_bone_pose_rotation(bone_index, current_rotation.slerp(target_rotation, weight))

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
    if label in ["EyeWhite", "Iris", "Pupil"]:
        mesh_instance.add_to_group("survivor_face_details")

func _ellipsoid(label: String, radii: Vector3, at: Vector3, color: Color, parent: Node3D = null) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = label
    var mesh := SphereMesh.new()
    mesh.radius = 1.0
    mesh.height = 2.0
    mesh_instance.mesh = mesh
    mesh_instance.scale = radii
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
    if label in ["Brow", "Mouth"]:
        mesh_instance.add_to_group("survivor_face_details")
    elif label in ["GlovePalm", "GloveThumb", "GloveKnuckleGuard"]:
        mesh_instance.add_to_group("survivor_hand_details")

func _material(color: Color) -> StandardMaterial3D:
    var key := color.to_html()
    if visual_materials.has(key):
        return visual_materials[key]
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.88
    visual_materials[key] = material
    return material

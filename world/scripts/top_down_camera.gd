extends Camera3D

@export_range(1.0, 1000.0, 1.0) var zoom_speed: float = 90.0
@export_range(50.0, 2000.0, 1.0) var min_distance: float = 380.0
@export_range(100.0, 5000.0, 1.0) var max_distance: float = 1200.0
@export_range(35.0, 75.0) var top_down_angle: float = 53.0
@export_range(0.1, 20.0, 0.1) var follow_smoothing: float = 6.0
@export_range(1.0, 30.0, 0.5) var zoom_smoothing: float = 14.0

var focus_point := Vector3.ZERO
var follow_target: Node3D
var distance := 470.0
var target_distance := 470.0
var yaw := 0.0

func _ready() -> void:
    current = true
    add_to_group("world_camera")
    fov = 52.0
    min_distance = maxf(min_distance, 1.0)
    max_distance = maxf(max_distance, min_distance)
    zoom_speed = maxf(zoom_speed, 1.0)
    distance = clampf(distance, min_distance, max_distance)
    target_distance = distance
    if follow_target != null:
        focus_point = follow_target.global_position
    _update_transform()

func _process(delta: float) -> void:
    if is_instance_valid(follow_target):
        var target_point := follow_target.global_position + Vector3(0.0, 6.0, 0.0)
        focus_point = focus_point.lerp(target_point, 1.0 - exp(-follow_smoothing * delta))

    distance = lerpf(distance, target_distance, 1.0 - exp(-zoom_smoothing * delta))

    if Input.is_action_pressed("camera_rotate_left"):
        yaw -= delta * 0.65
    if Input.is_action_pressed("camera_rotate_right"):
        yaw += delta * 0.65
    _update_transform()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            target_distance = maxf(min_distance, target_distance - zoom_speed)
            _update_transform()
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            target_distance = minf(max_distance, target_distance + zoom_speed)
            _update_transform()

func _update_transform() -> void:
    var angle := deg_to_rad(top_down_angle)
    var offset := Vector3(0.0, sin(angle) * distance, cos(angle) * distance)
    global_position = focus_point + offset.rotated(Vector3.UP, yaw)
    look_at(focus_point, Vector3.UP)

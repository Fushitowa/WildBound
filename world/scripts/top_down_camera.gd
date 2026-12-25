extends Camera3D

@export var move_speed: float = 360.0
@export var zoom_speed: float = 90.0
@export var min_distance: float = 380.0
@export var max_distance: float = 1200.0
@export_range(35.0, 75.0) var top_down_angle: float = 53.0
@export var follow_smoothing: float = 6.0

var focus_point := Vector3.ZERO
var follow_target: Node3D
var distance := 470.0
var yaw := 0.0
var overview_mode := false
var exploration_distance := 72.0
var exploration_angle := 68.0

func _ready() -> void:
    current = true
    add_to_group("world_camera")
    fov = 52.0
    far = 3000000.0
    distance = clampf(distance, min_distance, max_distance)
    if follow_target != null and not overview_mode:
        focus_point = follow_target.global_position
    _update_transform()

func _process(delta: float) -> void:
    if follow_target != null:
        var target_point := follow_target.global_position + Vector3(0.0, 6.0, 0.0)
        focus_point = focus_point.lerp(target_point, 1.0 - exp(-follow_smoothing * delta))

    if Input.is_key_pressed(KEY_Q):
        yaw -= delta * 0.65
    if Input.is_key_pressed(KEY_E):
        yaw += delta * 0.65
    _update_transform()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
        overview_mode = not overview_mode
        if overview_mode:
            exploration_distance = distance
            exploration_angle = top_down_angle
            focus_point = Vector3.ZERO
            distance = 1700000.0
            top_down_angle = 88.0
            min_distance = 900000.0
            max_distance = 2500000.0
            zoom_speed = 50000.0
        else:
            if follow_target != null:
                focus_point = follow_target.global_position
            distance = exploration_distance
            top_down_angle = exploration_angle
            min_distance = 12.0
            max_distance = 180000.0
            zoom_speed = 90.0
        _update_transform()

    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            distance = maxf(min_distance, distance - zoom_speed)
            _update_transform()
        elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            distance = minf(max_distance, distance + zoom_speed)
            _update_transform()

func _update_transform() -> void:
    var angle := deg_to_rad(top_down_angle)
    var offset := Vector3(0.0, sin(angle) * distance, cos(angle) * distance)
    global_position = focus_point + offset.rotated(Vector3.UP, yaw)
    look_at(focus_point, Vector3.UP)

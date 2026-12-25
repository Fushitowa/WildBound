extends Camera3D

@export var move_speed: float = 360.0
@export var zoom_speed: float = 90.0
@export var min_distance: float = 500.0
@export var max_distance: float = 1600.0
@export_range(35.0, 75.0) var top_down_angle: float = 53.0

var focus_point := Vector3.ZERO
var distance := 1050.0
var yaw := 0.0

func _ready() -> void:
    current = true
    distance = clampf(distance, min_distance, max_distance)
    _update_transform()

func _process(delta: float) -> void:
    var input := Vector2.ZERO
    input.x = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
    input.y = float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
    if input.length_squared() > 1.0:
        input = input.normalized()

    var forward := Vector3(sin(yaw), 0.0, cos(yaw))
    var right := Vector3(cos(yaw), 0.0, -sin(yaw))
    focus_point += (right * input.x + forward * input.y) * move_speed * delta

    if Input.is_key_pressed(KEY_Q):
        yaw -= delta * 0.65
    if Input.is_key_pressed(KEY_E):
        yaw += delta * 0.65

    _update_transform()

func _unhandled_input(event: InputEvent) -> void:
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

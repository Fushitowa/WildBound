extends Camera3D

## Independent third-person follow camera. Horizontal movement still reads the rig yaw.
@export_range(5.0, 80.0, 1.0) var zoom_speed: float = 18.0
@export_range(20.0, 300.0, 1.0) var min_distance: float = 48.0
@export_range(100.0, 1000.0, 1.0) var max_distance: float = 360.0
@export_range(12.0, 55.0, 1.0) var follow_angle_degrees: float = 24.0
@export_range(0.1, 20.0, 0.1) var follow_smoothing: float = 8.0
@export_range(1.0, 30.0, 0.5) var zoom_smoothing: float = 12.0
@export_range(0.0, 20.0, 0.5) var camera_collision_margin: float = 5.0
@export_range(0.0, 40.0, 0.5) var focus_height: float = 11.0

var focus_point := Vector3.ZERO
var follow_target: Node3D
var distance := 120.0
var target_distance := 120.0
var effective_distance := 120.0
var yaw := 0.0

func _ready() -> void:
	current = true
	add_to_group("world_camera")
	fov = 56.0
	min_distance = maxf(min_distance, 1.0)
	max_distance = maxf(max_distance, min_distance)
	zoom_speed = maxf(zoom_speed, 1.0)
	distance = clampf(distance, min_distance, max_distance)
	target_distance = distance
	effective_distance = distance
	if follow_target != null:
		focus_point = follow_target.global_position + Vector3.UP * focus_height
	_update_transform()

func _process(delta: float) -> void:
	if is_instance_valid(follow_target):
		var target_point := follow_target.global_position + Vector3.UP * focus_height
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
	var angle := deg_to_rad(follow_angle_degrees)
	var offset := Vector3(0.0, sin(angle) * distance, cos(angle) * distance).rotated(Vector3.UP, yaw)
	effective_distance = distance
	if is_inside_tree():
		var query := PhysicsRayQueryParameters3D.create(focus_point, focus_point + offset)
		query.collide_with_areas = false
		query.collide_with_bodies = true
		if follow_target is CollisionObject3D:
			query.exclude = [(follow_target as CollisionObject3D).get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var obstruction_distance: float = focus_point.distance_to(hit["position"]) - camera_collision_margin
			effective_distance = clampf(obstruction_distance, min_distance * 0.45, distance)
		global_position = focus_point + offset.normalized() * effective_distance
		look_at(focus_point, Vector3.UP)

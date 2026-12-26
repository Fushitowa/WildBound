extends VehicleBody3D

## Small arcade-simulation pickup for the playable residential sample.
## Abandoned traffic elsewhere remains static set dressing.
@export var engine_power: float = 24000.0
@export var service_brake: float = 85.0
@export var steering_limit: float = 0.42
@export var steering_response: float = 2.8

var driver_active := false

func _ready() -> void:
	add_to_group("world_obstacles")
	add_to_group("world_vehicles")
	add_to_group("drivable_vehicles")
	mass = 1800.0
	linear_damp = 0.18
	angular_damp = 1.4

func set_driver_active(active: bool) -> void:
	driver_active = active
	if not active:
		engine_force = 0.0
		brake = service_brake
		steering = 0.0

func _physics_process(delta: float) -> void:
	if not driver_active:
		return
	var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var steering_input := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	engine_force = throttle * engine_power
	if absf(throttle) < 0.05:
		brake = service_brake * 0.2
	else:
		brake = 0.0
	if Input.is_action_pressed("jump"):
		brake = service_brake
	steering = move_toward(steering, steering_input * steering_limit, steering_response * delta)

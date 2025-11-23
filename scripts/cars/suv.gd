#Not ising this now since changed to use characterbody3d
extends VehicleBody3D

var max_RPM = 2500
var max_torque = 300
var turn_speed = 3
var turn_amount = 0.3
var max_speed = 280.0 / 3.6
var game_controls = null

func _ready():
	game_controls = get_tree().current_scene.get_node_or_null("GameControls") if get_tree().current_scene.get_node_or_null("GameControls") else get_node_or_null("/root/GameControls")

func _physics_process(delta):
	var keyboard_dir = Input.get_action_strength("Gas") - Input.get_action_strength("Brake")
	var keyboard_steering = Input.get_action_strength("Left") - Input.get_action_strength("Right")
	
	var mobile_dir = 0.0
	var mobile_steering = 0.0
	if game_controls:
		mobile_dir = (1.0 if game_controls.is_accelerating() else 0.0) - (1.0 if game_controls.is_braking() else 0.0)
		mobile_steering = game_controls.get_steering()
	
	var dir = mobile_dir if mobile_dir != 0.0 else keyboard_dir
	var steering_dir = mobile_steering if mobile_steering != 0.0 else keyboard_steering
	var RPM = (abs($wheel_back_left.get_rpm()) + abs($wheel_back_right.get_rpm())) / 2.0
	
	engine_force = (dir * max_torque * (1.0 - RPM / max_RPM)) if (linear_velocity.length() < max_speed or dir < 0) else 0
	steering = lerp(steering, steering_dir * turn_amount, turn_speed * delta)
	brake = 2 if dir == 0 else 0

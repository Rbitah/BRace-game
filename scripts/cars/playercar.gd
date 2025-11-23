extends CharacterBody3D
#https://kidscancode.org/godot_recipes/4.x/3d/3d_sphere_car/index.html
@export var acceleration := 40.0
@export var brake_strength := 60.0
@export var max_speed := 33.0
@export var reverse_speed := 12.0
@export var turn_speed := 3.0
@export var friction := 15.0 

# Smoothing parameters
@export var steering_smoothness := 8.0  
@export var throttle_smoothness := 5.0  
@export var speed_smoothness := 6.0  

var _speed := 0.0
var _target_speed := 0.0  
var _current_steer := 0.0  
var _current_throttle := 0.0  
var game_controls: Node = null

func _ready():
	# Trying to find GameControls node
	game_controls = get_tree().get_root().find_child("GameControls", true, false)
	if game_controls:
		print("PlayerCar using running on phone")
	else:
		print("Using keyboard input")

func _physics_process(delta: float) -> void:
	var throttle_input: float = 0.0
	var steer_input: float = 0.0
	var braking: bool = false
	
	if game_controls and game_controls.has_method("is_accelerating"):
		# Mobile controls (touch screen)
		if game_controls.is_accelerating():
			throttle_input = -1.0  # Forward (Gas)
		if game_controls.is_braking():
			braking = true
		steer_input = game_controls.get_steering()
	
	# Keyboard controls (always available)
	var keyboard_throttle = Input.get_action_strength("Gas")
	var keyboard_steer = Input.get_action_strength("Right") - Input.get_action_strength("Left")
	var keyboard_brake = Input.is_action_pressed("Brake")
	if abs(keyboard_throttle) > 0.01:
		keyboard_throttle = -keyboard_throttle
		
	# Keyboard overrides mobile 
	if abs(keyboard_throttle) > 0.01:
		throttle_input = keyboard_throttle
	if abs(keyboard_steer) > 0.01:
		steer_input = keyboard_steer
	if keyboard_brake:
		braking = true
	
	_current_steer = lerp(_current_steer, steer_input, steering_smoothness * delta)
	
	_current_throttle = lerp(_current_throttle, throttle_input, throttle_smoothness * delta)
	
	# Calculate target speed
	var desired_target := 0.0
	if _current_throttle > 0.01:
		desired_target = max_speed * _current_throttle
	elif _current_throttle < -0.01:
		desired_target = -max_speed * abs(_current_throttle)
	
	#Acceleration
	if abs(_current_throttle) > 0.01:
		_target_speed = move_toward(_target_speed, desired_target, acceleration * delta)
	else:
		_target_speed = move_toward(_target_speed, 0, friction * delta)
	
	#Break
	if braking:
		_target_speed = move_toward(_target_speed, 0, brake_strength * 2 * delta)
	
	_speed = lerp(_speed, _target_speed, speed_smoothness * delta)
	
	# Apply smooth steering
	var turn_rate: float = _current_steer * turn_speed * (abs(_speed) / max_speed)
	rotate_y(-turn_rate * delta)
	
	# Update velocity
	var forward := -global_transform.basis.z
	velocity.x = forward.x * _speed
	velocity.z = forward.z * _speed
	
	# Handle gravity
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	else:
		velocity.y = 0
	
	move_and_slide()

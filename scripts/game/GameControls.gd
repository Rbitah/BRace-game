extends CanvasLayer
#https://github.com/MarcoFazioRandom/Virtual-Joystick-Godot
# Joystick variables
var joystick_center: Vector2
var joystick_radius: float = 128.0
var joystick_is_pressed: bool = false
var steering_input: float = 0.0
var return_speed: float = 20.0      # Faster return to center
var steering_sensitivity: float = 0.6
var steering_smoothing: float = 12.0
var dead_zone: float = 0.1

# Mouse variables
var mouse_steering_active: bool = false
var mouse_last_x: float = 0.0
var mouse_steering_sensitivity: float = 0.01  # Degrees to steering ratio
var use_keyboard_for_throttle: bool = true  # Use W/S keys for throttle

# Button states
var accelerate_pressed: bool = false
var brake_pressed: bool = false

#Nodes
@onready var joystick_pad = $UI/Joystick/JoystickPad
@onready var joystick_button = $UI/Joystick/JoystickButton
@onready var accelerate_button = $UI/AccelerateButton
@onready var brake_button = $UI/BrakeButton

func _ready():
	await get_tree().process_frame
	# Calculate center
	var pad_size = joystick_pad.size * joystick_pad.scale
	joystick_center = joystick_pad.global_position + pad_size / 2
	joystick_radius = (pad_size.x / 2) * 0.8 
	
	accelerate_button.pressed.connect(_on_accelerate_pressed)
	accelerate_button.released.connect(_on_accelerate_released)
	brake_button.pressed.connect(_on_brake_pressed)
	brake_button.released.connect(_on_brake_released)

func _process(delta):
	#return center
	if not joystick_is_pressed:
		#reset steering
		steering_input = lerp(steering_input, 0.0, delta * return_speed)
		
		if abs(steering_input) < dead_zone:
			steering_input = 0.0
		
		#reset visual position
		if steering_input == 0.0:
			var button_size = joystick_button.size * joystick_button.scale
			var target_pos = joystick_center - button_size / 2
			joystick_button.global_position = target_pos

func _input(event):
	# Handle keyboard throttle input
	if use_keyboard_for_throttle:
		if event is InputEventKey:
			if event.keycode == KEY_W:
				accelerate_pressed = event.pressed
			elif event.keycode == KEY_S:
				brake_pressed = event.pressed

	# Handle touch/joystick input
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		var touch_pos = event.position
		var distance_from_center = touch_pos.distance_to(joystick_center)

		# Check if clicking on accelerate or brake buttons
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if _is_point_in_button(touch_pos, accelerate_button):
				accelerate_pressed = event.pressed
				return
			elif _is_point_in_button(touch_pos, brake_button):
				brake_pressed = event.pressed
				return

		# big touch area for easier activation
		if distance_from_center <= joystick_radius * 2.0:
			if event.pressed:
				joystick_is_pressed = true
				mouse_steering_active = false  # Disable mouse steering when joystick active
				_update_joystick(touch_pos)
			else:
				joystick_is_pressed = false
		elif not event.pressed and joystick_is_pressed:
			# Release joystick
			joystick_is_pressed = false
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			# Mouse button outside joystick area - activate mouse steering
			if event.pressed:
				mouse_steering_active = true
				mouse_last_x = event.position.x
			else:
				mouse_steering_active = false

	elif event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask == MOUSE_BUTTON_MASK_LEFT):
		if joystick_is_pressed:
			_update_joystick(event.position)
		elif mouse_steering_active:
			_update_mouse_steering(event.position)

func _update_joystick(touch_pos: Vector2):
	var direction = touch_pos - joystick_center
	var distance = direction.length()

	# Clamp
	if distance > joystick_radius:
		direction = direction.normalized() * joystick_radius

	#Update position
	var button_size = joystick_button.size * joystick_button.scale
	joystick_button.global_position = joystick_center + direction - button_size / 2

	#steering (-1 = left, 1 = right)
	var normalized = clamp(direction.x / joystick_radius, -1.0, 1.0)
	
	#dead zone
	if abs(normalized) < dead_zone:
		normalized = 0.0
	
	var target_steering = normalized * steering_sensitivity
	
	# Smooth steering
	steering_input = lerp(steering_input, target_steering, get_process_delta_time() * steering_smoothing)

func _update_mouse_steering(mouse_pos: Vector2):
	var delta_x = mouse_pos.x - mouse_last_x
	mouse_last_x = mouse_pos.x

	# Convert mouse movement to steering input
	# Positive delta = move right, negative delta = move left
	var target_steering = clamp(delta_x * mouse_steering_sensitivity, -1.0, 1.0)

	# Apply dead zone
	if abs(target_steering) < dead_zone:
		target_steering = 0.0

	# Smooth steering
	steering_input = lerp(steering_input, target_steering, get_process_delta_time() * steering_smoothing)

func _is_point_in_button(point: Vector2, button: TouchScreenButton) -> bool:
	# Get button's texture size and transform
	var texture = button.texture_normal
	if not texture:
		return false
	
	var texture_size = texture.get_size() * button.scale
	var button_rect = Rect2(button.position, texture_size)
	
	return button_rect.has_point(point)

func _on_accelerate_pressed():
	accelerate_pressed = true

func _on_accelerate_released():
	accelerate_pressed = false

func _on_brake_pressed():
	brake_pressed = true

func _on_brake_released():
	brake_pressed = false

func get_steering() -> float:
	return steering_input

func is_accelerating() -> bool:
	return accelerate_pressed

func is_braking() -> bool:
	return brake_pressed

func get_throttle() -> float:
	if accelerate_pressed:
		return 1.0  # Forward
	elif brake_pressed:
		return -1.0  # Brake
	else:
		return 0.0

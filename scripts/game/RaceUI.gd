extends Control

# UI Elements
@onready var speed_label = $HBoxContainer/VBoxContainer/SpeedPanel/SpeedLabel
@onready var position_label = $HBoxContainer/VBoxContainer3/PositionPanel/PositionLabel
@onready var lap_label = $HBoxContainer/VBoxContainer2/LapPanel/LapLabel
@onready var lap_time_label = $HBoxContainer/VBoxContainer2/LapPanel/LapTimeLabel
@onready var elapsed_time_label = $HBoxContainer/VBoxContainer4/GameTime/ElapsedTime
@onready var countdown_label = $CountdownLabel

# Game Over UI Elements
@onready var game_over_panel = $GameOverPanel
@onready var game_over_total_laps = $GameOverPanel/MarginContainer/VBoxContainer/StatsContainer/TotalLapsLabel
@onready var replay_button = $GameOverPanel/MarginContainer/VBoxContainer/ButtonsContainer/ReplayButton
@onready var back_button = $GameOverPanel/MarginContainer/VBoxContainer/ButtonsContainer/BackButton

# Player reference
var player_vehicle: Node3D = null

# Position tracking
var ai_cars: Array = []
var race_path: Path3D = null
var player_position: int = 1
var total_racers: int = 1

# Lap tracking (for UI display only)
var current_lap: int = 0
var total_laps: int = 3
var lap_start_time: float = 0.0
var race_started: bool = false
var race_start_time: float = 0.0

# Multi-lap position tracking (internal use only - doesn't affect player UI)
var ai_car_laps: Dictionary = {}  # Track each AI car's lap count
var ai_car_last_progress: Dictionary = {}  # Track last progress to detect wraparound
var player_laps_internal: int = 0  # Track player laps using wraparound for position calc
var player_last_progress: float = 0.0  # Track last progress for wraparound detection

# Lap security & validation
var last_lap_time: float = 0.0  # Track time of last lap completion
var MIN_LAP_TIME: float = 5.0  # Minimum seconds required to complete a lap
var MIN_FORWARD_SPEED: float = 2.0  # Minimum km/h to count as forward motion
var PROGRESS_JUMP_THRESHOLD: float = 0.4  # Max allowed progress jump (40%)
var last_valid_progress: Dictionary = {}  # Track last valid progress for each car
var ai_car_checkpoint_passed: Dictionary = {}  # Track if AI passed required progress points

func _ready():
	# Hide game over panel initially
	game_over_panel.visible = false

	# Connect button signals
	replay_button.pressed.connect(_on_replay_pressed)
	back_button.pressed.connect(_on_back_pressed)

	# Wait for scene to be fully loaded before finding nodes
	await get_tree().process_frame
	await get_tree().process_frame
	
	# Find the player vehicle
	find_player_vehicle()
	connect_lap_trigger()
	find_ai_cars()
	find_race_path()

	# Prepare race start
	if countdown_label:
		countdown_label.countdown_finished.connect(_on_countdown_finished)
		countdown_label.start_countdown()
	else:
		# If no countdown label, just start immediately
		start_race()

func find_player_vehicle():
	# First try to find by group (most reliable)
	var players = get_tree().get_nodes_in_group("player")
	for node in players:
		if node is VehicleBody3D or node is CharacterBody3D:
			player_vehicle = node
			break
	
	# Try to find by name if group search failed
	if not player_vehicle:
		player_vehicle = get_tree().get_root().find_child("SUV", true, false)

	# Last resort: find the city_buildings node and get its player_car
	if not player_vehicle:
		var city_buildings = get_tree().get_root().find_child("CityBuildings", true, false)
		if city_buildings and "player_car" in city_buildings and city_buildings.player_car != null:
			player_vehicle = city_buildings.player_car

	if player_vehicle:
		player_vehicle.set_physics_process(false)
	else:
		print("Player vehicle not found!")
	
func connect_lap_trigger():
	var lap_trigger = get_tree().get_root().find_child("LapTrigger", true, false)
	if lap_trigger:
		lap_trigger.lap_completed.connect(complete_lap)

func find_ai_cars():
	ai_cars = get_tree().get_nodes_in_group("ai_cars")
	total_racers = ai_cars.size() + 1  # AI cars + player
	
	for ai_car in ai_cars:
		ai_car_laps[ai_car] = 0
		ai_car_last_progress[ai_car] = 0.0
		last_valid_progress[ai_car] = 0.0
		ai_car_checkpoint_passed[ai_car] = false

func find_race_path():
	race_path = get_tree().get_root().find_child("Path3D", true, false)
	if race_path:
		print("Found race path")
	else:
		print("Race path not found!")

func _process(_delta):
	if player_vehicle and is_instance_valid(player_vehicle):
		update_speed()
	
	if race_started:
		update_lap_time()
		update_elapsed_time()
		update_position()

func update_speed():
	if not player_vehicle or not is_instance_valid(player_vehicle):
		return
	
	var velocity: Vector3
	if player_vehicle is VehicleBody3D:
		velocity = player_vehicle.linear_velocity
	elif player_vehicle is CharacterBody3D:
		velocity = player_vehicle.velocity
	else:
		return
	
	var speed_mps = velocity.length()
	var speed_kmh = speed_mps * 3.6
	speed_label.text = "%d KM/H" % int(speed_kmh)

func update_lap_time():
	var current_time = Time.get_ticks_msec() / 1000.0
	var elapsed = current_time - lap_start_time
	lap_time_label.text = "Time: %s" % format_time(elapsed)

func update_elapsed_time():
	var current_time = Time.get_ticks_msec() / 1000.0
	var elapsed = current_time - race_start_time
	var mins = int(elapsed / 60)
	var secs = int(elapsed) % 60
	elapsed_time_label.text = "%02d:%02d" % [mins, secs]

func update_lap_display():
	lap_label.text = "Lap %d / %d" % [current_lap, total_laps]

func update_position():
	if not player_vehicle or not race_path:
		if not player_vehicle:
			print(" player vehicle found for position update")
		if not race_path:
			print("No race path found for position update")
		return

	if ai_cars.is_empty():
		position_label.text = "1st / 1"
		return

	# Calculate player progress
	var player_progress = calculate_total_progress(player_vehicle)

	#Count how many AI cars are ahead of Players car
	var cars_ahead = 0
	var valid_ai_count = 0
	for ai_car in ai_cars:
		if not is_instance_valid(ai_car):
			continue
		valid_ai_count += 1
		var ai_progress = calculate_total_progress(ai_car)

		if ai_progress < player_progress:
			cars_ahead += 1

	player_position = cars_ahead + 1
	total_racers = valid_ai_count + 1
	position_label.text = get_position_suffix(player_position) + " / %d" % total_racers

func is_valid_lap_completion(vehicle: Node3D, current_progress: float, last_progress: float, path_length: float) -> bool:
	var current_time = Time.get_ticks_msec() / 1000.0

	var time_since_last_lap = current_time - last_lap_time
	if time_since_last_lap < MIN_LAP_TIME:
		print("CHEATING DETECTED")
		return false

	var progress_jump = abs(current_progress - last_progress)
	if progress_jump > path_length * PROGRESS_JUMP_THRESHOLD:
		return false

	if vehicle == player_vehicle:
		var velocity: Vector3
		if vehicle is VehicleBody3D:
			velocity = vehicle.linear_velocity
		elif vehicle is CharacterBody3D:
			velocity = vehicle.velocity
		else:
			return true  
			
		var speed_mps = velocity.length()
		var speed_kmh = speed_mps * 3.6

		#moving forward to complete lap
		if speed_kmh < MIN_FORWARD_SPEED:
			return false

		var forward_direction = vehicle.global_transform.basis.z
		var forward_speed = velocity.dot(forward_direction)
		if forward_speed < 0:  # Moving backwards
			print("Player moving backwards")
			return false

	if vehicle in ai_car_checkpoint_passed:
		if current_progress < 0.5 * path_length:
			if not ai_car_checkpoint_passed[vehicle]:
				return false
		else:
			ai_car_checkpoint_passed[vehicle] = true

	last_lap_time = current_time
	return true

func calculate_total_progress(vehicle) -> float:
	var path_progress = calculate_path_offset(vehicle.global_position)
	var path_length = 0.0
	if race_path and race_path.curve:
		path_length = race_path.curve.get_baked_length()

	if vehicle in ai_car_last_progress:
		var last_progress = ai_car_last_progress[vehicle]

		if path_length > 0 and path_progress < last_progress and (last_progress - path_progress) > path_length / 2.0:
			# VALIDATE before counting lap
			if is_valid_lap_completion(vehicle, path_progress, last_progress, path_length):
				ai_car_laps[vehicle] += 1
			else:
				print("REJECT)" % [vehicle.name])

		ai_car_last_progress[vehicle] = path_progress

		return (ai_car_laps[vehicle] * path_length) + path_progress

	if path_length > 0 and path_progress < player_last_progress and (player_last_progress - path_progress) > path_length / 2.0:
		# VALIDATE
		if is_valid_lap_completion(vehicle, path_progress, player_last_progress, path_length):
			player_laps_internal += 1
		else:
			print("Player lap REJECTED")

	player_last_progress = path_progress
	
	#TOTAL PROGRESS
	return (player_laps_internal * path_length) + path_progress

func calculate_path_offset(pos: Vector3) -> float:
	# Calculate the closest point
	if not race_path or not race_path.curve:
		return 0.0

	# Get the path's global transform
	var path_global_transform = race_path.global_transform
	var local_position = path_global_transform.affine_inverse() * pos

	var closest_offset = race_path.curve.get_closest_offset(local_position)
	return closest_offset

func get_position_suffix(pos: int) -> String:
	match pos:
		1:
			return "1st"
		2:
			return "2nd"
		3:
			return "3rd"
		_:
			return "%dth" % pos

func complete_lap():
	if not race_started:
		return

	var current_time = Time.get_ticks_msec() / 1000.0
	var _lap_time = current_time - lap_start_time

	if current_lap < total_laps:
		current_lap += 1
		lap_start_time = current_time
		update_lap_display()
	else:
		race_started = false
		show_game_over_screen()

func format_time(seconds: float) -> String:
	var mins = int(seconds / 60)
	var secs = int(seconds) % 60
	var millis = int((seconds - int(seconds)) * 100)
	return "%02d:%02d:%02d" % [mins, secs, millis]

func reset_race():
	current_lap = 1
	lap_start_time = Time.get_ticks_msec() / 1000.0
	race_started = true
	update_lap_display()

func show_game_over_screen():
	if player_vehicle:
		player_vehicle.set_physics_process(false)
	
	var total_time = Time.get_ticks_msec() / 1000.0 - race_start_time
	game_over_total_laps.text = "Completed %d Laps" % total_laps
	game_over_total_laps.text += "\nTotal Time: " + format_time(total_time)

	var position_text = get_position_suffix(player_position) + " Place - %d / %d" % [player_position, total_racers]
	game_over_total_laps.text += "\nFinal Position: " + position_text

	game_over_panel.visible = true

func _on_countdown_finished():
	start_race()

func start_race():
	race_started = true
	race_start_time = Time.get_ticks_msec() / 1000.0
	lap_start_time = race_start_time
	current_lap = 1
	update_lap_display()
	if player_vehicle:
		player_vehicle.set_physics_process(true)
	
	# Start background music
	var music = get_node_or_null("/root/CityBuildings/BackgroundMusic")
	if music:
		music.play()

func _on_replay_pressed():
	var city_buildings = get_tree().get_root().find_child("CityBuildings", true, false)
	if city_buildings and city_buildings.has_method("restart_race"):
		city_buildings.restart_race()

func _on_back_pressed():
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")

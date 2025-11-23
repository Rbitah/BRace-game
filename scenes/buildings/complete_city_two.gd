extends Node3D

@onready var roads = $CityTwoRoads
@onready var player_car_spawn = $SUV

var race_started: bool = false
var player_car = null

func _ready():
	_spawn_selected_car()
	
	
func _spawn_selected_car():
	# Get selected car
	var selected_car = GameState.get_selected_car()
	
	if selected_car.is_empty():
		
		player_car = player_car_spawn
		return
	
	
	# Get the spawn position (From fiexed car SUV)
	var spawn_transform = player_car_spawn.global_transform
	player_car_spawn.queue_free()
	
	# Load selected car
	var car_scene = load(selected_car.model_path)
	if car_scene:
		player_car = car_scene.instantiate()
		player_car.name = "SUV"  
		add_child(player_car)
		
		# Selected car's position and rotation
		player_car.global_transform = spawn_transform
		
		# Add to player for Raceui to use it
		player_car.add_to_group("player")
		
func start_countdown():
	await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(1.0).timeout
	race_started = true

func restart_race():
	# Reload
	get_tree().reload_current_scene()

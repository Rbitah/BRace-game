extends Node3D

@onready var roads = $CityJoinedRoads
@onready var player_car_spawn = $SUV
var race_started: bool = false
var player_car = null

func _ready():
	_spawn_selected_car()

func _spawn_selected_car():
	var selected_car = GameState.get_selected_car()
	if not selected_car or selected_car.is_empty() or not selected_car.has("model_path"): player_car = player_car_spawn; return
	var spawn_transform = player_car_spawn.global_transform
	player_car_spawn.queue_free()
	var car_scene = load(selected_car.model_path)
	if car_scene:
		player_car = car_scene.instantiate()
		player_car.name = "PlayerCar"
		add_child(player_car)
		player_car.global_transform = spawn_transform
		if not player_car.is_in_group("player"): player_car.add_to_group("player")
	else: player_car = player_car_spawn

func start_countdown():
	for i in 4: await get_tree().create_timer(1.0).timeout
	race_started = true

func restart_race():
	get_tree().reload_current_scene()

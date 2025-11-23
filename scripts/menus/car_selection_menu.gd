extends Control

@onready var car_name_label = $MarginContainer/VBoxContainer/CarInfoPanel/CarNameLabel
@onready var speed_label = $MarginContainer/VBoxContainer/CarInfoPanel/StatsContainer/SpeedLabel
@onready var acceleration_label = $MarginContainer/VBoxContainer/CarInfoPanel/StatsContainer/AccelerationLabel
@onready var handling_label = $MarginContainer/VBoxContainer/CarInfoPanel/StatsContainer/HandlingLabel
@onready var car_preview = $MarginContainer/VBoxContainer/ContentHBox/CarPreviewContainer/SubViewportContainer/SubViewport/CarPreview3D
@onready var select_button = $MarginContainer/VBoxContainer/NavigationContainer/SelectButton
@onready var previous_button = $MarginContainer/VBoxContainer/ContentHBox/PreviousButton
@onready var next_button = $MarginContainer/VBoxContainer/ContentHBox/NextButton
@onready var button_click_sound = $ButtonClickSound

var current_car_index: int = 0
var available_cars: Array = []
var preview_car_instance = null

func _ready():
	#Get available cars
	available_cars = GameState.get_available_cars()
	
	#signals
	select_button.pressed.connect(_on_select_button_pressed)
	previous_button.pressed.connect(_on_previous_button_pressed)
	next_button.pressed.connect(_on_next_button_pressed)
	
	#Display first car
	_display_car(0)

func _on_select_button_pressed():
	if button_click_sound:
		button_click_sound.play()
	
	# Save selected car to GameState
	var selected_car = available_cars[current_car_index]
	GameState.set_selected_car_by_id(selected_car.id)
	
	get_tree().change_scene_to_file("res://scenes/menus/level_selection_menu.tscn")

func _on_previous_button_pressed():
	if button_click_sound:
		button_click_sound.play()
	current_car_index -= 1
	if current_car_index < 0:
		current_car_index = available_cars.size() - 1
	_display_car(current_car_index)

func _on_next_button_pressed():
	if button_click_sound:
		button_click_sound.play()
	current_car_index += 1
	if current_car_index >= available_cars.size():
		current_car_index = 0
	_display_car(current_car_index)

func _display_car(car_index: int):
	if car_index < 0 or car_index >= available_cars.size():
		return
	
	current_car_index = car_index
	var car = available_cars[car_index]
	
	# Update UI
	car_name_label.text = car.name
	speed_label.text = "Speed: %.0f" % car.stats.speed
	acceleration_label.text = "Acceleration: %.0f" % car.stats.acceleration
	handling_label.text = "Handling: %.0f" % car.stats.handling
	
	#3D car preview
	_load_car_preview(car)

func _load_car_preview(car: Dictionary):
	if preview_car_instance:
		preview_car_instance.queue_free()
	
	#instanciate the car
	var car_scene = load(car.model_path)
	if car_scene:
		preview_car_instance = car_scene.instantiate()
		car_preview.add_child(preview_car_instance)
		
		#spin the car/previewing
		var tween = create_tween()
		tween.set_loops()
		tween.tween_property(preview_car_instance, "rotation:y", TAU, 4.0)

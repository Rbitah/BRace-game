extends Node
#https://docs.godotengine.org/en/stable/tutorials/scripting/singletons_autoload.html
#https://forum.godotengine.org/t/autoload-resource-singleton-for-keeping-and-saving-game-state/78981

# Global game state
var selected_car: Dictionary = {}
var selected_level: Dictionary = {}
var player_name: String = "Player"
var race_settings: Dictionary = {
	"laps": 3,
	"difficulty": "Medium",
	"opponents": 3
}

# Car database - all 5 cars using SUV model for now
var available_cars: Array = [
	{
		"id": 1,
		"name": "Van Sprinter",
		"model_path": "res://scenes/vehicles/van_sprinter.tscn",
		"color": Color(1.0, 0.2, 0.2),  # Red
		"stats": {
			"speed": 95.0,
			"acceleration": 85.0,
			"handling": 70.0
		}
	},
	{
		"id": 2,
		"name": "SUV",
		"model_path": "res://scenes/vehicles/suvplayer.tscn",
		"color": Color(0.2, 0.5, 1.0),  # Blue
		"stats": {
			"speed": 85.0,
			"acceleration": 90.0,
			"handling": 80.0
		}
	},
	{
		"id": 3,
		"name": "Sedan Booster",
		"model_path": "res://scenes/vehicles/sedan.tscn",
		"color": Color(0.1, 0.1, 0.1),  # Black
		"stats": {
			"speed": 80.0,
			"acceleration": 80.0,
			"handling": 95.0
		}
	},
	{
		"id": 4,
		"name": "F1 Thunder",
		"model_path": "res://scenes/vehicles/f_1_race_car.tscn",
		"color": Color(1.0, 0.8, 0.0),  # Yellow
		"stats": {
			"speed": 90.0,
			"acceleration": 75.0,
			"handling": 85.0
		}
	},
	{
		"id": 5,
		"name": "Hatch Back Sports",
		"model_path": "res://scenes/vehicles/hatch_back_sports.tscn",
		"color": Color(0.2, 0.9, 0.3),  # Green
		"stats": {
			"speed": 88.0,
			"acceleration": 88.0,
			"handling": 88.0
		}
	}
]

func get_available_cars() -> Array:
	return available_cars

func set_selected_car_by_id(car_id: int):
	for car in available_cars:
		if car.id == car_id:
			selected_car = car.duplicate(true)
			return
	
func set_selected_car(car_name: String, model_path: String, stats: Dictionary):
	selected_car = {
		"name": car_name,
		"model_path": model_path,
		"speed": stats.get("speed", 80.0),
		"acceleration": stats.get("acceleration", 80.0),
		"handling": stats.get("handling", 80.0)
	}
	
func get_selected_car() -> Dictionary:
	# If no car selected, default to first car
	if selected_car.is_empty():
		set_selected_car_by_id(1)
	return selected_car

func clear_selected_car():
	selected_car = {}

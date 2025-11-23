extends Control

@onready var level_name_label = $MarginContainer/VBoxContainer/LevelInfoPanel/LevelNameLabel
@onready var difficulty_label = $MarginContainer/VBoxContainer/LevelInfoPanel/StatsContainer/DifficultyLabel
@onready var laps_label = $MarginContainer/VBoxContainer/LevelInfoPanel/StatsContainer/LapsLabel
@onready var description_label = $MarginContainer/VBoxContainer/LevelInfoPanel/StatsContainer/DescriptionLabel
@onready var level_number_label = $MarginContainer/VBoxContainer/ContentHBox/LevelPreviewContainer/LevelPreviewPanel/LevelNumberLabel
@onready var previous_button = $MarginContainer/VBoxContainer/ContentHBox/PreviousButton
@onready var next_button = $MarginContainer/VBoxContainer/ContentHBox/NextButton
@onready var select_button = $MarginContainer/VBoxContainer/NavigationContainer/SelectButton
@onready var button_click_sound = $ButtonClickSound

var current_level_index: int = 0
var levels: Array = [
	{"id": 1, "name": "City Circuit", "description": "Race through the bustling city streets", "scene_path": "res://scenes/buildings/city_buildings.tscn", "difficulty": "Easy", "laps": 3},
	{"id": 2, "name": "Mixed Region", "description": "Navigate tight corners in downtown", "scene_path": "res://scenes/buildings/complete_city_two.tscn", "difficulty": "Medium", "laps": 3}
]

func _ready():
	previous_button.pressed.connect(_on_previous_button_pressed)
	next_button.pressed.connect(_on_next_button_pressed)
	select_button.pressed.connect(_on_select_button_pressed)
	_display_level(0)

func _on_previous_button_pressed():
	if button_click_sound: button_click_sound.play()
	current_level_index = (current_level_index - 1 + levels.size()) % levels.size()
	_display_level(current_level_index)

func _on_next_button_pressed():
	if button_click_sound: button_click_sound.play()
	current_level_index = (current_level_index + 1) % levels.size()
	_display_level(current_level_index)

func _display_level(level_index: int):
	if level_index < 0 or level_index >= levels.size(): return
	current_level_index = level_index
	var level = levels[level_index]
	level_name_label.text = level.name
	difficulty_label.text = "Difficulty: " + level.difficulty
	laps_label.text = "Laps: %d" % level.laps
	description_label.text = level.description
	level_number_label.text = "%02d" % (level_index + 1)
	var colors = {"Easy": Color(0.4, 1, 0.4), "Medium": Color(1, 0.8, 0.2), "Hard": Color(1, 0.3, 0.3)}
	difficulty_label.add_theme_color_override("font_color", colors.get(level.difficulty, Color.WHITE))

func _on_select_button_pressed():
	if button_click_sound: button_click_sound.play()
	GameState.selected_level = levels[current_level_index]
	var tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(select_button, "scale", Vector2(0.95, 0.95), 0.1)
	tween.tween_property(select_button, "scale", Vector2(1.0, 1.0), 0.1)
	await get_tree().create_timer(0.2).timeout

	# Fade out transition
	var fade_tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fade_tween.tween_property(self, "modulate", Color(1, 1, 1, 0), 0.5)
	await fade_tween.finished

	get_tree().change_scene_to_file(levels[current_level_index].scene_path)

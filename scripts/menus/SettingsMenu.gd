extends Control

# Signal for when the settings menu closes
signal settings_closed

@onready var back_button = $MainContainer/VBoxContainer/ButtonsContainer/BackButton
@onready var apply_button = $MainContainer/VBoxContainer/ButtonsContainer/ApplyButton
@onready var master_slider = $MainContainer/VBoxContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MasterVolume/HSlider
@onready var master_value_label = $MainContainer/VBoxContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MasterVolume/ValueLabel
@onready var music_slider = $MainContainer/VBoxContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MusicVolume/HSlider
@onready var music_value_label = $MainContainer/VBoxContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/MusicVolume/ValueLabel
@onready var sfx_slider = $MainContainer/VBoxContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/SFXVolume/HSlider
@onready var sfx_value_label = $MainContainer/VBoxContainer/SettingsPanel/MarginContainer/VBoxContainer/AudioSection/SFXVolume/ValueLabel
@onready var fullscreen_check = $MainContainer/VBoxContainer/SettingsPanel/MarginContainer/VBoxContainer/VideoSection/Fullscreen/CheckButton

func _ready():
	# Connect slider signals
	master_slider.value_changed.connect(_on_master_volume_changed)
	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	
	back_button.mouse_entered.connect(_on_button_hover.bind(back_button))
	apply_button.mouse_entered.connect(_on_button_hover.bind(apply_button))
	
	back_button.grab_focus()
	
	# Load current settings
	load_settings()


func load_settings():
	fullscreen_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func _on_master_volume_changed(value: float):
	master_value_label.text = str(int(value)) + "%"

func _on_music_volume_changed(value: float):
	music_value_label.text = str(int(value)) + "%" 


func _on_sfx_volume_changed(value: float):
	sfx_value_label.text = str(int(value)) + "%"
	
func _on_button_hover(button: Button):
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(button, "scale", Vector2(1.05, 1.05), 0.2)
	
	# Reset scale when mouse exits
	if not button.mouse_exited.is_connected(_on_button_exit.bind(button)):
		button.mouse_exited.connect(_on_button_exit.bind(button))


func _on_button_exit(button: Button):
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(button, "scale", Vector2.ONE, 0.2)


func _on_back_button_pressed():
	settings_closed.emit()
	queue_free()  

func _on_apply_button_pressed():
	# Apply settings
	if fullscreen_check.button_pressed:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

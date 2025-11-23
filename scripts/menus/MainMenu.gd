extends Control

# UI References
@onready var play_button = $MainContainer/PlayButton
@onready var settings_button = $MainContainer/SettingsButton
@onready var quit_button = $MainContainer/QuitButton
@onready var animation_player = $AnimationPlayer
@onready var button_click_sound = $ButtonClickSound

func _ready():
	# Connect button signals
	play_button.pressed.connect(_on_play_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	
	# Connect hover effects
	play_button.mouse_entered.connect(_on_button_hover.bind(play_button))
	settings_button.mouse_entered.connect(_on_button_hover.bind(settings_button))
	quit_button.mouse_entered.connect(_on_button_hover.bind(quit_button))
	
	play_button.mouse_exited.connect(_on_button_unhover.bind(play_button))
	settings_button.mouse_exited.connect(_on_button_unhover.bind(settings_button))
	quit_button.mouse_exited.connect(_on_button_unhover.bind(quit_button))

	# Set initial focus
	play_button.grab_focus()
	
	# Play animation
	if animation_player:
		animation_player.play("fade_in")

func _on_button_hover(button: Button):
	# Smooth scale animation on hover
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(button, "scale", Vector2(1.05, 1.05), 0.3)
	
func _on_button_unhover(button: Button):
	# Return to normal scale
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(button, "scale", Vector2(1.0, 1.0), 0.2)

func _on_play_pressed():
	# Play button sound
	if button_click_sound:
		button_click_sound.play()
	
	# Play button click animation
	_animate_button_click(play_button)
	
	# Wait for animation then transition
	await get_tree().create_timer(0.2).timeout
	
	# Transition to car selection menu
	var tween = create_tween()
	tween.tween_property($MainContainer, "modulate:a", 0.0, 0.3)
	await tween.finished
	
	get_tree().change_scene_to_file("res://scenes/menus/car_selection_menu.tscn")

func _on_settings_pressed():
	# Play button click sound
	if button_click_sound:
		button_click_sound.play()
	
	# Play button click animation
	_animate_button_click(settings_button)
	await get_tree().create_timer(0.2).timeout
	
	# Open settings as overlay or change scene
	var settings_scene = preload("res://scenes/menus/settings_menu.tscn")
	var settings_instance = settings_scene.instantiate()
	add_child(settings_instance)

	# Disable main menu buttons while settings is open
	play_button.disabled = true
	settings_button.disabled = true
	quit_button.disabled = true

	# Connect to settings closed signal
	if settings_instance.has_signal("settings_closed"):
		settings_instance.settings_closed.connect(_on_settings_closed)

func _on_settings_closed():
	# Re-enable buttons
	play_button.disabled = false
	settings_button.disabled = false
	quit_button.disabled = false
	play_button.grab_focus()

func _on_quit_pressed():
	# Play button click sound
	if button_click_sound:
		button_click_sound.play()
	
	# Play button click animation
	_animate_button_click(quit_button)
	
	# Fade out animation
	var tween = create_tween()
	tween.tween_property($MainContainer, "modulate:a", 0.0, 0.4)
	await tween.finished
	
	# Quit the game
	get_tree().quit()

func _animate_button_click(button: Button):
	# Quick press-down animation
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(button, "scale", Vector2(0.95, 0.95), 0.1)
	tween.tween_property(button, "scale", Vector2(1.0, 1.0), 0.1)

func _input(event):
	if event.is_action_pressed("ui_cancel"):
		_on_quit_pressed()

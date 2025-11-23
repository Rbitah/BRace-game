extends Label

signal countdown_finished

@export var countdown_start: int = 3
@export var show_go_text: bool = true
var current_count: int
var counting_down: bool = false

func _ready():
	hide()

func start_countdown():
	current_count = countdown_start
	counting_down = true
	show()
	text = str(current_count)
	countdown_step()

func countdown_step():
	if current_count > 0:
		text = str(current_count)
		await get_tree().create_timer(1.0).timeout
		current_count -= 1
		countdown_step()
	else:
		if show_go_text: text = "GO!"; await get_tree().create_timer(1.0).timeout
		hide()
		counting_down = false
		emit_signal("countdown_finished")

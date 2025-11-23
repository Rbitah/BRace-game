extends Area3D

signal lap_completed

var player_passed: bool = false
var last_lap_trigger_time: float = 0.0
var MIN_TRIGGER_INTERVAL: float = 5.0

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D):
	if body is CharacterBody3D and not body.is_in_group("ai_cars") and not player_passed:
		var current_time = Time.get_ticks_msec() / 1000.0
		var time_since_last = current_time - last_lap_trigger_time
		if time_since_last < MIN_TRIGGER_INTERVAL: return
		if body.velocity.length() * 3.6 < 2.0: return
		if body.velocity.dot(body.global_transform.basis.z) < 0: return
		player_passed = true
		last_lap_trigger_time = current_time
		emit_signal("lap_completed")

func _on_body_exited(body: Node3D):
	if body is CharacterBody3D and not body.is_in_group("ai_cars"): player_passed = false

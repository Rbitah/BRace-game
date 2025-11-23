extends ColorRect

# Fade in effect when scene loads
func _ready():
	color = Color(0, 0, 0, 1)
	var fade_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	fade_tween.tween_property(self, "color", Color(0, 0, 0, 0), 0.5)

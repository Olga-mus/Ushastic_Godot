extends Button

func _ready() -> void:
	# Ставим точку масштабирования ровно в центр
	pivot_offset = size / 2.0
	# Подключаем нажатие и отпускание
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)

func _on_button_down():
	pivot_offset = size / 2.0
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.92, 0.92), 0.08)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_button_up():
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.12)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

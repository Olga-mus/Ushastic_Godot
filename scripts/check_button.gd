extends Button
@onready var check_button: Button = $"."

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Ставим точку масштабирования ровно в центр кнопки "Проверить"
	check_button.pivot_offset = check_button.size / 2.0

# Подключаем нажатие и отпускание
	check_button.button_down.connect(_on_check_button_down)
	check_button.button_up.connect(_on_check_button_up)

func _on_check_button_down():
	# На случай если размер кнопки изменился после запуска сцены, обновляем центр
	check_button.pivot_offset = check_button.size / 2.0
	var tween = create_tween()
	tween.tween_property(check_button, "scale", Vector2(0.92, 0.92), 0.08)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_check_button_up():
	var tween = create_tween()
	tween.tween_property(check_button, "scale", Vector2(1.0, 1.0), 0.12)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass

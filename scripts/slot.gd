extends Panel

var current_card = null

# ⭐ Звуки (уже должны быть у вас)
var sound_da = preload("res://assets/sounds/lesson3/da.mp3")
var sound_taka = preload("res://assets/sounds/lesson3/taka.mp3")
var sfx_player: AudioStreamPlayer

func _ready() -> void:
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)

# 1. МОЖНО ЛИ БРОСИТЬ?
func _can_drop_data(_at_position, data) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.has("type")

# 2. ЧТО ДЕЛАТЬ, КОГДА БРОСИЛИ?
func _drop_data(_at_position, data):
	if current_card:
		current_card.queue_free()
		current_card = null
		
	current_card = data["card"]
	add_child(current_card)
	
	var max_scale = 0.8 
	var scale_x = (size.x * max_scale) / current_card.size.x
	var scale_y = (size.y * max_scale) / current_card.size.y
	var final_scale = min(scale_x, scale_y) 
	
	current_card.scale = Vector2(final_scale, final_scale)
	current_card.position = (size - (current_card.size * final_scale)) / 2
	
	if data["type"] == "hedgehog":
		sfx_player.stream = sound_da
		sfx_player.play()
	elif data["type"] == "bee":
		sfx_player.stream = sound_taka
		sfx_player.play()

# ⭐ 3. НОВОЕ: УДАЛЕНИЕ КАРТОЧКИ ПО КЛИКУ
func _gui_input(event):
	# Если ребенок кликнул (тапнул) по слоту...
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# ...и в слоте есть карточка...
		if current_card != null:
			_remove_card()

func _remove_card():
	# Сохраняем ссылку и сразу обнуляем, чтобы можно было кинуть новую
	var card_to_remove = current_card
	current_card = null
	
	# ⭐ Красивая анимация исчезновения (уменьшается в ноль)
	var tween = create_tween()
	tween.tween_property(card_to_remove, "scale", Vector2.ZERO, 0.15)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	
	# Удаляем карточку из памяти после анимации
	tween.tween_callback(card_to_remove.queue_free)
	
	# ⭐ Звук "отмены" (можно взять любой короткий клик, у нас он же - da.mp3)
	#sfx_player.stream = sound_da
	#sfx_player.play()
	
	print("Карточка убрана из слота")

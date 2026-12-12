extends Panel

signal slot_updated # ⭐ НОВЫЙ СИГНАЛ: "Состояние слота изменилось"

var current_card = null
var sound_da = preload("res://assets/sounds/lesson3/da.mp3")
var sound_taka = preload("res://assets/sounds/lesson3/taka.mp3")
var sfx_player: AudioStreamPlayer

# ⭐ Отдельный плеер для звука удаления карточки
var delete_sfx_player: AudioStreamPlayer

func _ready() -> void:
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	
	# ⭐ Создаём плеер удаления и проверяем, что звук загрузился
	delete_sfx_player = AudioStreamPlayer.new()
	delete_sfx_player.stream = load("res://assets/sounds/lesson3/deleteCard.mp3")
	if delete_sfx_player.stream == null:
		print("ОШИБКА в slot.gd: не загрузился deleteCard.mp3 — проверьте путь/имя")
	add_child(delete_sfx_player)

func _can_drop_data(_at_position, data) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.has("type")

func _drop_data(_at_position, data):
	# ⭐ Если в слоте уже была карточка — удаляем её со звуком
	if current_card:
		_play_delete_sound()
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
	elif data["type"] == "bee":
		sfx_player.stream = sound_taka
		
	if sfx_player.stream:
		sfx_player.play()
		
	emit_signal("slot_updated") # ⭐ Сообщаем, что положили карточку

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if current_card != null:
			_remove_card()

func _remove_card():
	var card_to_remove = current_card
	current_card = null
	
	# ⭐ Звук удаления — играем сразу, пока идёт анимация сжатия
	_play_delete_sound()
	
	var tween = create_tween()
	tween.tween_property(card_to_remove, "scale", Vector2.ZERO, 0.15)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(card_to_remove.queue_free)
	
	emit_signal("slot_updated") # ⭐ Сообщаем, что карточку убрали

func _play_delete_sound():
	if delete_sfx_player and delete_sfx_player.stream:
		delete_sfx_player.play()

func stop_sound():
	if sfx_player.playing:
		sfx_player.stop()

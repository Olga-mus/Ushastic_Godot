extends Control

# ⭐ Сигнал, который сообщает уроку, что ребёнок нажал на клавишу
signal key_played(key_name)

@onready var white_keys = $WhiteKeys
# ⚠️ В сцене Piano должен быть AudioStreamPlayer с именем PianoPlayer
@onready var piano_player: AudioStreamPlayer = $PianoPlayer


func _ready():
	# Все клавиши делаем белыми
	make_keys_white()

	# Убираем лишние декоративные узлы, если они есть в сцене
	_remove_decor_nodes()

	# Подключаем сигналы от каждой клавиши
	for key in white_keys.get_children():
		key.key_pressed.connect(_on_key_touched)
		key.play_sound_requested.connect(_play_sound)


# ⭐ Делает все клавиши белыми (без градиента и оттенков)
func make_keys_white():
	for key in white_keys.get_children():
		key.modulate = Color.WHITE


# ⭐ Удаляет из сцены «ручку», «мишку» и «птичку», если они были добавлены
func _remove_decor_nodes():
	var names_to_remove = ["HintHand", "Bear", "Bird", "Mishka", "Ptichka"]
	for n in names_to_remove:
		var node = find_child(n, true, false)
		if node:
			node.queue_free()


# ⭐ Воспроизведение звука (автоматически обрывает предыдущий)
func _play_sound(sound_stream):
	if sound_stream:
		piano_player.stream = sound_stream
		piano_player.play()


# ⭐ Играет ноту с анимацией (для демонстрации Ушастиком)
func play_note_visually(key_name):
	var key_node = white_keys.get_node(key_name)

	key_node.pivot_offset = key_node.size / 2
	var tween = create_tween()
	tween.tween_property(key_node, "scale", Vector2(0.92, 0.92), 0.05)

	_play_sound(key_node.note_sound)

	await get_tree().create_timer(0.6).timeout

	var release_tween = create_tween()
	release_tween.tween_property(key_node, "scale", Vector2(1.0, 1.0), 0.1)


# ⭐ Когда ребёнок нажимает на клавишу — сообщаем уроку
func _on_key_touched(note_name):
	key_played.emit(note_name)


# ⭐ Блокировка/разблокировка клавиш.
# При блокировке клавиши остаются белыми и кликабельными,
# но не проигрывают звук (через флаг is_locked в скрипте клавиши).
func lock_keys(is_locked: bool):
	for key in white_keys.get_children():
		key.mouse_filter = Control.MOUSE_FILTER_STOP
		key.is_locked = is_locked

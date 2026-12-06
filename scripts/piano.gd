extends Control

# ⭐ Сигнал, который сообщает уроку, что ребенок нажал на клавишу
signal key_played(key_name)

@onready var white_keys = $WhiteKeys
# ⚠️ ВАЖНО: Добавьте в сцену Piano узел AudioStreamPlayer и назовите его PianoPlayer!
@onready var piano_player: AudioStreamPlayer = $PianoPlayer 
@onready var hint_hand: TextureRect = $HintHand

# ⭐ НАСТРОЙКИ ЦВЕТОВ (мягкий градиент)
const COLOR_LOW = Color("#B07D5B")  
const COLOR_HIGH = Color("#F4D35E") 

# ⭐ ОБЪЯВЛЯЕМ ПЕРЕМЕННУЮ ДЛЯ АНИМАЦИИ (этого не хватало!)
var hand_tween: Tween 

func _ready():
	apply_gradient_to_keys()
	hint_hand.hide() # Прячем ручку при старте
	
	# Подключаем сигналы от каждой клавиши
	for key in white_keys.get_children():
		key.key_pressed.connect(_on_key_touched)
		key.play_sound_requested.connect(_play_sound)

# ⭐ Красим клавиши градиентом
func apply_gradient_to_keys():
	var total_keys = white_keys.get_child_count()
	
	for i in range(total_keys):
		var key = white_keys.get_child(i)
		var weight = float(i) / float(total_keys - 1)
		var target_color = COLOR_LOW.lerp(COLOR_HIGH, weight)
		key.modulate = target_color

# ⭐ Воспроизведение звука (автоматически обрывает предыдущий)
func _play_sound(sound_stream):
	if sound_stream:
		piano_player.stream = sound_stream
		piano_player.play()

# ⭐ Функция: Играет ноту с анимацией (для демонстрации Ушастиком)
func play_note_visually(key_name):
	var key_node = white_keys.get_node(key_name)
	
	key_node.pivot_offset = key_node.size / 2
	var tween = create_tween()
	tween.tween_property(key_node, "scale", Vector2(0.92, 0.92), 0.05)
	
	_play_sound(key_node.note_sound)
	
	await get_tree().create_timer(0.6).timeout
	
	var release_tween = create_tween()
	release_tween.tween_property(key_node, "scale", Vector2(1.0, 1.0), 0.1)

# ⭐ Функция: Яркая подсказка (мигание нужной клавиши + ручка)
func show_hint(key_name):
	var hint_key = white_keys.get_node(key_name)
	var original_color = hint_key.modulate
	
	# --- 1. Анимация клавиши (мигание и подпрыгивание) ---
	var key_tween = create_tween()
	key_tween.set_loops(3)
	
	key_tween.tween_property(hint_key, "modulate", Color(1.0, 1.0, 0.6), 0.15)
	key_tween.parallel().tween_property(hint_key, "scale", Vector2(1.15, 1.15), 0.15)
	
	key_tween.tween_property(hint_key, "modulate", original_color, 0.15)
	key_tween.parallel().tween_property(hint_key, "scale", Vector2(1.0, 1.0), 0.15)
	
	_play_sound(hint_key.note_sound)
	
	# --- 2. Двигаем ручку к нужной клавише ---
	hint_hand.show()
	
	# Ставим ручку ровно по центру клавиши, но чуть выше нее
	var target_x = hint_key.global_position.x + (hint_key.size.x / 2) - (hint_hand.size.x / 2)
	var target_y = hint_key.global_position.y - hint_hand.size.y + 20 
	
	hint_hand.global_position = Vector2(target_x, target_y)
	
	# --- 3. Анимация покачивания ручки ---
	if hand_tween:
		hand_tween.kill() # Останавливаем старую анимацию, если она была
		
	hand_tween = create_tween().set_loops()
	hand_tween.tween_property(hint_hand, "position:y", target_y - 15, 0.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	hand_tween.tween_property(hint_hand, "position:y", target_y, 0.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# --- 4. Автоматически прячем ручку через 4 секунды ---
	await get_tree().create_timer(4.0).timeout
	if hint_hand.visible:
		hint_hand.hide()
		if hand_tween:
			hand_tween.kill()
			
# ⭐ Когда ребенок нажимает на клавишу — прячем подсказку
func _on_key_touched(note_name):
	# Прячем ручку при любом нажатии
	hint_hand.hide()
	if hand_tween:
		hand_tween.kill()
		
	key_played.emit(note_name)
	
# ⭐ Функция для блокировки/разблокировки клавиш
# ⭐ Функция для блокировки/разблокировки клавиш
func lock_keys(is_locked: bool):
	for i in range(white_keys.get_child_count()):
		var key = white_keys.get_child(i)
		
		if is_locked:
			# 1. Клавиша реагирует на клики (чтобы дать отклик), но не играет звук
			key.mouse_filter = Control.MOUSE_FILTER_STOP
			key.is_locked = true # ⭐ Передаем флаг в скрипт клавиши
			
			# 2. Затемняем клавишу (сохраняя градиент, но делая его бледным)
			key.modulate = key.modulate.darkened(0.4) 
		else:
			key.mouse_filter = Control.MOUSE_FILTER_STOP
			key.is_locked = false
			
			# 3. Возвращаем яркий цвет
			# (Восстанавливаем градиент заново)
			var weight = float(i) / float(white_keys.get_child_count() - 1)
			key.modulate = COLOR_LOW.lerp(COLOR_HIGH, weight)

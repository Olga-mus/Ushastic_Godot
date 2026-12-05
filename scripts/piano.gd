extends Control

# ⭐ Сигнал, который сообщает уроку, что ребенок нажал на клавишу
signal key_played(key_name)

@onready var white_keys = $WhiteKeys
# ⚠️ ВАЖНО: Добавьте в сцену Piano узел AudioStreamPlayer и назовите его PianoPlayer!
@onready var piano_player: AudioStreamPlayer = $PianoPlayer 

# ⭐ Настройки цветов (мягкий градиент)
const COLOR_LOW = Color("#B07D5B")  
const COLOR_HIGH = Color("#F4D35E") 

func _ready():
	apply_gradient_to_keys()
	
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

# ⭐ Когда ребенок нажимает на клавишу, мы "кричим" об этом главному уроку
func _on_key_touched(note_name):
	key_played.emit(note_name)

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

# ⭐ Функция: Яркая подсказка (мигание нужной клавиши)
func show_hint(key_name):
	var hint_key = white_keys.get_node(key_name)
	var original_color = hint_key.modulate
	var original_y = hint_key.position.y
	
	var tween = create_tween()
	tween.set_loops(3)
	
	tween.tween_property(hint_key, "modulate", Color(1.0, 1.0, 0.6), 0.15)
	tween.parallel().tween_property(hint_key, "scale", Vector2(1.15, 1.15), 0.15)
	tween.parallel().tween_property(hint_key, "position:y", original_y - 15, 0.15)
	
	tween.tween_property(hint_key, "modulate", original_color, 0.15)
	tween.parallel().tween_property(hint_key, "scale", Vector2(1.0, 1.0), 0.15)
	tween.parallel().tween_property(hint_key, "position:y", original_y, 0.15)
	
	_play_sound(hint_key.note_sound)

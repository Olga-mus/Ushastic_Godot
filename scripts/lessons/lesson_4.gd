extends Control

@onready var piano: Control = $MarginContainer/VBoxContainer/PersonsContainer/Piano
@onready var start_button: Button = $MarginContainer/CustomButtom 
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic

# ⭐ Начальная последовательность (вверх)
var target_sequence = ["Key_C", "Key_D", "Key_E", "Key_F", "Key_G", "Key_A", "Key_B"]
var current_key_index = 0
var is_player_turn = false

func _ready():
	piano.hide()
	start_button.pressed.connect(_on_start_button_pressed)
	
	# ⭐ Слушаем нажатия на пианино
	piano.key_played.connect(_on_piano_key_played)

func _on_start_button_pressed():
	start_button.hide()
	
	# ⭐ БЛОКИРУЕМ клавиши, пока Ушастик говорит и показывает
	piano.lock_keys(true)
	
	await play_ushastik_voice("greetingRu.mp3")
	
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.4, 0.4), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	piano.show()
	await play_ushastik_voice("goToHighSoundsRu.mp3")
	
	# ⭐ Играем гамму вверх (клавиши всё ещё заблокированы)
	await _play_scale_sequence()
	
	await play_ushastik_voice("repeatRu.mp3")
	
	# ⭐ РАЗБЛОКИРУЕМ клавиши перед ходом ребенка
	piano.lock_keys(false)
	is_player_turn = true
	current_key_index = 0

# ⭐ Демонстрация текущей гаммы
func _play_scale_sequence():
	for key_name in target_sequence:
		await piano.play_note_visually(key_name)
		await get_tree().create_timer(0.15).timeout

# ⭐ Проверка нажатий ребенка
func _on_piano_key_played(note_name):
	if not is_player_turn:
		return
		
	var expected_note = target_sequence[current_key_index]
	
	if note_name == expected_note:
		current_key_index += 1
		
		if current_key_index >= target_sequence.size():
			is_player_turn = false # Блокируем логику
			piano.lock_keys(true)  # ⭐ БЛОКИРУЕМ клавиши
			
			# Проверяем: это была гамма ВВЕРХ или ВНИЗ?
			if target_sequence[0] == "Key_C":
				await play_ushastik_voice("goToLowSoundsRu.mp3")
				
				# Меняем последовательность на обратную (ВНИЗ)
				target_sequence = ["Key_B", "Key_A", "Key_G", "Key_F", "Key_E", "Key_D", "Key_C"]
				current_key_index = 0
				
				# Показываем гамму вниз (клавиши заблокированы)
				await _play_scale_sequence()
				await play_ushastik_voice("repeatRu.mp3")
				
				# ⭐ РАЗБЛОКИРУЕМ для ребенка
				piano.lock_keys(false)
				is_player_turn = true
				
			else:
				# Если сыграли ВНИЗ — урок закончен
				# await play_ushastik_voice("successRu.mp3")
				print("УРА! Урок полностью пройден! И вверх, и вниз!")
				# (Здесь можно оставить клавиши заблокированными и включить салют)
				
	else:
		# Если промахнулся — просим пианино показать подсказку
		piano.show_hint(expected_note)

func play_ushastik_voice(file_name: String):
	voice_player.stream = load("res://assets/sounds/lesson4/" + file_name)
	voice_player.play()
	await voice_player.finished

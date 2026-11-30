extends Control
# Урок 3

@onready var start_button: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic_container: Control = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var cards_container: PanelContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer
@onready var rhythm_box: BoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BoxContainerRhythm
@onready var clap_box: BoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BoxContainerClap
@onready var rhythm_player: AudioStreamPlayer = $RhythmPlayer
@onready var song_player: AudioStreamPlayer = $SongPlayer

func _ready() -> void:
	# Подключаем сигналы кнопок к функциям
	start_button.pressed.connect(_on_start_button_pressed)
	# ⭐ СКРЫВАЕМ ТАБЛО С КАРТОЧКАМИ ПРИ СТАРТЕ
	cards_container.hide()

	setup_cards()

func _on_start_button_pressed():
	start_button.hide() 
	await play_ushastik_voice("greetingRhythmRu.mp3")
	ushastic_container.ushastic_move_left()
	cards_container.show()
	await play_ushastik_voice("longSoundsRu.mp3")

	
	# 1. ЗАРАНЕЕ загружаем ВСЕ файлы в память
	song_player.stream = load("res://assets/sounds/lesson3/songPiano.mp3")
	voice_player.stream = load("res://assets/sounds/lesson3/da.mp3")
	rhythm_player.stream = load("res://assets/sounds/lesson3/clapDa.mp3")
	
	# ==========================================
	# ЭТАП 1: Только ежики (с хлопками = false)
	# ==========================================
	await play_song_and_da(false)
	
	# ==========================================
	# ЭТАП 2: Появление карточек с хлопками
	# ==========================================
	clap_box.show() 
	for i in range(4): 
		var card = clap_box.get_child(i)
		card.show()
		
		# ⭐ ДЕЛАЕМ ХЛОПКИ ТЕМНЫМИ ПРИ ПОЯВЛЕНИИ
		card.modulate = Color(0.5, 0.5, 0.5, 1.0) 
		
		card.scale = Vector2(0, 0)
		card.pivot_offset = card.size / 2
		
		var tween = create_tween()
		tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			
		# Задержка, чтобы карточки появлялись по очереди
		await get_tree().create_timer(0.15).timeout
	
	# Ушастик говорит: "Похлопаем вместе!"
	await play_ushastik_voice("clapTogetherRu.mp3")
	
	# ==========================================
	# ЭТАП 3: Ежики + Хлопки вместе (с хлопками = true)
	# ==========================================
	await play_song_and_da(true)
	
	# На этом урок завершен, музыка остановлена внутри функции play_song_and_da


# Воспроизводит голос Ушастика и ждет окончания
func play_ushastik_voice(file_name: String):
	voice_player.stream = load("res://assets/sounds/lesson3/" + file_name)
	voice_player.play()
	await voice_player.finished

# ⭐ ФУНКЦИЯ: Играет музыку, голос "да" и анимирует карточки (по одной)
func play_song_and_da(with_claps: bool = false):
	# Перезагружаем файл, так как плеер мог сохранить другой звук
	voice_player.stream = load("res://assets/sounds/lesson3/da.mp3") 
	
	# Запускаем фоновую музыку
	song_player.play()
	
	for i in range(4):
		var hedgehog_card = rhythm_box.get_child(i)
		
		# 1. Подсвечиваем и анимируем Ежика
		hedgehog_card.modulate = Color(1, 1, 1, 1) 
		hedgehog_card.pivot_offset = hedgehog_card.size / 2
		
		var tween = create_tween()
		tween.tween_property(hedgehog_card, "scale", Vector2(1.2, 1.2), 0.1)
		tween.tween_property(hedgehog_card, "scale", Vector2(1.0, 1.0), 0.1)
		
		# 2. Если включен режим хлопков — подсвечиваем Хлопок и играем звук
		if with_claps:
			var clap_card = clap_box.get_child(i)
			
			# ⭐ ЗАГОРАЕТСЯ ХЛОПОК (ровно в свой черед, по одному)
			clap_card.modulate = Color(1, 1, 1, 1)
			clap_card.pivot_offset = clap_card.size / 2
			clap_card.play_clap_da()
			
			#var tween_clap = create_tween()
			#tween_clap.tween_property(clap_card, "scale", Vector2(1.2, 1.2), 0.1)
			#tween_clap.tween_property(clap_card, "scale", Vector2(1.0, 1.0), 0.1)
			
			# Играем звук хлопка ОДНОВРЕМЕННО с голосом "Да"
			rhythm_player.play()
			
		# 3. Играем голос "Да"
		voice_player.play()
		
		# Ждем, пока "Да" не закончится, чтобы зажечь СЛЕДУЮЩУЮ карточку
		await voice_player.finished
		
	# Останавливаем музыку, когда все 4 такта прошли
	song_player.stop()

# Настройка карточек при старте игры
func setup_cards():
	# 1. Настраиваем карточки Ритма (Ежики и Пчелки)
	for i in range(rhythm_box.get_child_count()):
		var card = rhythm_box.get_child(i)
		
		# Показываем только первых 4 (Ежики) и делаем их бледными
		if i < 4:
			card.show()
			card.modulate = Color(0.5, 0.5, 0.5, 1.0) 
		# Остальных (Пчелок) прячем
		else:
			card.hide()
			
	# 2. Прячем все карточки Хлопков (Clap) при старте
	for card in clap_box.get_children():
		card.hide()

# ⭐ ТЕСТ: Нажми E, чтобы Ушастик прыгнул
func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_E:
		ushastic.jump_ushastic()

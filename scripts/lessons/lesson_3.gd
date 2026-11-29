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

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
# Подключаем сигналы кнопок к функциям
	start_button.pressed.connect(_on_start_button_pressed)
# ⭐ СКРЫВАЕМ ТАБЛО С КАРТОЧКАМИ ПРИ СТАРТЕ
	cards_container.hide()
	setup_cards()
	
func _process(delta: float) -> void:
	pass

func _on_start_button_pressed():
	start_button.hide() 
	#await play_ushastik_voice("greetingRhythmRu.mp3")
	ushastic_container.ushastic_move_left()
	cards_container.show()
	
	# 1. ЗАРАНЕЕ загружаем файлы в память (убирает задержку при старте)
	song_player.stream = load("res://assets/sounds/lesson3/songPiano.mp3")
	voice_player.stream = load("res://assets/sounds/lesson3/da.mp3")
	
	# 2. Запускаем песню
	song_player.play()
	
	# 3. Запускаем "da" 4 раз (через цикл, чтобы не дублировать код)
	for i in range(4):
		# Получаем карточку текущего ежика (0, 1, 2, 3)
		var current_card = rhythm_box.get_child(i)
		
		# ⭐ ПОДКРАШИВАЕМ: Возвращаем нормальный (яркий) цвет
		current_card.modulate = Color(1, 1, 1, 1) 
		
		# ⭐ ДЕЛАЕМ "ПРУЖИНКУ" (чтобы было интереснее)
		var tween = create_tween()
		current_card.pivot_offset = current_card.size / 2 # Центр для масштабирования
		tween.tween_property(current_card, "scale", Vector2(1.2, 1.2), 0.1)
		tween.tween_property(current_card, "scale", Vector2(1.0, 1.0), 0.1)
		
		voice_player.play() # Звук уже в памяти, задержки не будет
		await voice_player.finished
	
	# 4. Останавливаем музыку
	song_player.stop()
	#надо чтобы появились во втором ряду карточки с хлопками 
	
	# ⭐ ПОКАЗЫВАЕМ 4 КАРТОЧКИ С ХЛОПКАМИ (С ЭФФЕКТОМ ПРУЖИНКИ)
	# ========================================================
	clap_box.show() 
	
	for i in range(4): # Берем только первых 4 карточки (индексы 0, 1, 2, 3)
		var card = clap_box.get_child(i)
		card.show()
		
		# ⭐ Начинаем с размера 0 (чтобы она "выпрыгнула")
		card.scale = Vector2(0, 0)
		card.pivot_offset = card.size / 2
		
		# ⭐ Создаем эффект пружинки
		var tween = create_tween()
		tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.15)\
			.set_trans(Tween.TRANS_SINE)
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.15)\
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			
		# ⭐ Небольшая пауза (0.15 сек), чтобы карточки появлялись по очереди, а не все разом
		await get_tree().create_timer(0.15).timeout
	# ========================================================
	
	await play_ushastik_voice("clapTogetherRu.mp3")
	


	
# Воспроизводит голос Ушастика и ждет окончания
func play_ushastik_voice(file_name: String):
	voice_player.stream = load("res://assets/sounds/lesson3/" + file_name)
	voice_player.play()
	await voice_player.finished
	
# ⭐ ТЕСТ: Нажми E, чтобы Ушастик прыгнул
func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_E:
		# Обращаемся к глазам ТОЛЬКО внутри Ушастика
			ushastic.jump_ushastic()
			
func setup_cards():
	# 1. Настраиваем карточки Ритма (Ежики и Пчелки)
	for i in range(rhythm_box.get_child_count()):
		var card = rhythm_box.get_child(i)
		
		# ⭐ Если индекс от 0 до 3 (первые 4 штуки) — показываем (это Ежики)
		if i < 4:
			card.show()
		# Остальные (Пчелки) — скрываем
		# ⭐ Делаем ежиков бледными/темными в начале
			card.modulate = Color(0.5, 0.5, 0.5, 1.0) 
		else:
			card.hide()
			
	# 2. Прячем все карточки Хлопков (Clap)
	for card in clap_box.get_children():
		card.hide()

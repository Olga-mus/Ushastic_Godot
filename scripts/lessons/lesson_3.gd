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
	start_button.pressed.connect(_on_start_button_pressed)
	cards_container.hide()
	setup_cards()

# ============================================================
# ⭐ ОСНОВНОЙ СЦЕНАРИЙ УРОКА
# ============================================================
func _on_start_button_pressed():
	start_button.hide() 
	ushastic_container.ushastic_move_left()
	cards_container.show()
	
	# 1. ЗАРАНЕЕ загружаем ВСЕ файлы в память
	song_player.stream = load("res://assets/sounds/lesson3/songPiano.mp3")
	voice_player.stream = load("res://assets/sounds/lesson3/da.mp3")
	rhythm_player.stream = load("res://assets/sounds/lesson3/clapDa.mp3")
	
	# 2. Запускаем этапы
	await _stage_1_hedgehogs()
	await _stage_2_show_claps()
	await _stage_3_hedgehogs_and_claps()
	
	# Дальше здесь можно будет добавить _stage_4_bees() и т.д.

# ============================================================
# ⭐ ЭТАПЫ УРОКА
# ============================================================

# ЭТАП 1: Только ежики
func _stage_1_hedgehogs():
	await play_song_and_da(false)

# ЭТАП 2: Появление карточек с хлопками
func _stage_2_show_claps():
	await reveal_cards(clap_box)
	await play_ushastik_voice("clapTogetherRu.mp3")

# ЭТАП 3: Ежики + Хлопки вместе
func _stage_3_hedgehogs_and_claps():
	await play_song_and_da(true)


# ============================================================
# ⭐ ВСПОМОГАТЕЛЬНЫЕ И ГЕНЕРАЛЬНЫЕ ФУНКЦИИ
# ============================================================

# Играет музыку, голос "да" и анимирует карточки
func play_song_and_da(with_claps: bool = false):
	voice_player.stream = load("res://assets/sounds/lesson3/da.mp3") 
	song_player.play()
	
	for i in range(4):
		var hedgehog_card = rhythm_box.get_child(i)
		
		# 1. Подсвечиваем и анимируем Ежика
		hedgehog_card.modulate = Color(1, 1, 1, 1) 
		pop_card(hedgehog_card) # Вызов анимации
		
		# 2. Если включен режим хлопков
		if with_claps:
			var clap_card = clap_box.get_child(i)
			clap_card.modulate = Color(1, 1, 1, 1)
			clap_card.play_clap_da() # Анимация внутри карточки
			
			# Играем звук хлопка
			rhythm_player.play()
			
		# 3. Играем голос "Да"
		voice_player.play()
		await voice_player.finished
		
	song_player.stop()

# ⭐ Универсальная анимация "Пружинки" для любой карточки
func pop_card(card: Control):
	card.pivot_offset = card.size / 2
	var tween = create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.1)

# ⭐ Универсальное появление карточек по очереди
func reveal_cards(box: BoxContainer):
	box.show()
	for i in range(4):
		var card = box.get_child(i)
		card.show()
		card.modulate = Color(0.5, 0.5, 0.5, 1.0) 
		
		# Начинаем с нулевого размера для эффекта выпрыгивания
		card.scale = Vector2(0, 0)
		card.pivot_offset = card.size / 2
		
		var tween = create_tween()
		tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			
		await get_tree().create_timer(0.15).timeout
		
# Воспроизводит голос Ушастика и ждет окончания
func play_ushastik_voice(file_name: String):
	voice_player.stream = load("res://assets/sounds/lesson3/" + file_name)
	voice_player.play()
	await voice_player.finished

# Настройка карточек при старте игры
func setup_cards():
	# 1. Настраиваем карточки Ритма (Ежики и Пчелки)
	for i in range(rhythm_box.get_child_count()):
		var card = rhythm_box.get_child(i)
		if i < 4:
			card.show()
			card.modulate = Color(0.5, 0.5, 0.5, 1.0) 
		else:
			card.hide()
			
	# 2. Прячем все карточки Хлопков (Clap) при старте
	for card in clap_box.get_children():
		card.hide()

# ⭐ ТЕСТ: Нажми E, чтобы Ушастик прыгнул
func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_E:
		ushastic.jump_ushastic()

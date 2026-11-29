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
		voice_player.play() # Звук уже в памяти, задержки не будет
		await voice_player.finished
	
	# 4. Останавливаем музыку
	song_player.stop()


	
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
		else:
			card.hide()
			
	# 2. Прячем все карточки Хлопков (Clap)
	for card in clap_box.get_children():
		card.hide()

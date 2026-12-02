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
@onready var top_slots_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/TopSlotsContainer
@onready var bottom_inventory_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BottomInventoryContainer


func _ready() -> void:
	start_button.pressed.connect(_on_start_button_pressed)
	cards_container.hide()
	top_slots_container.hide()
	bottom_inventory_container.hide()
	setup_cards()

func _on_start_button_pressed():
	start_button.hide() 
	await play_ushastik_voice("greetingRhythmRu.mp3")
	ushastic_container.ushastic_move_left()
	cards_container.show()
	await play_ushastik_voice("longSoundsRu.mp3")
	
	# Предзагрузка звуков
	song_player.stream = load("res://assets/sounds/lesson3/songPiano.mp3")
	
	# Запускаем этапы (каждый этап — отдельная функция для чистоты)
	await _stage_1_hedgehogs()
	await _stage_2_show_claps()
	await _stage_3_hedgehogs_and_claps()
	
	# ⭐ Позже здесь просто добавите: await _stage_4_bees()
# ⭐ ДОБАВЛЯЕМ ПЧЕЛОК
	await play_ushastik_voice("shortSoundsRu.mp3")
	await _stage_4_bees()
	await _stage_5_show_claps_2()
	await _stage_6_bees_and_claps()
	
	# Этап Задание
	await _stage_7_task()
	
# ============================================================
# ⭐ ЭТАПЫ УРОКА
# ============================================================

func _stage_1_hedgehogs():
	# Звук "da", начинаем с 0-й карточки, без хлопков
	await play_sequence("da.mp3", 0, false)

func _stage_2_show_claps():
	# Показываем первые 4 хлопка (индекс 0)
	await reveal_cards(clap_box, 0)
	await play_ushastik_voice("clapTogetherRu.mp3")

func _stage_3_hedgehogs_and_claps():
	# Звук "da", начинаем с 0-й карточки, с хлопками
	await play_sequence("da.mp3", 0, true)
	# 1. Прячем ежиков
	for i in range(4):
		rhythm_box.get_child(i).hide()
		
	# 2. Прячем первые хлопки
	for card in clap_box.get_children():
		card.hide()
		
	# 3. Показываем пчелок (они лежат под индексами 4, 5, 6, 7)
	await reveal_cards(rhythm_box, 4)

func _stage_4_bees():
	
	# 4. Играем последовательность с пчелками (звук taka.mp3, смещение 4)
	await play_sequence("taka.mp3", 4, false)

func _stage_5_show_claps_2():
	# Показываем вторые 4 хлопка (индекс 4)
	await reveal_cards(clap_box, 4)
	await play_ushastik_voice("clapTogetherRu.mp3") # Или другой звук для пчелок

func _stage_6_bees_and_claps():
	# Звук "taka", начинаем с 4-й карточки, с хлопками
	await play_sequence("taka.mp3", 4, true)
	
func _stage_7_task():
	# 1. Меняем текст кнопки и показываем её
	start_button.text = "Задание"
	start_button.show()
	
	# 2. Плавно двигаем кнопку влево (под Ушастика)
	var tween = create_tween()
	# ⚠️ Если кнопка не двигается, попробуйте заменить "position:x" на "global_position:x"
	tween.tween_property(start_button, "position:x", 100, 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	await tween.finished
	
	# ⭐ 3. САМОЕ ВАЖНОЕ: Отвязываем кнопку от перезапуска урока!
	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)
	
	# 4. Теперь ждем нажатия. Это нажатие просто продолжит код, а не запустит урок заново.
	await start_button.pressed
	start_button.hide() # Прячем кнопку
	
	# ⭐ Здесь дальше начнется основная игра (викторина). 
	# Вы можете добавить вызов следующего этапа, например:
	# await _stage_8_gameplay()
	_stage_8_drag_game()
		# 5. Ушастик говорит задание
	await play_ushastik_voice("taskRu.mp3")
	
# ⭐ НОВЫЙ ЭТАП: Перетаскивание карточек
func _stage_8_drag_game():
	# 1. Скрываем старые контейнеры с ритмом (на всякий случай)
	rhythm_box.hide()
	clap_box.hide()
	
	# 2. Показываем наши новые контейнеры для игры
	top_slots_container.show()
	bottom_inventory_container.show()
	
	# (Очистите слоты, если в них что-то осталось с прошлых прохождений)
	
	# 3. Ушастик дает инструкцию
	#await play_ushastik_voice("dragInstructionRu.mp3") # ("Перетащи карточки в пустые окошки!")
	
	# Ждем нажатия на кнопку "Проверить"
	#var check_button = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BottomInventoryContainer/CheckButton
	#await check_button.pressed
	
	# 4. Логика проверки (пока просто заглушка)
	print("Проверяем ответы...")
	# Здесь вы можете проверить, какие карточки лежат в слотах 
	# и сравнить их с правильным ответом.

# ============================================================
# ⭐ УНИВЕРСАЛЬНЫЕ ФУНКЦИИ (ГОТОВЫ К ПЧЕЛКАМ)
# ============================================================
# Играет музыку, голос и анимирует карточки
func play_sequence(sound_name: String, start_idx: int, with_claps: bool = false):
	voice_player.stream = load("res://assets/sounds/lesson3/" + sound_name) 
	song_player.play()
	
	# ⭐ УЗНАЕМ ДЛИТЕЛЬНОСТЬ ЗВУКА (в секундах)
	var sound_length = voice_player.stream.get_length()
	
	for i in range(4):
		# Берем карточку со смещением (0 для ежиков, 4 для пчелок)
		var rhythm_card = rhythm_box.get_child(start_idx + i)
		rhythm_card.modulate = Color(1, 1, 1, 1) 
		
		# ========================================================
		# 1. АНИМАЦИЯ ХЛОПКОВ (если они включены)
		# ========================================================
		if with_claps:
			var clap_card = clap_box.get_child(start_idx + i)
			clap_card.modulate = Color(1, 1, 1, 1)
			
			if sound_name == "da.mp3":
				clap_card.play_clap_da()
				rhythm_player.stream = load("res://assets/sounds/lesson3/clapDa.mp3")
			else: 
				clap_card.play_clap_taka()
				rhythm_player.stream = load("res://assets/sounds/lesson3/clapTaka.mp3")
				
			rhythm_player.play()
		
	# 2. АНИМАЦИЯ САМОЙ КАРТОЧКИ (Ежик или Пчелка)
		# ========================================================
		if sound_name == "taka.mp3" and rhythm_card.has_method("animate_bees"):
			# Для пчелок
			rhythm_card.animate_bees(sound_length)
			
		elif sound_name == "da.mp3" and rhythm_card.has_method("animate_hedgehog"):
			# Для ежиков
			rhythm_card.animate_hedgehog(sound_length)
			
		else:
			# Запасной вариант (пружинка), если вдруг анимация не найдена
			pop_card(rhythm_card)
		
		# ========================================================
		# 3. ВОСПРОИЗВЕДЕНИЕ ЗВУКА
		# ========================================================
		voice_player.play()
		
		# Ждем, пока звук (da или taka) полностью не закончится
		await voice_player.finished
		
	song_player.stop()

# Универсальная анимация "Пружинки" для любой карточки
func pop_card(card: Control):
	card.pivot_offset = card.size / 2
	var tween = create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.1)

# Универсальное появление карточек по очереди
func reveal_cards(box: BoxContainer, start_idx: int):
	box.show()
	for i in range(4):
		var card = box.get_child(start_idx + i)
		card.show()
		card.modulate = Color(0.5, 0.5, 0.5, 1.0) 
		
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
	for i in range(rhythm_box.get_child_count()):
		var card = rhythm_box.get_child(i)
		if i < 4: # Показываем только ежиков
			card.show()
			card.modulate = Color(0.5, 0.5, 0.5, 1.0) 
		else: # Пчелок (и любых других) прячем
			card.hide()
			
	for card in clap_box.get_children():
		card.hide()

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_E:
		ushastic.jump_ushastic()

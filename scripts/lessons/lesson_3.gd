extends Control
# Урок 3
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton
@onready var check_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BottomInventoryContainer/CheckButton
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
# ⭐ Массив для хранения правильного ответа (например, ["da", "taka", "da", "da"])
var current_task_sequence: Array[String] = [] 

func _ready() -> void:
	start_button.pressed.connect(_on_start_button_pressed)
	cards_container.hide()
	top_slots_container.hide()
	bottom_inventory_container.hide()
	setup_cards()
	
	# ⭐ Подключаем сигнал от каждого слота
	for slot in top_slots_container.get_children():
		slot.slot_updated.connect(_on_slot_updated)
		
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0) # Затемняем, что нельзя нажать
	repeat_button.pressed.connect(_on_repeat_button_pressed)
func _on_start_button_pressed():
	start_button.hide() 
	#await play_ushastik_voice("greetingRhythmRu.mp3")
	ushastic_container.ushastic_move_left()
	cards_container.show()
	#await play_ushastik_voice("longSoundsRu.mp3")
	
	# Предзагрузка звуков
	song_player.stream = load("res://assets/sounds/lesson3/songPiano.mp3")
	
	# Запускаем этапы (каждый этап — отдельная функция для чистоты)
	#await _stage_1_hedgehogs()
	#await _stage_2_show_claps()
	#await _stage_3_hedgehogs_and_claps()
	
	# ⭐ Позже здесь просто добавите: await _stage_4_bees()
# ⭐ ДОБАВЛЯЕМ ПЧЕЛОК
	#await play_ushastik_voice("shortSoundsRu.mp3")
	#await _stage_4_bees()
	#await _stage_5_show_claps_2()
	#await _stage_6_bees_and_claps()
	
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
# (Опционально) Небольшая пауза, чтобы ребенок переварил услышанное
	await get_tree().create_timer(0.5).timeout
func _stage_6_bees_and_claps():
	# Звук "taka", начинаем с 4-й карточки, с хлопками
	await play_sequence("taka.mp3", 4, true)
	
func _stage_7_task():
	# 1. Меняем текст кнопки и показываем её
	start_button.text = "Задание"
	start_button.show()
	
	# 2. Плавно двигаем кнопку влево
	var tween = create_tween()
	tween.tween_property(start_button, "position:x", 100, 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	await tween.finished
	
	# 3. Отвязываем кнопку от перезапуска урока
	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)
	
	# 4. Ждем нажатия
	await start_button.pressed
	start_button.hide()
	
	# 1. Скрываем старые контейнеры с ритмом
	rhythm_box.hide()
	clap_box.hide()
	
	# 2. Показываем наши новые контейнеры для игры
	top_slots_container.show()
	bottom_inventory_container.show()
	# ⭐ БЛОКИРУЕМ карточки и кнопку перед репликой
	set_inventory_locked(true)
	check_button.disabled = true 
	# 5. Ушастик говорит задание (и мы ЖДЕМ, пока он договорит)
	await play_ushastik_voice("taskRu.mp3")
	
	# 6. Небольшая пауза перед игрой, чтобы ребенок приготовился
	await get_tree().create_timer(1).timeout
	
	# 7. Только теперь запускаем игру (и ждем её)
	await _stage_8_drag_game()

# ⭐ НОВЫЙ ЭТАП: Перетаскивание карточек
func _stage_8_drag_game():
	
	# 3. Ушастик загадывает ритм (и мы ЖДЕМ, пока он закончит)
	await play_random_task_sequence()
	
	# ⭐ ВКЛЮЧАЕМ КНОПКУ REPEAT
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1) 

	
	# ⭐ РАЗБЛОКИРУЕМ карточки (но кнопка "Проверить" еще выключена)
	set_inventory_locked(false)
	print("Карточки разблокированы! Ждем, пока ребенок заполнит слоты.")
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
		
# ⭐универсальная ФУНКЦИЯ: Ушастик загадывает 4 звука подряд
# ⭐ ОБНОВЛЕННАЯ ФУНКЦИЯ (Работает и для загадывания, и для повтора)
func play_random_task_sequence(is_replay: bool = false):
	# Если это не повтор, а первый раз — генерируем новую последовательность
	if not is_replay:
		current_task_sequence.clear() 
		for i in range(4):
			var random_sound = "da" if randf() < 0.5 else "taka"
			current_task_sequence.append(random_sound)
		print("Ушастик загадал последовательность: ", current_task_sequence)
	else:
		print("Повторяем последовательность: ", current_task_sequence)
	
	# Предзагружаем звуки
	var sound_da = load("res://assets/sounds/lesson3/da.mp3")
	var sound_taka = load("res://assets/sounds/lesson3/taka.mp3")
	

	# Проигрываем последовательность (уже существующую)
	for sound_name in current_task_sequence:
		if sound_name == "da":
			voice_player.stream = sound_da
		else:
			voice_player.stream = sound_taka
			
		voice_player.play()
		await voice_player.finished
		await get_tree().create_timer(0.5).timeout
		
	song_player.stop()
	print("Задание озвучено!")

# ⭐ НОВАЯ ФУНКЦИЯ: Срабатывает при нажатии на кнопку "Повторить"
func _on_repeat_button_pressed():
	# Защита: если Ушастик сейчас говорит, мы не прерываем его
	if voice_player.playing or song_player.playing:
		return
		
	# Вызываем функцию воспроизведения, передавая is_replay = true
	await play_random_task_sequence(true)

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


func _on_check_button_pressed():
	var user_sequence: Array[String] = []
	
	# Проходимся по слотам
	for slot in top_slots_container.get_children():
		if slot.current_card == null:
			print("НЕВЕРНО! Не все слоты заполнены.")
			return
			
		# ⭐ ПЕРЕВОДИМ ТИП КАРТОЧКИ В ЗВУК
		var card_type = slot.current_card.card_type
		if card_type == "hedgehog":
			user_sequence.append("da")
		elif card_type == "bee":
			user_sequence.append("taka")
		else:
			user_sequence.append(card_type) # На случай, если попадется что-то другое
			
	print("Ответ ребенка: ", user_sequence)
	print("Правильный ответ: ", current_task_sequence)
	
	if user_sequence == current_task_sequence:
		print("ВЕРНО!")
		# await play_ushastik_voice("successRu.mp3")
	else:
		print("НЕВЕРНО!")
		# await play_ushastik_voice("failRu.mp3")
		
		
# ⭐ Функция для блокировки/разблокировки инвентаря
func set_inventory_locked(is_locked: bool):
	for box_name in ["HedgehogsBox", "BeesBox"]:
		var box = bottom_inventory_container.get_node(box_name)
		if box:
			for card in box.get_children():
				card.can_drag = not is_locked
				# Визуально затемняем, пока нельзя брать
				card.modulate = Color(0.5, 0.5, 0.5, 1.0) if is_locked else Color(1, 1, 1, 1)

# ⭐ Проверка: все ли слоты заполнены?
func _on_slot_updated():
	var filled_slots = 0
	for slot in top_slots_container.get_children():
		if slot.current_card != null:
			filled_slots += 1
			
	# Включаем кнопку "Проверить" только если заполнены все 4 слота
	check_button.disabled = (filled_slots < 4)

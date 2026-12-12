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

# ⭐ ССЫЛКИ НА МОРКОВКИ (Проверьте пути! Убедитесь, что они есть в 3 уроке)
@onready var body_one: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1/body
@onready var tail_one: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1/tail
@onready var body_two: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2/body
@onready var tail_two: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2/tail
@onready var body_three: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3/body
@onready var tail_three: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3/tail

# ⭐ ССЫЛКИ НА ЭФФЕКТЫ (Проверьте, что они есть!)
@onready var confetti_particles = $ConfettiParticles
@onready var sfx_player = $SfxPlayer
@onready var victory_player = $Victory

# ⭐ Массив для хранения правильного ответа
var current_task_sequence: Array[String] = [] 

# ⭐ Переменные для сбора морковок
var carrots_collected: int = 0 
const MAX_CARROWS: int = 3   

# ⭐ Отдельный плеер для звука удаления карточки
var delete_sfx_player: AudioStreamPlayer

var lesson_stage: int = 1 # 1 - игра, 2 - свободный режим  

# ⭐ КОНСТАНТЫ ЦВЕТОВ ДЛЯ МОРКОВОК
const BODY_EMPTY_COLOR = Color(1.0, 0.6, 0.0, 0.3)   # Бледно-оранжевый
const TAIL_EMPTY_COLOR = Color(0.2, 0.8, 0.2, 0.3)   # Бледно-зеленый
const BODY_FILLED_COLOR = Color(1.0, 0.6, 0.0, 1.0)  # Яркий оранжевый
const TAIL_FILLED_COLOR = Color(0.2, 0.8, 0.2, 1.0)  # Яркий зеленый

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
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0) # Затемняем
	repeat_button.pressed.connect(_on_repeat_button_pressed)
	
	# ⭐ Делаем морковки пустыми при старте
	body_one.modulate = BODY_EMPTY_COLOR
	tail_one.modulate = TAIL_EMPTY_COLOR
	body_two.modulate = BODY_EMPTY_COLOR
	tail_two.modulate = TAIL_EMPTY_COLOR
	body_three.modulate = BODY_EMPTY_COLOR
	tail_three.modulate = TAIL_EMPTY_COLOR
	
	# ⭐ Выключаем салют
	confetti_particles.emitting = false
	
	# ⭐ Создаём плеер для звука удаления
	delete_sfx_player = AudioStreamPlayer.new()
	
	delete_sfx_player.stream = load("res://assets/sounds/lesson3/deleteCard.mp3")
	add_child(delete_sfx_player)

func _on_start_button_pressed():
	start_button.hide() 
	await play_ushastik_voice("greetingRhythmRu.mp3")
	ushastic_container.ushastic_move_left()
	cards_container.show()
	await play_ushastik_voice("longSoundsRu.mp3")
	
	# Предзагрузка звуков
	song_player.stream = load("res://assets/sounds/lesson3/songPiano.mp3")
	
	# Запускаем этапы
	await _stage_1_hedgehogs()
	await _stage_2_show_claps()
	await _stage_3_hedgehogs_and_claps()
	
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
	await play_sequence("da.mp3", 0, false)

func _stage_2_show_claps():
	await reveal_cards(clap_box, 0)
	await play_ushastik_voice("clapTogetherRu.mp3")
	await get_tree().create_timer(1).timeout


func _stage_3_hedgehogs_and_claps():
	await play_sequence("da.mp3", 0, true)
	for i in range(4):
		rhythm_box.get_child(i).hide()
	for card in clap_box.get_children():
		card.hide()
	await reveal_cards(rhythm_box, 4)

func _stage_4_bees():
	await play_sequence("taka.mp3", 4, false)

func _stage_5_show_claps_2():
	await reveal_cards(clap_box, 4)
	await play_ushastik_voice("clapTogetherRu.mp3")
	await get_tree().create_timer(1).timeout

func _stage_6_bees_and_claps():
	await play_sequence("taka.mp3", 4, true)
	
func _stage_7_task():
	start_button.text = "Задание"
	start_button.show()
	
	var tween = create_tween()
	tween.tween_property(start_button, "position:x", 100, 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	await tween.finished
	
	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)
	
	await start_button.pressed
	start_button.hide()
	
	rhythm_box.hide()
	clap_box.hide()
	top_slots_container.show()
	bottom_inventory_container.show()
	
	set_inventory_locked(true)
	check_button.disabled = true 
	
	await play_ushastik_voice("taskRu.mp3")
	await get_tree().create_timer(1).timeout
	
	await _stage_8_drag_game()

# ⭐ НОВЫЙ ЭТАП: Перетаскивание карточек (Игровой раунд)
func _stage_8_drag_game():
	# Сбрасываем кнопки
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1) 
	check_button.disabled = true
	
	# Очищаем слоты от предыдущего раунда
	clear_slots()
	
	# Ушастик загадывает ритм
	await play_random_task_sequence()
	
	# Разблокируем карточки
	set_inventory_locked(false)
	print("Карточки разблокированы! Ждем, пока ребенок заполнит слоты.")

# ============================================================
# ⭐ ЛОГИКА МОРКОВОК И ПОБЕДЫ
# ============================================================

func clear_slots():
	var had_cards = false
	for slot in top_slots_container.get_children():
		if slot.current_card:
			slot.current_card.queue_free()
			slot.current_card = null
			had_cards = true

	if had_cards:
		if delete_sfx_player == null:
			print("ОШИБКА: delete_sfx_player == null")
		elif delete_sfx_player.stream == null:
			print("ОШИБКА: звук удаления не загрузился! Проверьте путь: res://assets/sounds/lesson3/deleteCard.mp3")
		else:
			print("Играю звук удаления, длина: ", delete_sfx_player.stream.get_length())
			delete_sfx_player.play()

func color_next_carrot():
	if carrots_collected == 0:
		body_one.modulate = BODY_FILLED_COLOR
		tail_one.modulate = TAIL_FILLED_COLOR
		animate_carrot_pop(body_one.get_parent())
	elif carrots_collected == 1:
		body_two.modulate = BODY_FILLED_COLOR
		tail_two.modulate = TAIL_FILLED_COLOR
		animate_carrot_pop(body_two.get_parent())
	elif carrots_collected == 2:
		body_three.modulate = BODY_FILLED_COLOR
		tail_three.modulate = TAIL_FILLED_COLOR
		animate_carrot_pop(body_three.get_parent())
	
	carrots_collected += 1
	print("Закрашено морковок: ", carrots_collected)

func animate_carrot_pop(carrot_node: Control):
	sfx_player.play()
	carrot_node.pivot_offset = carrot_node.size / 2
	var tween = create_tween()
	tween.tween_property(carrot_node, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(carrot_node, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func trigger_victory():
	print("УРОК ПРОЙДЕН! Праздник начался!")
	
	set_inventory_locked(true)
	check_button.disabled = true
	repeat_button.disabled = true
	
	confetti_particles.emitting = true
	ushastic.jump_ushastic()
	victory_player.play()

	await victory_player.finished
	await get_tree().create_timer(1.5).timeout
	
	# 5. Ушастик говорит финальную фразу
	await play_ushastik_voice_1("hoorayRu.mp3")
	
	# ⭐ 6. Переключаем урок в свободный режим и запускаем его
	lesson_stage = 2
	await free_mode()

# ============================================================
# ⭐ ПРОВЕРКА ОТВЕТА
# ============================================================

func _on_check_button_pressed():
	# ⭐ Защита: если мы в свободном режиме, кнопка не работает
	if lesson_stage == 2:
		return 
	var user_sequence: Array[String] = []
	
	# Собираем ответ ребенка
	for slot in top_slots_container.get_children():
		if slot.current_card == null:
			print("НЕВЕРНО! Не все слоты заполнены.")
			return
			
		var card_type = slot.current_card.card_type
		if card_type == "hedgehog":
			user_sequence.append("da")
		elif card_type == "bee":
			user_sequence.append("taka")
		else:
			user_sequence.append(card_type)
			
	print("Ответ ребенка: ", user_sequence)
	print("Правильный ответ: ", current_task_sequence)
	
	# ⭐ БЛОКИРУЕМ ВСЁ СРАЗУ (и карточки, и кнопки), чтобы во время речи Ушастика ничего нельзя было нажать
	set_inventory_locked(true)
	check_button.disabled = true
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0) # Затемняем кнопку "Повторить"
	
	if user_sequence == current_task_sequence:
		# --- ПРАВИЛЬНЫЙ ОТВЕТ ---
		print("ВЕРНО!")
		
		# Награждаем морковкой
		ushastic.jump_ushastic()
		await play_ushastik_voice_1("successRu.mp3") 
		color_next_carrot()
		await get_tree().create_timer(1.0).timeout
		
		# Проверяем на победу
		if carrots_collected >= MAX_CARROWS:
			trigger_victory()
		else:
			# Запускаем следующий раунд
			await get_tree().create_timer(1.0).timeout
			await _stage_8_drag_game()
			
	else:
		# --- НЕВЕРНЫЙ ОТВЕТ ---
		print("НЕВЕРНО!")
		
		# Ушастик грустит (если есть анимация)
		if ushastic.has_method("play_fail"):
			ushastic.play_fail() 
			
		# Играем звук ошибки
		await play_ushastik_voice_1("failRu.mp3") 
		
		# Очищаем слоты от неправильных карточек
		clear_slots() 
		await get_tree().create_timer(1.0).timeout
		
		# ⭐ УШАСТИК ПОВТОРЯЕТ ЗАДАНИЕ (всё всё ещё заблокировано!)
		await play_random_task_sequence(true)
		
		# ⭐ ТОЛЬКО ТЕПЕРЬ РАЗБЛОКИРУЕМ ВСЁ ДЛЯ НОВОЙ ПОПЫТКИ
		set_inventory_locked(false)
		check_button.disabled = false
		repeat_button.disabled = false
		repeat_button.modulate = Color(1, 1, 1, 1)

# ============================================================
# ⭐ УНИВЕРСАЛЬНЫЕ ФУНКЦИИ
# ============================================================

func play_sequence(sound_name: String, start_idx: int, with_claps: bool = false):
	voice_player.stream = load("res://assets/sounds/lesson3/" + sound_name) 
	song_player.play()
	
	var sound_length = voice_player.stream.get_length()
	
	for i in range(4):
		var rhythm_card = rhythm_box.get_child(start_idx + i)
		rhythm_card.modulate = Color(1, 1, 1, 1) 
		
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
		
		if sound_name == "taka.mp3" and rhythm_card.has_method("animate_bees"):
			rhythm_card.animate_bees(sound_length)
		elif sound_name == "da.mp3" and rhythm_card.has_method("animate_hedgehog"):
			rhythm_card.animate_hedgehog(sound_length)
		else:
			pop_card(rhythm_card)
		
		voice_player.play()
		await voice_player.finished
		
	song_player.stop()

func pop_card(card: Control):
	card.pivot_offset = card.size / 2
	var tween = create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.1)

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
		
func play_random_task_sequence(is_replay: bool = false):
	if not is_replay:
		current_task_sequence.clear() 
		for i in range(4):
			var random_sound = "da" if randf() < 0.5 else "taka"
			current_task_sequence.append(random_sound)
		print("Ушастик загадал последовательность: ", current_task_sequence)
	else:
		print("Повторяем последовательность: ", current_task_sequence)
	
	var sound_da = load("res://assets/sounds/lesson3/da.mp3")
	var sound_taka = load("res://assets/sounds/lesson3/taka.mp3")
	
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

func _on_repeat_button_pressed():
	# Защита: если Ушастик сейчас говорит, мы не прерываем его
	if voice_player.playing or song_player.playing:
		return
		
	# ⭐ 1. Останавливаем звуки, которые могли играть в слотах при перетаскивании
	for slot in top_slots_container.get_children():
		if slot.has_method("stop_sound"):
			slot.stop_sound()
			
	# ⭐ 2. Блокируем карточки и кнопку "Проверить" на время повтора
	set_inventory_locked(true)
	check_button.disabled = true
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
	
	# 3. Проигрываем последовательность
	await play_random_task_sequence(true)
	
	# ⭐ 4. Разблокируем всё обратно, когда Ушастик закончит
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)
	
	# Если мы не в свободном режиме (урок еще идет), разблокируем карточки
	if lesson_stage == 1:
		set_inventory_locked(false)
		_on_slot_updated() # Обновляем состояние кнопки "Проверить"

func play_ushastik_voice(file_name: String):
	voice_player.stream = load("res://assets/sounds/lesson3/" + file_name)
	voice_player.play()
	await voice_player.finished
	
func play_ushastik_voice_1(file_name: String):
	voice_player.stream = load("res://assets/sounds/lesson1/" + file_name)
	voice_player.play()
	await voice_player.finished

func setup_cards():
	for i in range(rhythm_box.get_child_count()):
		var card = rhythm_box.get_child(i)
		if i < 4: 
			card.show()
			card.modulate = Color(0.5, 0.5, 0.5, 1.0) 
		else: 
			card.hide()
			
	for card in clap_box.get_children():
		card.hide()

func set_inventory_locked(is_locked: bool):
	for box_name in ["HedgehogsBox", "BeesBox"]:
		var box = bottom_inventory_container.get_node(box_name)
		if box:
			for card in box.get_children():
				card.can_drag = not is_locked
				card.modulate = Color(0.5, 0.5, 0.5, 1.0) if is_locked else Color(1, 1, 1, 1)

func _on_slot_updated():
	# ⭐ В свободном режиме кнопка "Проверить" не должна включаться
	if lesson_stage == 2:
		return 
	var filled_slots = 0
	for slot in top_slots_container.get_children():
		if slot.current_card != null:
			filled_slots += 1
			
	check_button.disabled = (filled_slots < 4)
	
# ⭐ СВОБОДНЫЙ РЕЖИМ
func free_mode():
	# 1. Сбрасываем карточки из слотов
	clear_slots()
	
	# 2. Ушастик говорит, что теперь можно играть свободно
	await play_ushastik_voice_1("freeRu.mp3")
	
	# 3. Скрываем кнопку "Проверить", но оставляем место в разметке
	check_button.modulate.a = 0.0 # Делаем невидимой
	check_button.disabled = true
	check_button.mouse_filter = Control.MOUSE_FILTER_IGNORE # Чтобы не нажималась "сквозь" пальцы
	
	# 4. Разблокируем карточки и кнопку повтора для свободной игры
	set_inventory_locked(false)
	repeat_button.disabled = true
	repeat_button.modulate = Color(1, 1, 1, 1)

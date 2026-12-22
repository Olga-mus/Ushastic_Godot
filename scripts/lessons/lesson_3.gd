extends Control
# Урок 3: ритм-карточки и слоты
# Логика морковок, конфетти, победы — в компоненте LessonProgress.
# Паузы до/после реплик Ушастика — как в уроке 7.

# ============================================================
# ⭐ ССЫЛКИ НА УЗЛЫ
# ============================================================
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton
@onready var check_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BottomInventoryContainer/CheckButton
@onready var start_button: Button = $MarginContainer/CustomButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic_container: Control = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer
@onready var cards_container: PanelContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer
@onready var rhythm_box: BoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BoxContainerRhythm
@onready var clap_box: BoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BoxContainerClap
@onready var rhythm_player: AudioStreamPlayer = $RhythmPlayer
@onready var song_player: AudioStreamPlayer = $SongPlayer
@onready var top_slots_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/TopSlotsContainer
@onready var bottom_inventory_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainer/MarginContainer/VBoxContainer/BottomInventoryContainer
@onready var home_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/HomeButton

const MAP_SCENE_PATH := "res://scenes/map.tscn"
# ============================================================
# ⭐ ПЕРЕМЕННЫЕ ЛОГИКИ
# ============================================================
var current_task_sequence: Array[String] = []

# Отдельный плеер для звука удаления карточки
var delete_sfx_player: AudioStreamPlayer

var lesson_stage: int = 1 # 1 — игра, 2 — свободный режим

# Компонент прогресса урока
var progress: LessonProgress

# Пауза до/после реплики Ушастика (сек)
const REPLICA_PAUSE := 1.0


# ============================================================
# ⭐ ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	home_button.pressed.connect(_on_home_pressed)
	# Подключаем общий компонент прогресса
	progress = LessonProgress.new()
	add_child(progress)
	progress.setup(self)

	start_button.pressed.connect(_on_start_button_pressed)
	cards_container.hide()
	top_slots_container.hide()
	bottom_inventory_container.hide()
	setup_cards()

	# Подключаем сигнал от каждого слота
	for slot in top_slots_container.get_children():
		slot.slot_updated.connect(_on_slot_updated)

	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
	repeat_button.pressed.connect(_on_repeat_button_pressed)

	# Создаём плеер для звука удаления
	delete_sfx_player = AudioStreamPlayer.new()
	delete_sfx_player.stream = load("res://assets/sounds/lesson3/deleteCard.mp3")
	add_child(delete_sfx_player)

func _on_home_pressed() -> void:
	# Небольшая пауза (0.12 сек), чтобы успела проиграться анимация нажатия на кнопку
	await get_tree().create_timer(0.12).timeout
	
	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_SCENE_PATH)
	else:
		push_error("Сцена карты не найдена: " + MAP_SCENE_PATH)
# ============================================================
# ⭐ ПАУЗА МЕЖДУ РЕПЛИКАМИ
# ============================================================
func pause_between_replica() -> void:
	await get_tree().create_timer(REPLICA_PAUSE).timeout


# ============================================================
# ⭐ СТАРТ УРОКА
# ============================================================
func _on_start_button_pressed() -> void:
	start_button.hide()

	await play_ushastik_voice("greetingRhythmRu.mp3")
	ushastic_container.ushastic_move_left()
	cards_container.show()
	await play_ushastik_voice("longSoundsRu.mp3")

	# Предзагрузка песни
	song_player.stream = load("res://assets/sounds/lesson3/songPiano.mp3")

	# Этапы
	await _stage_1_hedgehogs()
	await _stage_2_show_claps()
	await _stage_3_hedgehogs_and_claps()

	await play_ushastik_voice("shortSoundsRu.mp3")
	await _stage_4_bees()
	await _stage_5_show_claps_2()
	await _stage_6_bees_and_claps()

	# Этап «Задание»
	await _stage_7_task()


# ============================================================
# ⭐ ЭТАПЫ УРОКА
# ============================================================
func _stage_1_hedgehogs() -> void:
	await play_sequence("da.mp3", 0, false)


func _stage_2_show_claps() -> void:
	await reveal_cards(clap_box, 0)
	await play_ushastik_voice("clapTogetherRu.mp3")


func _stage_3_hedgehogs_and_claps() -> void:
	await play_sequence("da.mp3", 0, true)
	for i in range(4):
		rhythm_box.get_child(i).hide()
	for card in clap_box.get_children():
		card.hide()
	await reveal_cards(rhythm_box, 4)


func _stage_4_bees() -> void:
	await play_sequence("taka.mp3", 4, false)


func _stage_5_show_claps_2() -> void:
	await reveal_cards(clap_box, 4)
	await play_ushastik_voice("clapTogetherRu.mp3")


func _stage_6_bees_and_claps() -> void:
	await play_sequence("taka.mp3", 4, true)


func _stage_7_task() -> void:
	start_button.text = "Задание"
	start_button.show()

	var tween := create_tween()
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
	await _stage_8_drag_game()


# ⭐ Игровой раунд: перетаскивание карточек
func _stage_8_drag_game() -> void:
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)
	check_button.disabled = true

	clear_slots()

	# Ушастик загадывает ритм
	await play_random_task_sequence()

	# Разблокируем карточки
	set_inventory_locked(false)
	print("Карточки разблокированы! Ждем, пока ребенок заполнит слоты.")


# ============================================================
# ⭐ РАБОТА СО СЛОТАМИ
# ============================================================
func clear_slots() -> void:
	var had_cards := false
	for slot in top_slots_container.get_children():
		if slot.current_card:
			slot.current_card.queue_free()
			slot.current_card = null
			had_cards = true

	if had_cards and delete_sfx_player and delete_sfx_player.stream:
		delete_sfx_player.play()


# ============================================================
# ⭐ ПРОВЕРКА ОТВЕТА
# ============================================================
func _on_check_button_pressed() -> void:
	# В свободном режиме кнопка не работает
	if lesson_stage == 2:
		return

	var user_sequence: Array[String] = []

	# Собираем ответ ребёнка
	for slot in top_slots_container.get_children():
		if slot.current_card == null:
			print("НЕВЕРНО! Не все слоты заполнены.")
			return

		var card_type: String = slot.current_card.card_type
		if card_type == "hedgehog":
			user_sequence.append("da")
		elif card_type == "bee":
			user_sequence.append("taka")
		else:
			user_sequence.append(card_type)

	print("Ответ ребенка: ", user_sequence)
	print("Правильный ответ: ", current_task_sequence)

	# Блокируем всё на время речи Ушастика
	set_inventory_locked(true)
	check_button.disabled = true
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)

	if user_sequence == current_task_sequence:
		# --- ПРАВИЛЬНЫЙ ОТВЕТ ---
		print("ВЕРНО!")

		# Ушастик прыгает, successRu.mp3, закрашивается морковка
		await progress.on_correct_answer()
		await pause_between_replica()

		if progress.is_all_carrots_collected():
			# Победа: конфетти + Victory + hoorayRu + freeRu
			await progress.trigger_victory()
			lesson_stage = 2
			_enter_free_mode()
		else:
			# Следующий раунд
			await _stage_8_drag_game()

	else:
		# --- НЕВЕРНЫЙ ОТВЕТ ---
		print("НЕВЕРНО!")

		# Ушастик грустит, failRu.mp3
		await progress.on_wrong_answer()
		await pause_between_replica()

		# Очищаем слоты и повторяем задание
		clear_slots()
		await pause_between_replica()

		await play_random_task_sequence(true)

		# Разблокируем всё для новой попытки
		set_inventory_locked(false)
		check_button.disabled = false
		repeat_button.disabled = false
		repeat_button.modulate = Color(1, 1, 1, 1)


# ============================================================
# ⭐ СВОБОДНЫЙ РЕЖИМ (после победы)
# ============================================================
func _enter_free_mode() -> void:
	# 1. Сбрасываем карточки из слотов
	clear_slots()

	# 2. Скрываем кнопку «Проверить», оставляя место в разметке
	check_button.modulate.a = 0.0
	check_button.disabled = true
	check_button.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# 3. Разблокируем карточки, повтор отключаем (как было в уроке)
	set_inventory_locked(false)
	repeat_button.disabled = true
	repeat_button.modulate = Color(1, 1, 1, 1)


# ============================================================
# ⭐ УНИВЕРСАЛЬНЫЕ ФУНКЦИИ
# ============================================================
func play_sequence(sound_name: String, start_idx: int, with_claps: bool = false) -> void:
	voice_player.stream = load("res://assets/sounds/lesson3/" + sound_name)
	song_player.play()

	var sound_length: float = voice_player.stream.get_length()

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


func pop_card(card: Control) -> void:
	card.pivot_offset = card.size / 2
	var tween := create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.1)
	tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.1)


func reveal_cards(box: BoxContainer, start_idx: int) -> void:
	box.show()
	for i in range(4):
		var card = box.get_child(start_idx + i)
		card.show()
		card.modulate = Color(0.5, 0.5, 0.5, 1.0)

		card.scale = Vector2(0, 0)
		card.pivot_offset = card.size / 2

		var tween := create_tween()
		tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
		tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.15)\
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		await get_tree().create_timer(0.15).timeout


func play_random_task_sequence(is_replay: bool = false) -> void:
	if not is_replay:
		current_task_sequence.clear()
		for i in range(4):
			var random_sound := "da" if randf() < 0.5 else "taka"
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


func _on_repeat_button_pressed() -> void:
	if voice_player.playing or song_player.playing:
		return

	# 1. Останавливаем звуки в слотах
	for slot in top_slots_container.get_children():
		if slot.has_method("stop_sound"):
			slot.stop_sound()

	# 2. Блокируем всё на время повтора
	set_inventory_locked(true)
	check_button.disabled = true
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)

	# 3. Проигрываем последовательность
	await play_random_task_sequence(true)

	# 4. Разблокируем обратно
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)

	if lesson_stage == 1:
		set_inventory_locked(false)
		_on_slot_updated()


# Реплика Ушастика из папки lesson3 с паузами 1 сек до и после
func play_ushastik_voice(file_name: String) -> void:
	var path := "res://assets/sounds/lesson3/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	await pause_between_replica()
	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	await pause_between_replica()


func setup_cards() -> void:
	for i in range(rhythm_box.get_child_count()):
		var card = rhythm_box.get_child(i)
		if i < 4:
			card.show()
			card.modulate = Color(0.5, 0.5, 0.5, 1.0)
		else:
			card.hide()

	for card in clap_box.get_children():
		card.hide()


func set_inventory_locked(is_locked: bool) -> void:
	for box_name in ["HedgehogsBox", "BeesBox"]:
		var box = bottom_inventory_container.get_node(box_name)
		if box:
			for card in box.get_children():
				card.can_drag = not is_locked
				card.modulate = Color(0.5, 0.5, 0.5, 1.0) if is_locked else Color(1, 1, 1, 1)


func _on_slot_updated() -> void:
	if lesson_stage == 2:
		return
	var filled_slots := 0
	for slot in top_slots_container.get_children():
		if slot.current_card != null:
			filled_slots += 1

	check_button.disabled = (filled_slots < 4)

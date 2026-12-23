extends Control

# ============================================================
# УРОК 3: ритм-карточки и слоты
# ------------------------------------------------------------
# Логика морковок, конфетти, победы — в компоненте LessonProgress.
# Паузы до/после реплик Ушастика — как в уроке 7.
#
# ⭐ ИСПРАВЛЕНИЯ ДЛЯ МОБИЛЬНЫХ УСТРОЙСТВ:
# 1. Все кнопки срабатывают по button_down (момент касания),
#    а не по pressed (отпускание). На Android/iOS pressed может не прийти,
#    если палец ребёнка слегка сдвинулся при отпускании.
# 2. Для кнопок выставлен action_mode = ACTION_MODE_BUTTON_PRESS.
# 3. Добавлено подключение check_button (ранее сигнал не был подключён в _ready).
# 4. В _on_home_pressed() останавливаются все аудиоплееры и блокируется кнопка.
# 5. На время озвучки последовательности Ушастика кнопки «Повтор» и
#    «Проверить» заблокированы, чтобы не было двойных нажатий.
# ============================================================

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
	# ⭐ Для надёжного срабатывания на мобильных:
	# все кнопки срабатывают в момент касания (button_down),
	# а action_mode гарантирует реакцию по нажатию, а не по отпусканию.
	for btn in [start_button, home_button, repeat_button, check_button]:
		if btn:
			btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS

	# Подключаем кнопки через button_down
	if not home_button.button_down.is_connected(_on_home_pressed):
		home_button.button_down.connect(_on_home_pressed)
	if not start_button.button_down.is_connected(_on_start_button_pressed):
		start_button.button_down.connect(_on_start_button_pressed)
	if not repeat_button.button_down.is_connected(_on_repeat_button_pressed):
		repeat_button.button_down.connect(_on_repeat_button_pressed)
	# ⭐ ВАЖНО: ранее check_button вообще не был подключён в _ready()
	if not check_button.button_down.is_connected(_on_check_button_pressed):
		check_button.button_down.connect(_on_check_button_pressed)

	# Подключаем общий компонент прогресса
	progress = LessonProgress.new()
	add_child(progress)
	progress.setup(self)

	# Прячем игровые элементы до старта
	cards_container.hide()
	top_slots_container.hide()
	bottom_inventory_container.hide()
	setup_cards()

	# Подключаем сигнал от каждого слота
	for slot in top_slots_container.get_children():
		if not slot.slot_updated.is_connected(_on_slot_updated):
			slot.slot_updated.connect(_on_slot_updated)

	# На старте повтор заблокирован
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)

	# Создаём плеер для звука удаления карточки
	delete_sfx_player = AudioStreamPlayer.new()
	var delete_path := "res://assets/sounds/lesson3/deleteCard.mp3"
	if ResourceLoader.exists(delete_path):
		delete_sfx_player.stream = load(delete_path)
	add_child(delete_sfx_player)


# Возврат на карту.
# ⭐ Останавливаем все звуки и блокируем кнопку от двойного нажатия.
func _on_home_pressed() -> void:
	home_button.disabled = true

	voice_player.stop()
	rhythm_player.stop()
	song_player.stop()
	if delete_sfx_player:
		delete_sfx_player.stop()

	# Небольшая пауза (0.12 сек), чтобы успела проиграться анимация нажатия
	await get_tree().create_timer(0.12).timeout

	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_SCENE_PATH)
	else:
		push_error("Сцена карты не найдена: " + MAP_SCENE_PATH)
		home_button.disabled = false


# ============================================================
# ⭐ ПАУЗА МЕЖДУ РЕПЛИКАМИ
# ============================================================
func pause_between_replica() -> void:
	await get_tree().create_timer(REPLICA_PAUSE).timeout


# ============================================================
# ⭐ СТАРТ УРОКА
# ============================================================
func _on_start_button_pressed() -> void:
	if start_button.disabled:
		return
	start_button.disabled = true
	start_button.hide()

	await play_ushastik_voice("greetingRhythmRu.mp3")
	ushastic_container.ushastic_move_left()
	cards_container.show()
	await play_ushastik_voice("longSoundsRu.mp3")

	# Предзагрузка песни
	var song_path := "res://assets/sounds/lesson3/songPiano.mp3"
	if ResourceLoader.exists(song_path):
		song_player.stream = load(song_path)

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
	# Для повторного показа снова разрешаем кнопку
	start_button.disabled = false
	start_button.show()

	var tween := create_tween()
	tween.tween_property(start_button, "position:x", 100, 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished

	# Отвязываем старый обработчик «Начать»
	if start_button.button_down.is_connected(_on_start_button_pressed):
		start_button.button_down.disconnect(_on_start_button_pressed)

	# ⭐ ВАЖНО ДЛЯ МОБИЛЬНЫХ:
	# Ждём button_down (касание), а не pressed (отпускание)
	await start_button.button_down
	start_button.disabled = true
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
	# Пока Ушастик озвучивает задание, кнопки выключены
	check_button.disabled = true
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)

	clear_slots()

	# Ушастик загадывает ритм
	await play_random_task_sequence()

	# После озвучки включаем повтор и разблокируем карточки
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)
	set_inventory_locked(false)

	# Обновляем состояние кнопки «Проверить» (слоты пустые -> disabled)
	_on_slot_updated()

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
	if check_button.disabled:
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

		# Повторяем последовательность (кнопки остаются заблокированными)
		await play_random_task_sequence(true)

		# Разблокируем всё для новой попытки
		set_inventory_locked(false)
		check_button.disabled = true # слоты пустые, проверить нельзя
		repeat_button.disabled = false
		repeat_button.modulate = Color(1, 1, 1, 1)
		_on_slot_updated()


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

	# 3. Разблокируем карточки, повтор отключаем
	set_inventory_locked(false)
	repeat_button.disabled = true
	repeat_button.modulate = Color(1, 1, 1, 1)


# ============================================================
# ⭐ УНИВЕРСАЛЬНЫЕ ФУНКЦИИ
# ============================================================
func play_sequence(sound_name: String, start_idx: int, with_claps: bool = false) -> void:
	var sound_path := "res://assets/sounds/lesson3/" + sound_name
	if not ResourceLoader.exists(sound_path):
		print("⚠️ Звук не найден: ", sound_path)
		return

	voice_player.stream = load(sound_path)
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


# Повтор последовательности.
# ⭐ Защита от двойного нажатия и правильная блокировка кнопок.
func _on_repeat_button_pressed() -> void:
	if repeat_button.disabled:
		return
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


# Блокировка/разблокировка перетаскиваемых карточек.
# ⭐ На мобильных важно, чтобы can_drag корректно переключался:
# если can_drag = false, карточка не должна перехватывать drag.
func set_inventory_locked(is_locked: bool) -> void:
	for box_name in ["HedgehogsBox", "BeesBox"]:
		var box = bottom_inventory_container.get_node_or_null(box_name)
		if box:
			for card in box.get_children():
				card.can_drag = not is_locked
				card.modulate = Color(0.5, 0.5, 0.5, 1.0) if is_locked else Color(1, 1, 1, 1)


# Обновление доступности кнопки «Проверить» в зависимости от заполненности слотов
func _on_slot_updated() -> void:
	if lesson_stage == 2:
		return
	var filled_slots := 0
	for slot in top_slots_container.get_children():
		if slot.current_card != null:
			filled_slots += 1

	check_button.disabled = (filled_slots < 4)

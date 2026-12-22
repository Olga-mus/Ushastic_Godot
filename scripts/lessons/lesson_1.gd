extends Control

# ============================================================
# УРОК 1: «Кто поёт?» (Птичка и Мишка)
# Логика морковок, конфетти, победы и свободного режима
# вынесена в компонент LessonProgress.
# Паузы 1 сек до/после реплики Ушастика — как в уроке 7.
# ============================================================

# ------------------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ------------------------------------------------------------
@onready var start_button: Button = $MarginContainer/CustomButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var bear_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/BearButton
@onready var bird_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/BirdButton
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton
@onready var home_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/HomeButton

const MAP_SCENE_PATH := "res://scenes/map.tscn"
# ------------------------------------------------------------
# ЗВУКИ ЖИВОТНЫХ (Shuffle Bag)
# ------------------------------------------------------------
var bird_sounds: Array[AudioStream] = []
var bear_sounds: Array[AudioStream] = []
var bird_queue: Array[AudioStream] = []
var bear_queue: Array[AudioStream] = []

# ------------------------------------------------------------
# ЛОГИКА УРОКА
# ------------------------------------------------------------
var lesson_stage: int = 0 # 0 — знакомство, 1 — задание, 2 — свободный режим

var character_queue: Array[String] = []
var last_character: String = ""
var repeat_count: int = 0
var current_target: String = ""

# Последний прозвучавший звук животного (для кнопки «Повторить»)
var last_animal_sound: AudioStream = null

# Компонент прогресса урока (морковки, победа, конфетти)
var progress: LessonProgress

# Пауза до и после реплики Ушастика (сек)
const REPLICA_PAUSE := 1.0

# Цвета блокировки кнопок
const COLOR_LOCKED = Color(0.484, 0.541, 0.808, 1.0)
const COLOR_NORMAL = Color(1, 1, 1)


# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	home_button.pressed.connect(_on_home_pressed)
	# Создаём компонент прогресса и подключаем его к сцене урока
	progress = LessonProgress.new()
	add_child(progress)
	progress.setup(self)

	# Подключаем кнопки
	start_button.pressed.connect(_on_start_button_pressed)
	bird_button.pressed.connect(_on_bird_button_pressed)
	bear_button.pressed.connect(_on_bear_button_pressed)
	repeat_button.pressed.connect(_on_repeat_button_pressed)

	# На старте персонажи и повтор заблокированы
	set_button_lock_state(bear_button, true)
	set_button_lock_state(bird_button, true)
	set_button_lock_state(repeat_button, true)

	# Загружаем все 11 звуков для птички и мишки
	for i in range(1, 12):
		var path_bird := "res://assets/sounds/lesson1/task/%dbird.mp3" % i
		bird_sounds.append(load(path_bird))

		var path_bear := "res://assets/sounds/lesson1/task/%dbear.mp3" % i
		bear_sounds.append(load(path_bear))

func _on_home_pressed() -> void:
	# Небольшая пауза (0.12 сек), чтобы успела проиграться анимация нажатия на кнопку
	await get_tree().create_timer(0.12).timeout
	
	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_SCENE_PATH)
	else:
		push_error("Сцена карты не найдена: " + MAP_SCENE_PATH)

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
# ============================================================

# Пауза между репликами (1 сек)
func pause_between_replica() -> void:
	await get_tree().create_timer(REPLICA_PAUSE).timeout


# Реплика Ушастика из папки lesson1 с паузой 1 сек до и 1 сек после
func play_ushastik_voice(file_name: String) -> void:
	var path := "res://assets/sounds/lesson1/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	await pause_between_replica()
	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	await pause_between_replica()


# Случайный звук птички (с защитой от повторов через очередь).
# Без пауз — звучит как игровой SFX.
func play_random_bird_sound() -> void:
	last_animal_sound = get_random_bird_sound()
	voice_player.stream = last_animal_sound
	voice_player.play()
	await voice_player.finished


# Случайный звук мишки — без пауз
func play_random_bear_sound() -> void:
	last_animal_sound = get_random_bear_sound()
	voice_player.stream = last_animal_sound
	voice_player.play()
	await voice_player.finished


# Достаёт случайный звук птички из «мешка» (Shuffle Bag)
func get_random_bird_sound() -> AudioStream:
	if bird_queue.is_empty():
		bird_queue = bird_sounds.duplicate()
		bird_queue.shuffle()
	return bird_queue.pop_back()


# Достаёт случайный звук мишки из «мешка»
func get_random_bear_sound() -> AudioStream:
	if bear_queue.is_empty():
		bear_queue = bear_sounds.duplicate()
		bear_queue.shuffle()
	return bear_queue.pop_back()


# Блокирует/разблокирует кнопку и красит её
func set_button_lock_state(button: Control, is_locked: bool) -> void:
	button.disabled = is_locked
	button.modulate = COLOR_LOCKED if is_locked else COLOR_NORMAL


# Повторяет последний прозвучавший звук животного (без пауз)
func repeat_last_sound() -> void:
	if last_animal_sound != null:
		voice_player.stream = last_animal_sound
		voice_player.play()
		await voice_player.finished


# ============================================================
# СЦЕНАРИЙ УРОКА
# ============================================================

# Кнопка «Начать» / «Задание»
func _on_start_button_pressed() -> void:
	start_button.hide()

	# ЭТАП 0: Знакомство
	if lesson_stage == 0:
		await play_ushastik_voice("1Ru.mp3")

		# Ушастик смотрит направо, пока поёт птичка
		ushastic.get_node("Eyes").look_right()
		await play_ushastik_voice("2Ru.mp3")
		await play_random_bird_sound()

		# Возвращаем взгляд в центр
		ushastic.get_node("Eyes").look_center()
		set_button_lock_state(bird_button, false)

	# ЭТАП 1: Задание
	elif lesson_stage == 1:
		print("Начинаем задание!")

		await _on_task_button()
		await guess_sound()

		# ⭐ Разблокируем повтор после старта задания
		set_button_lock_state(repeat_button, false)


# Нажатие на птичку
func _on_bird_button_pressed() -> void:
	# ЭТАП 0: знакомство
	if lesson_stage == 0:
		print("Ребенок нажал на Птичку!")
		if not voice_player.playing:
			set_button_lock_state(bird_button, true)
			bird_button.get_node("Bird").play_swing()

			ushastic.get_node("Eyes").look_right()
			await play_random_bird_sound()
			ushastic.get_node("Eyes").look_center()
			await pause_between_replica()

			ushastic.get_node("Eyes").look_left()
			await play_ushastik_voice("3Ru.mp3")
			await play_random_bear_sound()
			ushastic.get_node("Eyes").look_center()

			set_button_lock_state(bear_button, false)

	# ЭТАП 1: ответ в задании
	elif lesson_stage == 1:
		await check_answer("bird")

	# ЭТАП 2: свободный режим
	elif lesson_stage == 2:
		if not voice_player.playing:
			set_button_lock_state(bird_button, true)
			set_button_lock_state(bear_button, true)

			bird_button.get_node("Bird").play_swing()
			await play_random_bird_sound()

			set_button_lock_state(bird_button, false)
			set_button_lock_state(bear_button, false)


# Нажатие на мишку
func _on_bear_button_pressed() -> void:
	# ЭТАП 0: знакомство
	if lesson_stage == 0:
		print("Ребенок нажал на Мишку!")
		if not voice_player.playing:
			set_button_lock_state(bear_button, true)
			bear_button.get_node("Bear").play_rotation()

			ushastic.get_node("Eyes").look_left()
			await play_random_bear_sound()
			ushastic.get_node("Eyes").look_center()
			await pause_between_replica()

			# Показываем кнопку «Задание», но задание ещё не началось
			lesson_stage = 1
			start_button.text = "Задание"
			start_button.show()

	# ЭТАП 1: ответ в задании
	elif lesson_stage == 1:
		await check_answer("bear")

	# ЭТАП 2: свободный режим
	elif lesson_stage == 2:
		if not voice_player.playing:
			set_button_lock_state(bird_button, true)
			set_button_lock_state(bear_button, true)

			bear_button.get_node("Bear").play_rotation()
			await play_random_bear_sound()

			set_button_lock_state(bird_button, false)
			set_button_lock_state(bear_button, false)


# Ушастик объясняет задание
func _on_task_button() -> void:
	await play_ushastik_voice("4Ru.mp3")


# Кнопка «Повторить звук»
func _on_repeat_button_pressed() -> void:
	# Повтор доступен в Задании (1) и в свободном режиме (2)
	if repeat_button.disabled:
		return
	if lesson_stage != 1 and lesson_stage != 2:
		return

	if not voice_player.playing and last_animal_sound != null:
		var bear_was_locked := bear_button.disabled
		var bird_was_locked := bird_button.disabled

		set_button_lock_state(bear_button, true)
		set_button_lock_state(bird_button, true)

		await repeat_last_sound()

		set_button_lock_state(bear_button, bear_was_locked)
		set_button_lock_state(bird_button, bird_was_locked)


# Загадывает следующий звук
func guess_sound() -> void:
	set_button_lock_state(bear_button, true)
	set_button_lock_state(bird_button, true)

	current_target = get_next_character()
	print("Загадан персонаж: ", current_target)

	if current_target == "bird":
		await play_random_bird_sound()
	else:
		await play_random_bear_sound()

	set_button_lock_state(bear_button, false)
	set_button_lock_state(bird_button, false)


# Умный генератор персонажа (защита от 3+ повторов подряд)
func get_next_character() -> String:
	if character_queue.is_empty():
		character_queue = ["bird", "bird", "bear", "bear"]
		character_queue.shuffle()

	var next_char: String = character_queue.pop_back()

	if next_char == last_character and repeat_count >= 2:
		next_char = "bear" if last_character == "bird" else "bird"
		character_queue.push_front(last_character)

	if next_char == last_character:
		repeat_count += 1
	else:
		last_character = next_char
		repeat_count = 1

	return next_char


# Проверка ответа ребёнка
func check_answer(chosen_character: String) -> void:
	if voice_player.playing:
		return

	set_button_lock_state(bear_button, true)
	set_button_lock_state(bird_button, true)

	# Визуальный отклик
	if chosen_character == "bird":
		bird_button.get_node("Bird").play_swing()
	else:
		bear_button.get_node("Bear").play_rotation()

	# --- ВЕРНЫЙ ОТВЕТ ---
	if chosen_character == current_target:
		print("ВЕРНО! Угадал: ", chosen_character)

		await progress.on_correct_answer()
		await pause_between_replica()

		if progress.is_all_carrots_collected():
			# Конфетти + победная мелодия + hoorayRu.mp3 + freeRu.mp3
			await progress.trigger_victory()

			# Переходим в свободный режим:
			# разблокируем птичку, мишку и кнопку повтора
			lesson_stage = 2
			set_button_lock_state(bear_button, false)
			set_button_lock_state(bird_button, false)
			set_button_lock_state(repeat_button, false)
		else:
			await guess_sound()

	# --- НЕВЕРНЫЙ ОТВЕТ ---
	else:
		print("ОШИБКА! Выбрано: ", chosen_character, ", а загадан был: ", current_target)

		await progress.on_wrong_answer()
		await pause_between_replica()

		await repeat_last_sound()

		set_button_lock_state(bear_button, false)
		set_button_lock_state(bird_button, false)

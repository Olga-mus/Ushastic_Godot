extends Control

# ============================================================
# УРОК 2: «Кто поёт?» (Белка и Лось)
# Логика морковок, конфетти, победы и свободного режима
# вынесена в компонент LessonProgress.
# Паузы 1 сек до/после каждой реплики Ушастика — как в уроке 7.
# ============================================================

# ------------------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ------------------------------------------------------------
@onready var start_button: Button = $MarginContainer/CustomButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var elk_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/ElkButton
@onready var squirrel_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/SquirrelButton
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton
@onready var home_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/HomeButton

const MAP_SCENE_PATH := "res://scenes/map.tscn"
# ------------------------------------------------------------
# ЗВУКИ ЖИВОТНЫХ (Shuffle Bag)
# ------------------------------------------------------------
var squirrel_sounds: Array[AudioStream] = []
var elk_sounds: Array[AudioStream] = []
var squirrel_queue: Array[AudioStream] = []
var elk_queue: Array[AudioStream] = []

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
	squirrel_button.pressed.connect(_on_squirrel_button_pressed)
	elk_button.pressed.connect(_on_elk_button_pressed)
	repeat_button.pressed.connect(_on_repeat_button_pressed)

	# На старте персонажи и повтор заблокированы
	set_button_lock_state(elk_button, true)
	set_button_lock_state(squirrel_button, true)
	set_button_lock_state(repeat_button, true)

	# Загружаем все 11 звуков для белки и лося
	for i in range(1, 12):
		var path_sq := "res://assets/sounds/lesson2/task/%dsq.mp3" % i
		squirrel_sounds.append(load(path_sq))

		var path_elk := "res://assets/sounds/lesson2/task/%delk.mp3" % i
		elk_sounds.append(load(path_elk))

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


# Реплика Ушастика из папки lesson2 с паузой 1 сек до и 1 сек после
func play_ushastik_voice(file_name: String) -> void:
	var path := "res://assets/sounds/lesson2/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	await pause_between_replica()
	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	await pause_between_replica()


# Реплика Ушастика из папки lesson1 — тоже с паузой до и после
func play_ushastik_voice_1(file_name: String) -> void:
	var path := "res://assets/sounds/lesson1/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	await pause_between_replica()
	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	await pause_between_replica()


# Случайный звук белки (с защитой от повторов через очередь).
# Без пауз — звучит как игровой SFX.
func play_random_squirrel_sound() -> void:
	last_animal_sound = get_random_squirrel_sound()
	voice_player.stream = last_animal_sound
	voice_player.play()
	await voice_player.finished


# Случайный звук лося — без пауз
func play_random_elk_sound() -> void:
	last_animal_sound = get_random_elk_sound()
	voice_player.stream = last_animal_sound
	voice_player.play()
	await voice_player.finished


# Достаёт случайный звук белки из «мешка» (Shuffle Bag)
func get_random_squirrel_sound() -> AudioStream:
	if squirrel_queue.is_empty():
		squirrel_queue = squirrel_sounds.duplicate()
		squirrel_queue.shuffle()
	return squirrel_queue.pop_back()


# Достаёт случайный звук лося из «мешка»
func get_random_elk_sound() -> AudioStream:
	if elk_queue.is_empty():
		elk_queue = elk_sounds.duplicate()
		elk_queue.shuffle()
	return elk_queue.pop_back()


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

		# Ушастик смотрит направо, пока поёт белка
		ushastic.get_node("Eyes").look_right()
		await play_ushastik_voice("2Ru.mp3")
		await play_random_squirrel_sound()

		# Возвращаем взгляд в центр
		ushastic.get_node("Eyes").look_center()
		set_button_lock_state(squirrel_button, false)

	# ЭТАП 1: Задание
	elif lesson_stage == 1:
		print("Начинаем задание!")

		await _on_task_button()
		await guess_sound()

		# Разблокируем повтор после старта задания
		set_button_lock_state(repeat_button, false)


# Нажатие на белку
func _on_squirrel_button_pressed() -> void:
	# ЭТАП 0: знакомство
	if lesson_stage == 0:
		print("Ребенок нажал на Белку!")
		if not voice_player.playing:
			set_button_lock_state(squirrel_button, true)
			squirrel_button.get_node("Squirrel").animate_shrink()
			squirrel_button.get_node("Squirrel").play_wag()

			ushastic.get_node("Eyes").look_right()
			await play_random_squirrel_sound()
			ushastic.get_node("Eyes").look_center()
			await pause_between_replica()

			ushastic.get_node("Eyes").look_left()
			await play_ushastik_voice("3Ru.mp3")
			await play_random_elk_sound()
			ushastic.get_node("Eyes").look_center()

			set_button_lock_state(elk_button, false)

	# ЭТАП 1: ответ в задании
	elif lesson_stage == 1:
		await check_answer("squirrel")

	# ЭТАП 2: свободный режим
	elif lesson_stage == 2:
		if not voice_player.playing:
			set_button_lock_state(squirrel_button, true)
			set_button_lock_state(elk_button, true)

			squirrel_button.get_node("Squirrel").play_wag()
			squirrel_button.get_node("Squirrel").animate_shrink()
			await play_random_squirrel_sound()

			set_button_lock_state(squirrel_button, false)
			set_button_lock_state(elk_button, false)


# Нажатие на лося
func _on_elk_button_pressed() -> void:
	# ЭТАП 0: знакомство
	if lesson_stage == 0:
		print("Ребенок нажал на Лося!")
		if not voice_player.playing:
			set_button_lock_state(elk_button, true)
			elk_button.get_node("Elk").animate_grow()
			elk_button.get_node("Elk").play_shake()

			ushastic.get_node("Eyes").look_left()
			await play_random_elk_sound()
			ushastic.get_node("Eyes").look_center()
			await pause_between_replica()

			# Показываем кнопку «Задание», но задание ещё не началось
			lesson_stage = 1
			start_button.text = "Задание"
			start_button.show()

	# ЭТАП 1: ответ в задании
	elif lesson_stage == 1:
		await check_answer("elk")

	# ЭТАП 2: свободный режим
	elif lesson_stage == 2:
		if not voice_player.playing:
			set_button_lock_state(squirrel_button, true)
			set_button_lock_state(elk_button, true)

			elk_button.get_node("Elk").animate_grow()
			elk_button.get_node("Elk").play_shake()
			await play_random_elk_sound()

			set_button_lock_state(squirrel_button, false)
			set_button_lock_state(elk_button, false)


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
		var elk_was_locked := elk_button.disabled
		var squirrel_was_locked := squirrel_button.disabled

		set_button_lock_state(elk_button, true)
		set_button_lock_state(squirrel_button, true)

		await repeat_last_sound()

		set_button_lock_state(elk_button, elk_was_locked)
		set_button_lock_state(squirrel_button, squirrel_was_locked)


# Загадывает следующий звук
func guess_sound() -> void:
	set_button_lock_state(elk_button, true)
	set_button_lock_state(squirrel_button, true)

	current_target = get_next_character()
	print("Загадан персонаж: ", current_target)

	if current_target == "squirrel":
		await play_random_squirrel_sound()
	else:
		await play_random_elk_sound()

	set_button_lock_state(elk_button, false)
	set_button_lock_state(squirrel_button, false)


# Умный генератор персонажа (защита от 3+ повторов подряд)
func get_next_character() -> String:
	if character_queue.is_empty():
		character_queue = ["squirrel", "squirrel", "elk", "elk"]
		character_queue.shuffle()

	var next_char: String = character_queue.pop_back()

	if next_char == last_character and repeat_count >= 2:
		next_char = "elk" if last_character == "squirrel" else "squirrel"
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

	set_button_lock_state(elk_button, true)
	set_button_lock_state(squirrel_button, true)

	# Визуальный отклик
	if chosen_character == "squirrel":
		await squirrel_button.get_node("Squirrel").animate_shrink()
		squirrel_button.get_node("Squirrel").play_wag()
	else:
		await elk_button.get_node("Elk").animate_grow()
		elk_button.get_node("Elk").play_shake()

	# --- ВЕРНЫЙ ОТВЕТ ---
	if chosen_character == current_target:
		print("ВЕРНО! Угадал: ", chosen_character)

		# Ушастик прыгает, successRu.mp3, закрашивается морковка
		await progress.on_correct_answer()
		await pause_between_replica()

		if progress.is_all_carrots_collected():
			# Конфетти + победная мелодия + hoorayRu.mp3 + freeRu.mp3
			await progress.trigger_victory()

			# Переходим в свободный режим:
			# разблокируем белку, лося и кнопку повтора
			lesson_stage = 2
			set_button_lock_state(elk_button, false)
			set_button_lock_state(squirrel_button, false)
			set_button_lock_state(repeat_button, false)
		else:
			await guess_sound()

	# --- НЕВЕРНЫЙ ОТВЕТ ---
	else:
		print("ОШИБКА! Выбрано: ", chosen_character, ", а загадан был: ", current_target)

		await progress.on_wrong_answer()
		await pause_between_replica()

		await repeat_last_sound()

		set_button_lock_state(elk_button, false)
		set_button_lock_state(squirrel_button, false)

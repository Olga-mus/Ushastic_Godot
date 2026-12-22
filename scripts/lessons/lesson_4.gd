extends Control

# ============================================================
# УРОК 4: «Высокие и низкие звуки» (Пианино)
# Логика морковок, конфетти, победы — в компоненте LessonProgress.
# Паузы до/после реплик Ушастика — как в уроке 7.
# ============================================================

# ============================================================
# ⭐ СОСТОЯНИЯ УРОКА (Конечный автомат)
# ============================================================
enum State {
	IDLE,
	SHOWING_UP,
	WAITING_UP,
	SHOWING_DOWN,
	WAITING_DOWN,
	TASK,
	SHOWING_QUIZ,
	WAITING_QUIZ,
	FREE_MODE
}

var current_state: State = State.IDLE

# ============================================================
# ⭐ ССЫЛКИ НА УЗЛЫ
# ============================================================
const SEQUENCE_UP = ["Key_C", "Key_D", "Key_E", "Key_F", "Key_G", "Key_A", "Key_B"]
const SEQUENCE_DOWN = ["Key_B", "Key_A", "Key_G", "Key_F", "Key_E", "Key_D", "Key_C"]

# ⭐ ТАЙМИНГИ
const DELAY_BETWEEN_NOTES = 0.15
const QUIZ_NOTE_DELAY = 0.75
const REPLICA_PAUSE := 1.0

@onready var piano: Control = $MarginContainer/VBoxContainer/PersonsContainer/Piano
@onready var start_button: Button = $MarginContainer/CustomButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic

# ⭐ ССЫЛКА НА ВТОРОГО УШАСТИКА (прыгающего)
@onready var jumping_ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/JumpingUshastic
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton
@onready var home_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/HomeButton

const MAP_SCENE_PATH := "res://scenes/map.tscn"
# ============================================================
# ⭐ ПЕРЕМЕННЫЕ ЛОГИКИ
# ============================================================
var current_key_index: int = 0
var active_sequence: Array = []

var quiz_direction_queue: Array[String] = []
var last_direction: String = ""
var direction_repeat_count: int = 0

var quiz_notes_pressed: Array[String] = []
var eval_timer: Timer
var is_repeating: bool = false

# Компонент прогресса урока (морковки, победа, конфетти)
var progress: LessonProgress


# ============================================================
# ⭐ ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	home_button.pressed.connect(_on_home_pressed)
	# Создаём компонент прогресса и подключаем его к сцене урока
	progress = LessonProgress.new()
	add_child(progress)
	progress.setup(self)

	piano.hide()
	jumping_ushastic.hide()

	start_button.pressed.connect(_on_start_button_pressed)
	piano.key_played.connect(_on_piano_key_played)

	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
	repeat_button.pressed.connect(_on_repeat_button_pressed)

	eval_timer = Timer.new()
	eval_timer.one_shot = true
	eval_timer.wait_time = 2.0
	eval_timer.timeout.connect(_evaluate_quiz_direction)
	add_child(eval_timer)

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

	piano.lock_keys(true)
	await play_voice("greetingRu.mp3")

	var tween := create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.4, 0.4), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	piano.show()
	await _start_phase_up()


# ============================================================
# ⭐ ЭТАПЫ УРОКА (Обучение)
# ============================================================
func _start_phase_up() -> void:
	current_state = State.SHOWING_UP
	active_sequence = SEQUENCE_UP
	current_key_index = 0

	await play_voice("goToHighSoundsRu.mp3")
	await _demonstrate_sequence(active_sequence)
	await play_voice("repeatRu.mp3")

	piano.lock_keys(false)
	current_state = State.WAITING_UP


func _start_phase_down() -> void:
	current_state = State.SHOWING_DOWN
	active_sequence = SEQUENCE_DOWN
	current_key_index = 0

	await play_voice("goToLowSoundsRu.mp3")
	await _demonstrate_sequence(active_sequence)
	await play_voice("repeatRu.mp3")

	piano.lock_keys(false)
	current_state = State.WAITING_DOWN


func _start_phase_task() -> void:
	current_state = State.TASK
	print("Переход к Заданию!")
	_show_button_as_task()


# ============================================================
# ⭐ ВИКТОРИНА (Задание)
# ============================================================
func _on_task_button_pressed() -> void:
	start_button.hide()

	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)

	await play_voice("taskRu.mp3")

	quiz_direction_queue.clear()
	await _start_quiz_round()


func _get_next_direction() -> String:
	if quiz_direction_queue.is_empty():
		quiz_direction_queue = ["up", "up", "down", "down"]
		quiz_direction_queue.shuffle()

	var next_dir: String = quiz_direction_queue.pop_back()

	if next_dir == last_direction and direction_repeat_count >= 2:
		next_dir = "down" if last_direction == "up" else "up"
		quiz_direction_queue.push_front(last_direction)

	if next_dir == last_direction:
		direction_repeat_count += 1
	else:
		last_direction = next_dir
		direction_repeat_count = 1

	return next_dir


func _start_quiz_round() -> void:
	print("--- РАУНД ВИКТОРИНЫ ", progress.carrots_collected + 1, " ---")

	current_state = State.SHOWING_QUIZ
	piano.lock_keys(true)

	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)

	quiz_notes_pressed.clear()
	eval_timer.stop()

	var direction := _get_next_direction()
	active_sequence = SEQUENCE_UP if direction == "up" else SEQUENCE_DOWN
	current_key_index = 0

	print("Ушастик загадал (", direction, "): ", active_sequence)

	for key_name in active_sequence:
		var sound = piano.white_keys.get_node(key_name).note_sound
		piano._play_sound(sound)
		await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout

	await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout

	print("Ждем ответа ребенка...")
	piano.lock_keys(false)
	current_state = State.WAITING_QUIZ

	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)


func _on_repeat_button_pressed() -> void:
	if current_state != State.WAITING_QUIZ or is_repeating:
		return

	if voice_player.playing:
		return

	is_repeating = true

	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
	piano.lock_keys(true)
	eval_timer.stop()
	quiz_notes_pressed.clear()

	for key_name in active_sequence:
		var sound = piano.white_keys.get_node(key_name).note_sound
		piano._play_sound(sound)
		await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout

	await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout

	piano.lock_keys(false)
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)
	is_repeating = false


func _evaluate_quiz_direction() -> void:
	if current_state != State.WAITING_QUIZ:
		return

	if quiz_notes_pressed.size() < 2:
		return

	current_state = State.SHOWING_QUIZ
	piano.lock_keys(true)

	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)

	var notes_order = ["Key_C", "Key_D", "Key_E", "Key_F", "Key_G", "Key_A", "Key_B"]

	var pressed_indices: Array[int] = []
	for note in quiz_notes_pressed:
		pressed_indices.append(notes_order.find(note))

	var is_correct := false

	if active_sequence == SEQUENCE_UP:
		is_correct = true
		for i in range(1, pressed_indices.size()):
			if pressed_indices[i] <= pressed_indices[i - 1]:
				is_correct = false
				break
	elif active_sequence == SEQUENCE_DOWN:
		is_correct = true
		for i in range(1, pressed_indices.size()):
			if pressed_indices[i] >= pressed_indices[i - 1]:
				is_correct = false
				break

	if is_correct:
		print("ВЕРНО! Направление соблюдено.")

		# Ушастик прыгает, successRu.mp3, закрашивается морковка
		await progress.on_correct_answer()
		await pause_between_replica()

		if progress.is_all_carrots_collected():
			# Конфетти + Victory + hoorayRu.mp3 + freeRu.mp3
			await progress.trigger_victory()

			current_state = State.FREE_MODE
			piano.lock_keys(false)
			print("Свободный режим! Играем в свое удовольствие.")
		else:
			await pause_between_replica()
			await _start_quiz_round()
	else:
		print("НЕВЕРНО! Направление сбилось.")

		# Ушастик грустит, failRu.mp3
		await progress.on_wrong_answer()
		await pause_between_replica()

		# Повторяем последовательность, чтобы ребёнок послушал ещё раз
		for key_name in active_sequence:
			var sound = piano.white_keys.get_node(key_name).note_sound
			piano._play_sound(sound)
			await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout

		await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout
		quiz_notes_pressed.clear()
		piano.lock_keys(false)
		current_state = State.WAITING_QUIZ

		repeat_button.disabled = false
		repeat_button.modulate = Color(1, 1, 1, 1)


# ============================================================
# ⭐ ОБРАБОТКА НАЖАТИЙ РЕБЕНКА
# ============================================================
func _on_piano_key_played(note_name) -> void:
	if current_state != State.WAITING_UP and current_state != State.WAITING_DOWN and current_state != State.WAITING_QUIZ:
		return

	if current_state == State.WAITING_QUIZ:
		quiz_notes_pressed.append(note_name)
		eval_timer.start()
		return

	var expected_note = active_sequence[current_key_index]

	if note_name == expected_note:
		current_key_index += 1

		if current_key_index >= active_sequence.size():
			piano.lock_keys(true)

			if current_state == State.WAITING_UP:
				await _start_phase_down()
			elif current_state == State.WAITING_DOWN:
				await get_tree().create_timer(0.5).timeout
				_start_phase_task()
	else:
		piano.show_hint(expected_note)


# ============================================================
# ⭐ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
# ============================================================

# ⭐ Прыгающий Ушастик демонстрирует последовательность
func _demonstrate_sequence(sequence: Array) -> void:
	jumping_ushastic.show()

	var first_key = piano.white_keys.get_node(sequence[0])
	jumping_ushastic.global_position = first_key.global_position + Vector2(first_key.size.x / 2, -100)

	for key_name in sequence:
		var key_node = piano.white_keys.get_node(key_name)
		var target_pos = key_node.global_position + Vector2(key_node.size.x / 2, -100)

		var tween := create_tween()
		tween.tween_property(jumping_ushastic, "global_position", target_pos, 0.2)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		await tween.finished

		await piano.play_note_visually(key_name)
		await get_tree().create_timer(DELAY_BETWEEN_NOTES).timeout

	jumping_ushastic.hide()


func _show_button_as_task() -> void:
	start_button.text = "Задание"
	start_button.show()

	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)

	start_button.pressed.connect(_on_task_button_pressed)


# Реплика Ушастика из папки lesson4 с паузами 1 сек до и после
func play_voice(file_name: String) -> void:
	var path := "res://assets/sounds/lesson4/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)
		return

	await pause_between_replica()
	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	await pause_between_replica()

extends Control
# Урок 6

@onready var start_button: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var fox_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/FoxButton
@onready var wolf_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/WolfButton
@onready var note: TextureRect = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Note
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton

const PIANO_DIR := "res://assets/sounds/lesson4/piano/"

# Порядок по высоте: До, Ре, Ми, Фа, Соль, Ля, Си
const NOTE_NAMES := ["C", "D", "E", "F", "G", "A", "B"]

# Минимальный интервал: 2 = терция (до-ми)
# Максимальный: 6 — разрешает все интервалы кроме соседних (секунд)
const MIN_STEP := 2
const MAX_STEP := 6

var wolf_note_path: String = ""
var fox_note_path: String = ""
var target_note_path: String = ""
var target_character: String = "" # "fox" или "wolf"
var note_player: AudioStreamPlayer

# Переменные для перетаскивания нотки
var can_drag_note: bool = false
var is_dragging_note: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var note_original_parent: Node
var note_original_position: Vector2


func _ready() -> void:
	print("--- Урок загружен ---")

	# Отдельный плеер для нот, чтобы клики не прерывали голос Ушастика
	note_player = AudioStreamPlayer.new()
	add_child(note_player)

	# Запоминаем, где нотка жила изначально
	note_original_parent = note.get_parent()
	note_original_position = note.position
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE # клики ловим вручную через _input

	# Подключаем сигналы в коде
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)
	if not wolf_button.pressed.is_connected(_on_wolf_button_pressed):
		wolf_button.pressed.connect(_on_wolf_button_pressed)
	if not fox_button.pressed.is_connected(_on_fox_button_pressed):
		fox_button.pressed.connect(_on_fox_button_pressed)
	if not repeat_button.pressed.is_connected(_on_repeat_button_pressed):
		repeat_button.pressed.connect(_on_repeat_button_pressed)

	# Прячем персонажей и нотку до старта
	fox_button.hide()
	wolf_button.hide()
	note.hide()

	# Блокируем кнопки лисы, волка и повтор в начале
	set_character_active(fox_button, false)
	set_character_active(wolf_button, false)
	set_character_active(repeat_button, false)

	# Выбираем случайные контрастные ноты
	pick_random_contrasting_notes()


func set_character_active(button: Button, active: bool) -> void:
	button.disabled = not active
	if active:
		button.modulate = Color(1.0, 1.0, 1.0, button.modulate.a)
	else:
		button.modulate = Color(0.65, 0.65, 0.65, button.modulate.a)


func set_button_text(text_value: String) -> void:
	start_button.text = text_value
	for child in start_button.get_children():
		if child is Label:
			child.text = text_value


func pick_random_contrasting_notes() -> void:
	var available := []
	var total_notes := NOTE_NAMES.size()

	for i in total_notes:
		var note_name: String = NOTE_NAMES[i]
		var path := PIANO_DIR + note_name + ".ogg"
		if ResourceLoader.exists(path):
			available.append({
				"name": note_name,
				"path": path,
				"idx": i
			})
		else:
			print("⚠️ Не найден файл: ", path)

	if available.size() < 2:
		print("❌ ОШИБКА: В папке piano меньше 2 доступных нот!")
		return

	var pairs := []
	for a in available.size():
		for b in range(a + 1, available.size()):
			var linear_diff: int = abs(available[a].idx - available[b].idx)
			var circular_diff: int = min(linear_diff, total_notes - linear_diff)

			if circular_diff >= MIN_STEP and circular_diff <= MAX_STEP:
				pairs.append([available[a], available[b]])

	if pairs.is_empty():
		print("⚠️ Нет пар с нужным интервалом, берём противоположные ноты")
		pairs.append([available[0], available[int(available.size() / 2.0)]])

	var pair = pairs.pick_random()

	if randi() % 2 == 0:
		wolf_note_path = pair[0].path
		fox_note_path = pair[1].path
	else:
		wolf_note_path = pair[1].path
		fox_note_path = pair[0].path

	print("🎵 Ноты урока: Волк = ", wolf_note_path.get_file(),
		", Лиса = ", fox_note_path.get_file())


func select_target_note() -> void:
	if randi() % 2 == 0:
		target_character = "fox"
		target_note_path = fox_note_path
	else:
		target_character = "wolf"
		target_note_path = wolf_note_path

	print("🎯 Загадана нота: ", target_character, " -> ", target_note_path.get_file())


func _on_start_button_pressed() -> void:
	print("--- Нажата кнопка Начать ---")
	start_button.hide()

	show_characters_smoothly()
	await get_tree().create_timer(0.5).timeout

	# 1. Приветствие
	await play_voice("greetingRu.mp3")
	await pause_between_replica()

	# 2. Знакомство с лисой
	await play_voice("foxRu.mp3")
	await pause_between_replica()
	set_character_active(fox_button, true)

	await fox_button.pressed
	set_character_active(fox_button, false)
	await pause_between_replica()

	# 3. Знакомство с волком
	await play_voice("wolfRu.mp3")
	await pause_between_replica()
	set_character_active(wolf_button, true)

	await wolf_button.pressed
	set_character_active(wolf_button, false)
	await pause_between_replica()

	# 4. Перепривязываем кнопку на этап "Задание"
	show_task_button()


func show_task_button() -> void:
	set_button_text("Задание")

	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)
	if not start_button.pressed.is_connected(_on_task_button_pressed):
		start_button.pressed.connect(_on_task_button_pressed)

	start_button.show()


func _on_task_button_pressed() -> void:
	print("--- Нажата кнопка Задание ---")
	start_button.hide()

	select_target_note()

	await play_voice("taskRu.mp3")
	await pause_between_replica()

	note.show()
	note.modulate = Color(1, 1, 1, 1)
	await play_target_note()
	await pause_between_replica()

	# Разблокируем лису, волка и кнопку повтора; разрешаем тащить нотку
	set_character_active(fox_button, true)
	set_character_active(wolf_button, true)
	set_character_active(repeat_button, true)
	can_drag_note = true

	print("Задание озвучено. Загадана нота: ", target_character)


func _on_repeat_button_pressed() -> void:
	print("Повтор загаданной ноты")
	if target_note_path == "":
		return

	# Пульсация без изменения размера — через прозрачность (modulate)
	note.modulate = Color(1, 1, 1, 1)
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(note, "modulate:a", 0.4, 0.25)
	tween.tween_property(note, "modulate:a", 1.0, 0.25)

	await play_target_note()

	if tween.is_valid():
		tween.kill()
	note.modulate = Color(1, 1, 1, 1)


func play_target_note() -> void:
	if target_note_path == "" or not ResourceLoader.exists(target_note_path):
		print("⚠️ Целевая нота не найдена: ", target_note_path)
		return

	note_player.stream = load(target_note_path)
	note_player.play()
	await note_player.finished


# --- ПЕРЕТАСКИВАНИЕ НОТКИ ---

func _input(event: InputEvent) -> void:
	if not can_drag_note or not note.visible:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var mouse_pos := get_global_mouse_position()
			if note.get_global_rect().has_point(mouse_pos):
				start_note_drag()
				get_viewport().set_input_as_handled()
		elif is_dragging_note:
			finish_note_drag()
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion and is_dragging_note:
		note.global_position = get_global_mouse_position() - drag_offset
		get_viewport().set_input_as_handled()


func start_note_drag() -> void:
	is_dragging_note = true
	drag_offset = get_global_mouse_position() - note.global_position
	note_original_position = note.position

	# Переносим нотку на корень, чтобы контейнеры не мешали движению
	if note.get_parent() != self:
		note.reparent(self, true)


func finish_note_drag() -> void:
	is_dragging_note = false
	var mouse_pos := get_global_mouse_position()

	if fox_button.get_global_rect().has_point(mouse_pos):
		give_note_to_character("fox", fox_button)
	elif wolf_button.get_global_rect().has_point(mouse_pos):
		give_note_to_character("wolf", wolf_button)
	else:
		return_note_to_original()


func give_note_to_character(chosen_character: String, target_button: Button) -> void:
	# Блокируем всё на время анимации
	can_drag_note = false
	set_character_active(fox_button, false)
	set_character_active(wolf_button, false)
	set_character_active(repeat_button, false)

	# Центр персонажа, куда полетит нотка
	var target_center: Vector2 = target_button.get_global_rect().get_center()
	var target_pos: Vector2 = target_center - note.size * 0.5

	# Нотка летит к персонажу и растворяется
	var tween = create_tween().set_parallel(true)
	tween.tween_property(note, "global_position", target_pos, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(note, "modulate:a", 0.0, 0.25)
	await tween.finished

	# Нотка "исчезла" внутри персонажа
	note.hide()

	var is_correct := check_answer(chosen_character)

	if is_correct:
		# Нотка отдана — остаётся скрытой, ждём следующего этапа
		print("Нотка отдана ", chosen_character)
	else:
		# Через паузу возвращаем нотку Ушастику, чтобы можно было попробовать снова
		await get_tree().create_timer(0.8).timeout
		return_note_to_original()
		note.modulate = Color(1, 1, 1, 1)
		note.show()
		set_character_active(fox_button, true)
		set_character_active(wolf_button, true)
		set_character_active(repeat_button, true)
		can_drag_note = true


func check_answer(chosen_character: String) -> bool:
	if chosen_character == target_character:
		print("Верно!")
		return true
	else:
		print("Неверно!")
		return false


func return_note_to_original() -> void:
	if note.get_parent() != note_original_parent:
		note.reparent(note_original_parent, false)
	note.position = note_original_position


# --- КЛИКИ ПО ПЕРСОНАЖАМ (ПРОСЛУШИВАНИЕ) ---

func _on_wolf_button_pressed() -> void:
	print("Клик по волку")
	play_character_note(wolf_button, wolf_note_path)


func _on_fox_button_pressed() -> void:
	print("Клик по лисе")
	play_character_note(fox_button, fox_note_path)


func play_character_note(button: Button, note_path: String) -> void:
	if note_path == "" or not ResourceLoader.exists(note_path):
		print("⚠️ Нота не найдена: ", note_path)
		return

	note_player.stream = load(note_path)
	note_player.play()

	var tween = create_tween()
	button.scale = Vector2(1.08, 1.08)
	tween.tween_property(button, "scale", Vector2(1.0, 1.0), 0.2)


func show_characters_smoothly() -> void:
	fox_button.show()
	wolf_button.show()

	fox_button.modulate = Color(0.65, 0.65, 0.65, 0.0)
	wolf_button.modulate = Color(0.65, 0.65, 0.65, 0.0)

	var tween = create_tween().set_parallel(true)
	tween.tween_property(fox_button, "modulate:a", 1.0, 0.5)
	tween.tween_property(wolf_button, "modulate:a", 1.0, 0.5)


func pause_between_replica() -> void:
	await get_tree().create_timer(1.0).timeout


func play_voice(file_name: String):
	var path = "res://assets/sounds/lesson6/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)


func play_voice_1(file_name: String):
	var path = "res://assets/sounds/lesson1/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)

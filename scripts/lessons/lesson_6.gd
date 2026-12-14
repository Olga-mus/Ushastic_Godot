extends Control
# Урок 6

@onready var start_button: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var fox_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/FoxButton
@onready var wolf_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/WolfButton
@onready var note: TextureRect = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Note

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


func _ready() -> void:
	print("--- Урок загружен ---")

	# Отдельный плеер для нот, чтобы клики не прерывали голос Ушастика
	note_player = AudioStreamPlayer.new()
	add_child(note_player)

	# Подключаем сигналы в коде (с проверкой, чтобы не подключить дважды)
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)
	if not wolf_button.pressed.is_connected(_on_wolf_button_pressed):
		wolf_button.pressed.connect(_on_wolf_button_pressed)
	if not fox_button.pressed.is_connected(_on_fox_button_pressed):
		fox_button.pressed.connect(_on_fox_button_pressed)

	# Прячем персонажей и нотку до старта
	fox_button.hide()
	wolf_button.hide()
	note.hide()

	# Блокируем кнопки лисы и волка на старте
	set_character_active(fox_button, false)
	set_character_active(wolf_button, false)

	# Выбираем случайные контрастные ноты
	pick_random_contrasting_notes()


func set_character_active(button: Button, active: bool) -> void:
	button.disabled = not active
	if active:
		button.modulate = Color(1.0, 1.0, 1.0, button.modulate.a)
	else:
		# Неактивный персонаж приглушён, чтобы ребёнок видел, кого можно нажать
		button.modulate = Color(0.65, 0.65, 0.65, button.modulate.a)


func set_button_text(text_value: String) -> void:
	start_button.text = text_value
	# Если CustomButtom — это кнопка с дочерним Label, обновляем и его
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
			# Расстояние по кругу, чтобы B и C тоже считались соседями
			var circular_diff: int = min(linear_diff, total_notes - linear_diff)

			if circular_diff >= MIN_STEP and circular_diff <= MAX_STEP:
				pairs.append([available[a], available[b]])

	if pairs.is_empty():
		print("⚠️ Нет пар с нужным интервалом, берём противоположные ноты")
		pairs.append([available[0], available[int(available.size() / 2.0)]])

	var pair = pairs.pick_random()

	# Случайно распределяем, кому какая нота
	if randi() % 2 == 0:
		wolf_note_path = pair[0].path
		fox_note_path = pair[1].path
	else:
		wolf_note_path = pair[1].path
		fox_note_path = pair[0].path

	print("🎵 Ноты урока: Волк = ", wolf_note_path.get_file(),
		", Лиса = ", fox_note_path.get_file())


func select_target_note() -> void:
	# Запоминаем, чью ноту загадал Ушастик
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
	await get_tree().create_timer(0.5).timeout # Ждём, пока персонажи проявятся

	# 1. Приветствие
	await play_voice("greetingRu.mp3")
	await pause_between_replica()

	# 2. Знакомство с лисой
	await play_voice("foxRu.mp3")
	await pause_between_replica()
	set_character_active(fox_button, true)

	# Ждём клика по лисе
	await fox_button.pressed
	set_character_active(fox_button, false)
	await pause_between_replica()

	# 3. Знакомство с волком
	await play_voice("wolfRu.mp3")
	await pause_between_replica()
	set_character_active(wolf_button, true)

	# Ждём клика по волку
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

	# Запоминаем ноту лисы или волка для загадки
	select_target_note()

	# Ушастик говорит задание
	await play_voice("taskRu.mp3")
	await pause_between_replica()

	# Показываем фиолетовую нотку и поём загаданную ноту
	note.show()
	await play_target_note()
	await pause_between_replica()

	# --- СЛЕДУЮЩИЙ ШАГ: ожидание ответа ребёнка ---
	# Здесь можно разблокировать кнопки лисы и волка для выбора ответа:
	set_character_active(fox_button, true)
	set_character_active(wolf_button, true)
	print("Задание озвучено. Загадана нота: ", target_character)


func play_target_note() -> void:
	if target_note_path == "" or not ResourceLoader.exists(target_note_path):
		print("⚠️ Целевая нота не найдена: ", target_note_path)
		return

	note_player.stream = load(target_note_path)
	note_player.play()
	await note_player.finished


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

	# Визуальный отклик через масштаб (не конфликтует с modulate)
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

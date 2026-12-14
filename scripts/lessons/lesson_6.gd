extends Control
# ============================================================
# УРОК 6: «Кто поёт так же?»
# Персонажи: Ушастик (центр), Лиса (слева), Волк (справа).
# Механика: Ушастик загадывает ноту. Ребёнок слушает лису и волка,
# перетаскивает фиолетовую нотку к тому, кто спел так же.
# Для детей 3–5 лет: ноты фиксируются на урок, лиса всегда выше волка.
# ============================================================

# ------------------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ------------------------------------------------------------
@onready var start_button: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var fox_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/FoxButton
@onready var wolf_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/WolfButton
@onready var note: TextureRect = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Note
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton

# Ушастик — нужен для анимаций jump_ushastic() и play_fail()
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic

# Морковки (прогресс выполнения 3 раундов)
@onready var body_one: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1/body
@onready var tail_one: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1/tail
@onready var body_two: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2/body
@onready var tail_two: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2/tail
@onready var body_three: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3/body
@onready var tail_three: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3/tail

# Эффекты и звуки победы/интерфейса
@onready var confetti_particles = $ConfettiParticles
@onready var sfx_player = $SfxPlayer
@onready var victory_player = $Victory

# ------------------------------------------------------------
# КОНСТАНТЫ
# ------------------------------------------------------------
# Путь к папке с нотами (фортепиано)
const PIANO_DIR := "res://assets/sounds/lesson4/piano/"

# Порядок нот по высоте от самой низкой к самой высокой
const NOTE_NAMES := ["C", "D", "E", "F", "G", "A", "B"]

# Минимальный интервал между волком и лисой: 2 = терция (например, C–E)
# Максимальный интервал: 6 (септима C–B). Если нужно мягче — поставь 4 или 5.
const MIN_STEP := 2
const MAX_STEP := 6

# Количество раундов = количество морковок
const MAX_CARROWS: int = 3

# Цвета пустых и заполненных морковок
const BODY_EMPTY_COLOR = Color(1.0, 0.6, 0.0, 0.3)
const TAIL_EMPTY_COLOR = Color(0.2, 0.8, 0.2, 0.3)
const BODY_FILLED_COLOR = Color(1.0, 0.6, 0.0, 1.0)
const TAIL_FILLED_COLOR = Color(0.2, 0.8, 0.2, 1.0)

# ------------------------------------------------------------
# ПЕРЕМЕННЫЕ ЛОГИКИ
# ------------------------------------------------------------
# Зафиксированные на весь урок ноты персонажей
var wolf_note_path: String = ""
var fox_note_path: String = ""

# Текущая загадка Ушастика
var target_note_path: String = ""
var target_character: String = ""        # "fox" или "wolf"
var previous_target_character: String = "" # Кто был загадан в прошлом раунде

# Отдельный плеер для проигрывания нот (чтобы не прерывать голос Ушастика)
var note_player: AudioStreamPlayer

# Переменные для перетаскивания фиолетовой нотки
var can_drag_note: bool = false
var is_dragging_note: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var note_original_parent: Node
var note_original_position: Vector2

# Состояние раундов
var carrots_collected: int = 0
var is_task_active: bool = false
var is_busy: bool = false # Блокирует ввод во время анимаций и диалогов


# ============================================================
# ИНИЦИАЛИЗАЦИЯ УРОКА
# ============================================================
func _ready() -> void:
	print("--- Урок 6 загружен ---")

	# Создаём отдельный аудиоплеер для нот
	note_player = AudioStreamPlayer.new()
	add_child(note_player)

	# Запоминаем исходное положение нотки, чтобы возвращать её обратно
	note_original_parent = note.get_parent()
	note_original_position = note.position
	# Клики по нотке ловим вручную в _input(), поэтому mouse_filter отключаем
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Подключаем сигналы кнопок (с проверкой, чтобы не подключить дважды)
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)
	if not wolf_button.pressed.is_connected(_on_wolf_button_pressed):
		wolf_button.pressed.connect(_on_wolf_button_pressed)
	if not fox_button.pressed.is_connected(_on_fox_button_pressed):
		fox_button.pressed.connect(_on_fox_button_pressed)
	if not repeat_button.pressed.is_connected(_on_repeat_button_pressed):
		repeat_button.pressed.connect(_on_repeat_button_pressed)

	# Прячем персонажей и нотку до старта урока
	fox_button.hide()
	wolf_button.hide()
	note.hide()

	# Блокируем кнопки персонажей и повтора на старте
	set_character_active(fox_button, false)
	set_character_active(wolf_button, false)
	set_character_active(repeat_button, false)

	# Делаем морковки пустыми (полупрозрачными)
	body_one.modulate = BODY_EMPTY_COLOR
	tail_one.modulate = TAIL_EMPTY_COLOR
	body_two.modulate = BODY_EMPTY_COLOR
	tail_two.modulate = TAIL_EMPTY_COLOR
	body_three.modulate = BODY_EMPTY_COLOR
	tail_three.modulate = TAIL_EMPTY_COLOR

	# Конфетти выключено до победы
	confetti_particles.emitting = false

	# Один раз выбираем случайную пару нот: волк ниже, лиса выше.
	# Внутри урока они больше не меняются!
	pick_random_contrasting_notes()


# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ИНТЕРФЕЙСА
# ============================================================

# Включает/выключает кнопку персонажа и меняет её яркость
func set_character_active(button: Button, active: bool) -> void:
	button.disabled = not active
	if active:
		button.modulate = Color(1.0, 1.0, 1.0, button.modulate.a)
	else:
		# Неактивный персонаж становится приглушённо-серым
		button.modulate = Color(0.65, 0.65, 0.65, button.modulate.a)


# Меняет надпись на главной кнопке (Начать / Задание)
func set_button_text(text_value: String) -> void:
	start_button.text = text_value
	for child in start_button.get_children():
		if child is Label:
			child.text = text_value


# ============================================================
# ВЫБОР СЛУЧАЙНЫХ НОТ ДЛЯ ЛИСЫ И ВОЛКА (ОДИН РАЗ НА УРОК)
# ============================================================
func pick_random_contrasting_notes() -> void:
	var available := []
	var total_notes := NOTE_NAMES.size()

	# Собираем только реально существующие файлы нот
	for i in total_notes:
		var note_name: String = NOTE_NAMES[i]
		var path := PIANO_DIR + note_name + ".ogg"
		if ResourceLoader.exists(path):
			available.append({"name": note_name, "path": path, "idx": i})
		else:
			print("⚠️ Не найден файл: ", path)

	if available.size() < 2:
		print("❌ ОШИБКА: В папке piano меньше 2 доступных нот!")
		return

	# Ищем все пары, где волк строго ниже лисы и интервал от MIN_STEP до MAX_STEP
	var pairs := []
	for w in available.size():
		for f in range(w + 1, available.size()):
			var diff: int = available[f].idx - available[w].idx
			if diff >= MIN_STEP and diff <= MAX_STEP:
				pairs.append([available[w], available[f]]) # [волк (ниже), лиса (выше)]

	# Если подходящих пар нет — берём самую низкую и самую высокую
	if pairs.is_empty():
		print("⚠️ Нет пар с нужным интервалом, берём крайние ноты")
		pairs.append([available[0], available[available.size() - 1]])

	var pair = pairs.pick_random()

	# Жёстко фиксируем: волк — нижняя нота, лиса — верхняя
	wolf_note_path = pair[0].path
	fox_note_path = pair[1].path

	print("🎵 Ноты урока (зафиксированы): Волк (ниже) = ",
		wolf_note_path.get_file(), ", Лиса (выше) = ", fox_note_path.get_file())


# ============================================================
# ВЫБОР ЗАГАДКИ УШАСТИКА НА РАУНД
# ============================================================
func select_target_note() -> void:
	# В первом раунде выбираем случайно, во втором и третьем — противоположного,
	# чтобы одна и та же нота не выпадала два раза подряд
	var next_character := ""
	if previous_target_character == "":
		next_character = "fox" if randi() % 2 == 0 else "wolf"
	else:
		next_character = "wolf" if previous_target_character == "fox" else "fox"

	if next_character == "fox":
		target_character = "fox"
		target_note_path = fox_note_path
	else:
		target_character = "wolf"
		target_note_path = wolf_note_path

	previous_target_character = target_character
	print("🎯 Загадана нота: ", target_character, " -> ", target_note_path.get_file())


# ============================================================
# ЭТАП 1: КНОПКА «НАЧАТЬ» И ЗНАКОМСТВО
# ============================================================
func _on_start_button_pressed() -> void:
	print("--- Нажата кнопка Начать ---")
	start_button.hide()

	# Плавно показываем лису и волка
	show_characters_smoothly()
	await get_tree().create_timer(0.5).timeout

	# 1. Приветствие Ушастика
	await play_voice("greetingRu.mp3")
	await pause_between_replica()

	# 2. Знакомство с лисой: Ушастик говорит, лиса становится активной,
	# ждём клика ребёнка, лиса играет свою ноту
	await play_voice("foxRu.mp3")
	await pause_between_replica()
	set_character_active(fox_button, true)

	await fox_button.pressed
	set_character_active(fox_button, false)
	await pause_between_replica()

	# 3. Знакомство с волком — та же логика
	await play_voice("wolfRu.mp3")
	await pause_between_replica()
	set_character_active(wolf_button, true)

	await wolf_button.pressed
	set_character_active(wolf_button, false)
	await pause_between_replica()

	# 4. Показываем кнопку «Задание»
	show_task_button()


# Показывает главную кнопку с текстом «Задание» и переключает её на новую функцию
func show_task_button() -> void:
	set_button_text("Задание")

	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)
	if not start_button.pressed.is_connected(_on_task_button_pressed):
		start_button.pressed.connect(_on_task_button_pressed)

	start_button.show()


# ============================================================
# ЭТАП 2: ЗАДАНИЕ (3 РАУНДА)
# ============================================================
func _on_task_button_pressed() -> void:
	print("--- Нажата кнопка Задание ---")
	start_button.hide()

	is_task_active = true
	carrots_collected = 0
	previous_target_character = "" # Сбрасываем историю загадок

	# Ушастик объясняет задание
	await play_voice("taskRu.mp3")
	await pause_between_replica()

	# Запускаем первый раунд
	await _start_quiz_round()


# Запуск нового раунда задания
func _start_quiz_round() -> void:
	is_busy = true
	can_drag_note = false

	# Блокируем всё на время показа загадки
	set_character_active(fox_button, false)
	set_character_active(wolf_button, false)
	set_character_active(repeat_button, false)

	# Выбираем, кого загадывает Ушастик (ноты персонажей уже зафиксированы)
	select_target_note()

	# Возвращаем нотку Ушастику и делаем её полностью видимой
	return_note_to_original()
	note.modulate = Color(1, 1, 1, 1)
	note.show()

	# Ушастик поёт загаданную ноту
	await play_target_note()
	await pause_between_replica()

	# Разрешаем слушать персонажей, повторять загадку и тащить нотку
	set_character_active(fox_button, true)
	set_character_active(wolf_button, true)
	set_character_active(repeat_button, true)
	can_drag_note = true
	is_busy = false

	print("Раунд ", carrots_collected + 1, ". Загадана нота: ", target_character)


# Кнопка повтора: пульсирует нотку прозрачностью (без изменения размера) и играет загадку
func _on_repeat_button_pressed() -> void:
	print("Повтор загаданной ноты")
	if target_note_path == "" or is_busy or not is_task_active:
		return

	note.modulate = Color(1, 1, 1, 1)
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(note, "modulate:a", 0.4, 0.25)
	tween.tween_property(note, "modulate:a", 1.0, 0.25)

	await play_target_note()

	# Останавливаем пульсацию
	if tween.is_valid():
		tween.kill()
	note.modulate = Color(1, 1, 1, 1)


# Проигрывает загаданную ноту Ушастика
func play_target_note() -> void:
	if target_note_path == "" or not ResourceLoader.exists(target_note_path):
		print("⚠️ Целевая нота не найдена: ", target_note_path)
		return

	note_player.stream = load(target_note_path)
	note_player.play()
	await note_player.finished


# ============================================================
# ПЕРЕТАСКИВАНИЕ НОТКИ (DRAG & DROP)
# ============================================================
func _input(event: InputEvent) -> void:
	if not can_drag_note or not note.visible or is_busy:
		return

	# Нажатие левой кнопки мыши
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var mouse_pos := get_global_mouse_position()
			# Если кликнули по нотке — начинаем перетаскивание
			if note.get_global_rect().has_point(mouse_pos):
				start_note_drag()
				get_viewport().set_input_as_handled()
		elif is_dragging_note:
			# Отпустили кнопку мыши — завершаем перетаскивание
			finish_note_drag()
			get_viewport().set_input_as_handled()

	# Движение мыши при перетаскивании
	elif event is InputEventMouseMotion and is_dragging_note:
		note.global_position = get_global_mouse_position() - drag_offset
		get_viewport().set_input_as_handled()


# Начало перетаскивания нотки
func start_note_drag() -> void:
	is_dragging_note = true
	drag_offset = get_global_mouse_position() - note.global_position
	note_original_position = note.position

	# Переносим нотку в корень сцены, чтобы контейнеры не мешали полёту
	if note.get_parent() != self:
		note.reparent(self, true)


# Завершение перетаскивания: проверяем, на кого попали
func finish_note_drag() -> void:
	is_dragging_note = false
	var mouse_pos := get_global_mouse_position()

	if fox_button.get_global_rect().has_point(mouse_pos):
		give_note_to_character("fox", fox_button)
	elif wolf_button.get_global_rect().has_point(mouse_pos):
		give_note_to_character("wolf", wolf_button)
	else:
		# Отпустили мимо — просто возвращаем нотку на место
		return_note_to_original()


# Анимация «отдачи» нотки персонажу и проверка ответа
func give_note_to_character(chosen_character: String, target_button: Button) -> void:
	can_drag_note = false
	is_busy = true

	# Блокируем всё на время анимации
	set_character_active(fox_button, false)
	set_character_active(wolf_button, false)
	set_character_active(repeat_button, false)

	# Центр персонажа, куда полетит нотка
	var target_center: Vector2 = target_button.get_global_rect().get_center()
	var target_pos: Vector2 = target_center - note.size * 0.5

	# Нотка летит к персонажу и растворяется (эффект «отдали»)
	var tween = create_tween().set_parallel(true)
	tween.tween_property(note, "global_position", target_pos, 0.25)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(note, "modulate:a", 0.0, 0.25)
	await tween.finished

	# Нотка «исчезла» внутри персонажа
	note.hide()

	# Проверяем, совпало ли с загадкой Ушастика
	if chosen_character == target_character:
		await _handle_correct_answer(chosen_character)
	else:
		await _handle_wrong_answer(chosen_character)


# ============================================================
# ОБРАБОТКА ВЕРНОГО И НЕВЕРНОГО ОТВЕТА (логика из урока 4)
# ============================================================
func _handle_correct_answer(chosen_character: String) -> void:
	print("Верно! Нотка отдана: ", chosen_character)

	# Ушастик радуется и прыгает
	if ushastic.has_method("jump_ushastic"):
		ushastic.jump_ushastic()

	# Голосовое подтверждение
	await play_voice_1("successRu.mp3")

	# Закрашиваем следующую морковку и проигрываем звук поп
	color_next_carrot()
	await get_tree().create_timer(1.0).timeout

	if carrots_collected >= MAX_CARROWS:
		# Все 3 раунда пройдены — запускаем победу
		trigger_victory()
	else:
		# Небольшая пауза и следующий раунд
		await get_tree().create_timer(1.0).timeout
		await _start_quiz_round()


func _handle_wrong_answer(chosen_character: String) -> void:
	print("Неверно! Ребёнок выбрал: ", chosen_character)

	# Ушастик грустит
	if ushastic.has_method("play_fail"):
		ushastic.play_fail()

	# Голосовая подсказка, что не угадали
	await play_voice_1("failRu.mp3")
	await get_tree().create_timer(1.0).timeout

	# Возвращаем нотку Ушастику и повторяем ту же загадку
	return_note_to_original()
	note.modulate = Color(1, 1, 1, 1)
	note.show()
	await play_target_note()
	await pause_between_replica()

	# Снова разрешаем прослушивание и попытку
	set_character_active(fox_button, true)
	set_character_active(wolf_button, true)
	set_character_active(repeat_button, true)
	can_drag_note = true
	is_busy = false


# Возвращает нотку на исходное место к Ушастику
func return_note_to_original() -> void:
	if note.get_parent() != note_original_parent:
		note.reparent(note_original_parent, false)
	note.position = note_original_position


# ============================================================
# КЛИКИ ПО ПЕРСОНАЖАМ (ПРОСЛУШИВАНИЕ НОТ)
# ============================================================
func _on_wolf_button_pressed() -> void:
	print("Клик по волку")
	play_character_note(wolf_button, wolf_note_path)


func _on_fox_button_pressed() -> void:
	print("Клик по лисе")
	play_character_note(fox_button, fox_note_path)


# Проигрывает ноту персонажа и делает лёгкое пульсирующее увеличение кнопки
func play_character_note(button: Button, note_path: String) -> void:
	if note_path == "" or not ResourceLoader.exists(note_path):
		print("⚠️ Нота не найдена: ", note_path)
		return

	note_player.stream = load(note_path)
	note_player.play()

	var tween = create_tween()
	button.scale = Vector2(1.08, 1.08)
	tween.tween_property(button, "scale", Vector2(1.0, 1.0), 0.2)


# Плавное появление лисы и волка после нажатия «Начать»
func show_characters_smoothly() -> void:
	fox_button.show()
	wolf_button.show()

	fox_button.modulate = Color(0.65, 0.65, 0.65, 0.0)
	wolf_button.modulate = Color(0.65, 0.65, 0.65, 0.0)

	var tween = create_tween().set_parallel(true)
	tween.tween_property(fox_button, "modulate:a", 1.0, 0.5)
	tween.tween_property(wolf_button, "modulate:a", 1.0, 0.5)


# ============================================================
# МОРКОВКИ (ПРОГРЕСС) И ПОБЕДА
# ============================================================
func color_next_carrot() -> void:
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


# Анимация «поп» для морковки
func animate_carrot_pop(carrot_node: Control) -> void:
	sfx_player.play()
	carrot_node.pivot_offset = carrot_node.size / 2
	var tween = create_tween()
	tween.tween_property(carrot_node, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(carrot_node, "scale", Vector2(1.0, 1.0), 0.25)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Праздник в конце урока: конфетти, музыка победы, голос, свободный режим
func trigger_victory() -> void:
	print("УРОК ПРОЙДЕН! Праздник начался!")

	can_drag_note = false
	is_busy = true
	is_task_active = false
	note.hide()

	# Блокируем всё лишнее
	set_character_active(fox_button, false)
	set_character_active(wolf_button, false)
	set_character_active(repeat_button, false)

	# Включаем конфетти
	confetti_particles.emitting = true

	if ushastic.has_method("jump_ushastic"):
		ushastic.jump_ushastic()

	# Звучит победная мелодия, затем голос
	victory_player.play()
	await victory_player.finished
	await get_tree().create_timer(1.5).timeout
	await play_voice_1("hoorayRu.mp3")

	# Переход в свободный режим
	await free_mode()


# Свободная игра после победы: можно слушать лису и волка
func free_mode() -> void:
	await play_voice_1("freeRu.mp3")
	print("Свободный режим! Играем в своё удовольствие.")

	set_character_active(fox_button, true)
	set_character_active(wolf_button, true)
	set_character_active(repeat_button, true)
	can_drag_note = false
	is_busy = false


# ============================================================
# ЗВУКОВЫЕ ФУНКЦИИ
# ============================================================
func pause_between_replica() -> void:
	await get_tree().create_timer(1.0).timeout


# Голосовые реплики урока 6 (папка lesson6)
func play_voice(file_name: String) -> void:
	var path = "res://assets/sounds/lesson6/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)


# Общие реплики успеха/провала/победы (папка lesson1)
func play_voice_1(file_name: String) -> void:
	var path = "res://assets/sounds/lesson1/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)

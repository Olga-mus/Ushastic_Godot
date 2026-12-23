extends Control

# ============================================================
# УРОК 5: Ритм по пеньку (Ёжик и Пчёлка)
# ------------------------------------------------------------
# Механика:
# - Ёжик = 1 удар раз в 2 секунды (интервал 2.0 сек).
# - Пчёлка = 2 удара с интервалом 1 секунда (занимает 2 сек).
# - Ребёнок слушает последовательность карточек и стучит ритм по пеньку.
# - Верный ритм даёт морковку (через LessonProgress), 3 морковки = победа.
# - В конце — свободный режим (раунды из 3 и 4 карточек без морковок).
# - Реплики Ушастика звучат с паузой 1 сек до и после (как в уроке 7).
#
# ⭐ ИСПРАВЛЕНИЯ ДЛЯ МОБИЛЬНЫХ УСТРОЙСТВ:
# 1. Тапы по пеньку собираются через button_down, а не pressed.
# 2. Добавлен дебаунс MIN_TAP_INTERVAL_MSEC, чтобы один тап на телефоне
#    не засчитывался дважды (touch + эмуляция мыши).
# 3. У пальца-подсказки выставляется mouse_filter = IGNORE, чтобы он
#    не перехватывал касания по пеньку на мобильных.
# 4. В StumpButton исправлена пульсация (см. StumpButton.gd).
# ============================================================

# ------------------------------------------------------------
# КОНСТАНТЫ И НАСТРОЙКИ
# ------------------------------------------------------------
# Сцены карточек, которые динамически создаются в HBox по последовательности
const HEDGEHOG_SCENE = preload("res://scenes/hedgehogCard.tscn")
const BEE_SCENE = preload("res://scenes/bee_card.tscn")

# Тайминги ритма:
# HEDGEHOG_INTERVAL — длительность «ячейки» одного ёжика (2 сек)
# BEE_INTERVAL — интервал между двумя ударами одной пчёлки (1 сек)
# TAP_TOLERANCE — допустимая погрешность по времени для тапа ребёнка (сек)
const HEDGEHOG_INTERVAL := 2.0
const BEE_INTERVAL := 1.0
const TAP_TOLERANCE := 0.5

# Тайминги сбора тапов:
# TAP_TIMEOUT — сколько ждать первого тапа, прежде чем показать подсказку пальцем
# SILENCE_AFTER_ENOUGH — пауза тишины, после которой ввод считается завершённым
# SILENCE_AFTER_PARTIAL — пауза тишины, если тапов меньше нужного
# DELAY_BETWEEN_CARDS — пауза между озвучкой карточек животных
const TAP_TIMEOUT := 5.0
const SILENCE_AFTER_ENOUGH := 0.7
const SILENCE_AFTER_PARTIAL := 3.5
const DELAY_BETWEEN_CARDS := 0.5

# Пауза до и после каждой реплики Ушастика (сек)
const REPLICA_PAUSE := 1.0

# ⭐ Минимальный интервал между тапами (мс).
# Защищает от двойного срабатывания на мобильных устройствах,
# когда одно касание может сгенерировать несколько событий.
const MIN_TAP_INTERVAL_MSEC := 150

# ------------------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ------------------------------------------------------------
@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var start_button: Button = $MarginContainer/CustomButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var persons_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer
@onready var stump_button = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/StumpButton
@onready var finger: Control = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/StumpButton/Finger
@onready var spacer: Control = $MarginContainer/VBoxContainer/PersonsContainer/Spacer
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton

# Второй Ушастик (если используется для прыжков) — может отсутствовать в сцене
@onready var jumping_ushastic: Node2D = get_node_or_null("MarginContainer/VBoxContainer/PersonsContainer/JumpingUshastic")
@onready var home_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/HomeButton

const MAP_SCENE_PATH := "res://scenes/map.tscn"

# ------------------------------------------------------------
# ПЕРЕМЕННЫЕ СОСТОЯНИЯ
# ------------------------------------------------------------
# Исходный звук SFX (например, bump.mp3), чтобы восстанавливать его после смены
var _default_sfx_stream: AudioStream

# Флаги и буфер для сбора тапов по пеньку
var _collecting_taps: bool = false          # сейчас идёт сбор тапов
var _collected_taps: Array[float] = []      # временные метки тапов (сек от старта сбора)
var _repeat_requested: bool = false         # нажата кнопка «Повтор» во время сбора

# ⭐ Время последнего засчитанного тапа (мс) для дебаунса на мобильных
var _last_tap_msec: int = 0

# Компонент прогресса урока (морковки, победа, конфетти)
var progress: LessonProgress


# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	# Кнопка «Домой» — возврат на карту
	home_button.pressed.connect(_on_home_pressed)

	# Создаём общий компонент прогресса и подключаем его к сцене урока
	progress = LessonProgress.new()
	add_child(progress)
	progress.setup(self)

	# ⭐ ВАЖНО ДЛЯ МОБИЛЬНЫХ:
	# Палец-подсказка лежит внутри StumpButton. Если у него mouse_filter = STOP
	# (по умолчанию), он будет перехватывать касания по пеньку на телефоне.
	# Выставляем IGNORE, чтобы все тапы доходили до кнопки.
	if finger:
		finger.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Прячем всё лишнее до старта
	cards_container_v_box.hide()
	stump_button.hide()
	spacer.hide()
	spacer.custom_minimum_size.x = 200

	# Очищаем контейнер от старых динамических карточек
	for card in cards_container_h_box.get_children():
		card.queue_free()

	# Прячем второго Ушастика, если узел присутствует
	if jumping_ushastic:
		jumping_ushastic.hide()

	# Запоминаем исходный звук SFX
	_default_sfx_stream = sfx_player.stream

	# Кнопка «Начать» срабатывает один раз
	start_button.pressed.connect(_on_start_button_pressed, CONNECT_ONE_SHOT)

	# Кнопка «Повтор» просто выставляет флаг; обработка идёт в цикле сбора тапов
	repeat_button.pressed.connect(func(): _repeat_requested = true)
	_set_repeat_enabled(false)


# Возврат на карту с небольшой задержкой для анимации нажатия
func _on_home_pressed() -> void:
	await get_tree().create_timer(0.12).timeout

	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_SCENE_PATH)
	else:
		push_error("Сцена карты не найдена: " + MAP_SCENE_PATH)


# ============================================================
# ОСНОВНОЙ СЦЕНАРИЙ УРОКА
# ============================================================
func _on_start_button_pressed() -> void:
	start_button.hide()

	# 1. Приветствие Ушастика (с паузами 1 сек до/после внутри play_ushastik_voice)
	await play_ushastik_voice("lesson5", "greetingRu.mp3")

	# 2. Уменьшение Ушастика, чтобы освободить место под карточки и пенёк
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.7, 0.7), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished

	# 3. Показываем пенёк, контейнер карточек и спейсер; блокируем пенёк
	spacer.show()
	cards_container_v_box.show()
	cards_container_h_box.modulate.a = 0.0
	stump_button.show()
	stump_button.set_locked(true)
	await pause_between_replica()

	# 4. Знакомство: Ёжик (1 удар раз в 2 секунды)
	await play_ushastik_voice("lesson5", "watchStumpRu.mp3")
	await play_ushastik_voice("lesson5", "oneKnockRu.mp3")

	# Палец показывает медленный удар ёжика
	finger.show_single_knock()
	await finger.finger_tween.finished
	await get_tree().create_timer(0.5).timeout

	# Ребёнок должен сам повторить ритм ёжика (1 удар)
	await _wait_for_intro_taps(["hedgehog"])

	# Показываем карточку ёжика и звук da
	_play_sound("res://assets/sounds/lesson3/da.mp3")
	cards_container_h_box.modulate.a = 1.0
	show_cards(["hedgehog"])

	await get_tree().create_timer(1.5).timeout
	cards_container_h_box.modulate.a = 0.0

	# 5. Знакомство: Пчёлка (2 удара, 1 удар в секунду)
	await play_ushastik_voice("lesson5", "twoKnockRu.mp3")

	# Палец показывает 2 быстрых удара
	if finger.has_method("show_bee_knock"):
		finger.show_bee_knock()
	else:
		finger.show_double_knock()

	await finger.finger_tween.finished
	await get_tree().create_timer(0.5).timeout

	# Ребёнок повторяет ритм пчёлки (2 удара)
	await _wait_for_intro_taps(["bee"])

	# Показываем карточку пчёлки и звук taka
	_play_sound("res://assets/sounds/lesson3/taka.mp3")
	cards_container_h_box.modulate.a = 1.0
	show_cards(["bee"])

	await get_tree().create_timer(2.0).timeout
	cards_container_h_box.modulate.a = 0.0
	await pause_between_replica()

	# Останавливаем все звуки перед заданием
	_stop_all_audio()

	# 6. Кнопка «Задание»
	start_button.text = "Задание"
	start_button.show()
	await start_button.pressed
	start_button.hide()

	_stop_all_audio()
	await get_tree().create_timer(0.3).timeout

	# 7. Викторина: 3 раунда по 2 карточки (все комбинации перемешаны)
	await play_ushastik_voice("lesson5", "taskRu.mp3")
	await play_ushastik_voice("lesson5", "2cardRu.mp3")

	var combo_pool: Array = _generate_all_combinations(2)
	combo_pool.shuffle()

	for i in range(LessonProgress.MAX_CARROWS):
		await _execute_round(combo_pool[i], false)

	await trigger_victory()


# ============================================================
# СВОБОДНЫЙ РЕЖИМ
# ============================================================
func _run_free_mode() -> void:
	# 2 раунда по 3 карточки + 4 раунда по 4 карточки
	const ROUNDS_3 = 2
	const ROUNDS_4 = 4
	var last_combo: Array = []

	for i in range(ROUNDS_3 + ROUNDS_4):
		var combo_size: int = 3 if i < ROUNDS_3 else 4
		var chosen_combo: Array = _generate_random_combo(combo_size)
		var guard: int = 0

		# Защита от повтора предыдущей комбинации подряд
		while chosen_combo == last_combo and guard < 10:
			chosen_combo = _generate_random_combo(combo_size)
			guard += 1

		last_combo = chosen_combo
		await _execute_round(chosen_combo, true)


# ============================================================
# УНИВЕРСАЛЬНЫЙ РАУНД
# ============================================================
# combo — последовательность карточек ["hedgehog", "bee", ...]
# is_free_mode — true, если раунд в свободном режиме (морковки не меняются)
func _execute_round(combo: Array, is_free_mode: bool) -> void:
	cards_container_h_box.modulate.a = 1.0
	show_cards(combo)
	_set_repeat_enabled(true)

	# Озвучка карточек животных (без пауз, как SFX)
	await _play_card_sequence_voice(combo)
	await get_tree().create_timer(1.5).timeout

	# Цикл попыток, пока ребёнок не простучит ритм верно
	while true:
		# Разблокируем пенёк и запускаем пульсацию
		stump_button.set_locked(false)
		stump_button.start_pulse()

		# Ждём ввод ритма
		var correct: bool = await _wait_for_card_sequence(combo)

		# Блокируем пенёк после ввода
		stump_button.set_locked(true)
		stump_button.stop_pulse()

		if correct:
			break

		# Неверно: failRu.mp3 + грусть Ушастика
		await progress.on_wrong_answer()
		await pause_between_replica()

		# Показываем пальцем правильный ритм
		await _show_finger_hint(combo)

	_set_repeat_enabled(false)

	# Верно: successRu.mp3 + прыжок Ушастика.
	# Внутри progress.on_correct_answer() вызывается color_next_carrot().
	await progress.on_correct_answer()

	if is_free_mode:
		await get_tree().create_timer(0.5).timeout
		cards_container_h_box.modulate.a = 0.0
		await get_tree().create_timer(0.6).timeout
	else:
		await get_tree().create_timer(1.0).timeout
		cards_container_h_box.modulate.a = 0.0
		await get_tree().create_timer(0.3).timeout


# ============================================================
# ВВОД И ПРОВЕРКА ТАПОВ
# ============================================================
# Ожидание правильного ввода в интро (с подсказками пальца при ошибке)
func _wait_for_intro_taps(combo: Array) -> void:
	stump_button.start_pulse()
	stump_button.set_locked(false)

	while true:
		var correct: bool = await _wait_for_card_sequence(combo)
		stump_button.set_locked(true)
		stump_button.stop_pulse()

		if correct:
			break

		await _show_finger_hint(combo)
		stump_button.set_locked(false)
		stump_button.start_pulse()


# Сбор тапов и проверка ритма.
# Возвращает true, если ребёнок простучал ритм в пределах допуска.
func _wait_for_card_sequence(sequence: Array) -> bool:
	finger.hide_hint()

	var expected_count: int = _get_expected_taps(sequence)
	var result: bool = false
	var done: bool = false

	while not done:
		# Начинаем новый сбор тапов
		_collected_taps.clear()
		_last_tap_msec = 0  # ⭐ Сбрасываем дебаунс для нового сбора
		_collecting_taps = true

		# ⭐ ВАЖНО ДЛЯ МОБИЛЬНЫХ:
		# Подключаемся к button_down, а не к pressed.
		# button_down приходит в момент касания и не отменяется,
		# если палец слегка сместился при отпускании.
		if stump_button.button_down.is_connected(_on_tap_collector):
			stump_button.button_down.disconnect(_on_tap_collector)
		stump_button.button_down.connect(_on_tap_collector)

		var collection_start: float = Time.get_ticks_msec() / 1000.0
		var last_tap_time: float = collection_start
		var last_count: int = 0
		var first_tap_seen: bool = false
		var need_hint: bool = false
		var repeat_hint: bool = false

		# Внутренний цикл опроса тапов (каждые 0.1 сек)
		while true:
			await get_tree().create_timer(0.1).timeout

			var now: float = Time.get_ticks_msec() / 1000.0
			var tap_count: int = _collected_taps.size()

			# Прерывание по кнопке «Повтор»
			if _repeat_requested:
				_repeat_requested = false
				repeat_hint = true
				break

			# Новый тап — обновляем таймер тишины
			if tap_count != last_count:
				last_count = tap_count
				last_tap_time = now
				first_tap_seen = true

			var silent_for: float = now - last_tap_time

			# Прошло TAP_TIMEOUT без единого тапа — показать подсказку
			if not first_tap_seen and (now - collection_start) >= TAP_TIMEOUT:
				need_hint = true
				break

			# Набрали достаточно тапов и помолчали — завершаем сбор
			if tap_count >= expected_count and silent_for >= SILENCE_AFTER_ENOUGH:
				break

			# Тапов мало, но долгая тишина — завершаем с ошибкой
			elif tap_count > 0 and tap_count < expected_count and silent_for >= SILENCE_AFTER_PARTIAL:
				break

			# Защита от зависания
			if now - collection_start > 30.0:
				break

		# Отключаем сборщик тапов
		if stump_button.button_down.is_connected(_on_tap_collector):
			stump_button.button_down.disconnect(_on_tap_collector)
		_collecting_taps = false

		if repeat_hint:
			# Переигрываем озвучку животных и начинаем сбор заново
			await _play_card_sequence_voice(sequence)
			await get_tree().create_timer(0.5).timeout
		elif need_hint:
			# Показываем пальцем ритм и начинаем сбор заново
			await _show_finger_hint(sequence)
		else:
			# Проверяем паттерн и выходим из внешнего цикла
			result = _check_tap_pattern(sequence, _collected_taps)
			done = true

	return result


# Проверка ритмического паттерна: количество тапов и интервалы между ними
func _check_tap_pattern(sequence: Array, taps: Array) -> bool:
	var expected_count: int = _get_expected_taps(sequence)

	if taps.size() != expected_count:
		return false

	if expected_count <= 1:
		return true

	var expected_intervals: Array = _build_expected_intervals(sequence)
	if expected_intervals.size() != taps.size() - 1:
		return false

	for i in range(expected_intervals.size()):
		var actual_interval: float = taps[i + 1] - taps[i]
		var expected_interval: float = float(expected_intervals[i])

		if abs(actual_interval - expected_interval) > TAP_TOLERANCE:
			return false

	return true


# Строит ожидаемые временные интервалы между ударами:
# ёжик — 1 удар в начале 2-секундной ячейки,
# пчёлка — 2 удара (в начале и через BEE_INTERVAL), ячейка всё равно 2 сек.
func _build_expected_intervals(sequence: Array) -> Array:
	var taps_timeline: Array = []
	var card_start: float = 0.0

	for card in sequence:
		if card == "hedgehog":
			taps_timeline.append(card_start)
		else:
			taps_timeline.append(card_start)
			taps_timeline.append(card_start + BEE_INTERVAL)

		card_start += HEDGEHOG_INTERVAL

	var intervals: Array = []
	for i in range(taps_timeline.size() - 1):
		intervals.append(float(taps_timeline[i + 1]) - float(taps_timeline[i]))

	return intervals


# ============================================================
# ВИЗУАЛЬНЫЕ И ЗВУКОВЫЕ ПОМОЩНИКИ
# ============================================================
# Коллектор тапов: записывает время каждого нажатия по пеньку.
# ⭐ Дебаунс: на мобильных одно касание может прийти дважды
# (touch + эмуляция мыши), поэтому игнорируем события чаще 150 мс.
func _on_tap_collector() -> void:
	if not _collecting_taps:
		return

	var now_msec: int = Time.get_ticks_msec()

	# Защита от двойного события на мобильных
	if now_msec - _last_tap_msec < MIN_TAP_INTERVAL_MSEC:
		return
	_last_tap_msec = now_msec

	_collected_taps.append(now_msec / 1000.0)


# Показ пальцем правильного ритма по очереди для каждой карточки
func _show_finger_hint(sequence: Array) -> void:
	for expected in sequence:
		if expected == "hedgehog":
			finger.show_single_knock(false)
		else:
			if finger.has_method("show_bee_knock"):
				finger.show_bee_knock(false)
			else:
				finger.show_double_knock(false)

		await finger.finger_tween.finished

	finger.hide_hint()
	await get_tree().create_timer(0.3).timeout


# Озвучка карточек животных (hedgehogRu.mp3 / beeRu.mp3) без пауз
func _play_card_sequence_voice(sequence: Array) -> void:
	for i in range(sequence.size()):
		if i > 0:
			await get_tree().create_timer(DELAY_BETWEEN_CARDS).timeout

		var file: String = "hedgehogRu.mp3" if sequence[i] == "hedgehog" else "beeRu.mp3"
		await play_voice("lesson5", file)


# Обычный звук из папки (без пауз) — для звуков животных
func play_voice(folder: String, file_name: String) -> void:
	var path: String = "res://assets/sounds/%s/%s" % [folder, file_name]

	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ Звук не найден: ", path)


# Реплика Ушастика из папки с паузами 1 сек до и после
func play_ushastik_voice(folder: String, file_name: String) -> void:
	var path: String = "res://assets/sounds/%s/%s" % [folder, file_name]
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	await pause_between_replica()
	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	await pause_between_replica()


# Короткий SFX (da / taka / knock)
func _play_sound(path: String) -> void:
	if ResourceLoader.exists(path):
		sfx_player.stream = load(path)
		sfx_player.play()
	else:
		print("⚠️ Звук не найден: ", path)


# Принудительная остановка звуков и возврат «родного» SFX
func _stop_all_audio() -> void:
	sfx_player.stop()
	voice_player.stop()
	sfx_player.stream = _default_sfx_stream


# ============================================================
# UI И АНИМАЦИИ
# ============================================================
# Блокировка/разблокировка кнопки «Повтор»
func _set_repeat_enabled(enabled: bool) -> void:
	repeat_button.disabled = not enabled
	repeat_button.modulate = Color(1, 1, 1, 1) if enabled else Color(0.5, 0.5, 0.5, 1.0)

	if not enabled:
		_repeat_requested = false


# Динамическое создание карточек по последовательности
func show_cards(sequence: Array) -> void:
	for card in cards_container_h_box.get_children():
		card.queue_free()

	for card_type in sequence:
		var new_card = HEDGEHOG_SCENE.instantiate() if card_type == "hedgehog" else BEE_SCENE.instantiate()
		if new_card:
			cards_container_h_box.add_child(new_card)


# Победа: прогресс сам включает конфетти, Victory, hoorayRu и freeRu
func trigger_victory() -> void:
	print("УРОК ПРОЙДЕН! Праздник начался!")

	_set_repeat_enabled(false)
	stump_button.set_locked(true)

	await progress.trigger_victory()
	await pause_between_replica()

	stump_button.set_locked(false)
	await _run_free_mode()


# ============================================================
# ГЕНЕРАТОРЫ И УТИЛИТЫ
# ============================================================
func pause_between_replica() -> void:
	await get_tree().create_timer(REPLICA_PAUSE).timeout


# Сколько всего ударов нужно для последовательности карточек
func _get_expected_taps(sequence: Array) -> int:
	var count: int = 0
	for card in sequence:
		count += 1 if card == "hedgehog" else 2
	return count


# Генерирует все возможные комбинации из n карточек (2^n вариантов)
func _generate_all_combinations(n: int) -> Array[Array]:
	var result: Array[Array] = []

	for i in range(1 << n):
		var combo: Array = []
		for j in range(n):
			combo.append("bee" if (i & (1 << j)) else "hedgehog")
		result.append(combo)

	return result


# Генерирует случайную комбинацию для свободного режима с ограничениями:
# - не более 2 пчёлок подряд;
# - минимум один ёжик (чтобы не было 4 пчёлок подряд).
func _generate_random_combo(n: int) -> Array:
	var combo: Array = []

	for i in range(n):
		var candidates = ["hedgehog", "bee"]

		if combo.size() >= 2 and combo[-1] == "bee" and combo[-2] == "bee":
			candidates = ["hedgehog"]

		combo.append(candidates[randi() % candidates.size()])

	if not combo.has("hedgehog"):
		combo[randi() % n] = "hedgehog"

	return combo

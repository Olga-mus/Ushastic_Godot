extends Control

# ============================================================
# УРОК 7: «Качели в лесу» (Ёжик и пчёлки)
# ------------------------------------------------------------
# Механика:
# - Ёжик: 1 удар раз в 2 секунды (тики на 1.0 и 3.0 сек внутри 4-сек цикла).
# - Пчёлка: 2 удара в секунду, карточка запускается раз в 2 сек.
# - Ребёнок стучит ритм по пеньку. Проверка — по попаданию в тики качелей.
#
# ⭐ ИСПРАВЛЕНИЯ ДЛЯ МОБИЛЬНЫХ УСТРОЙСТВ:
# 1. Тапы по пеньку собираются через button_down, а не pressed.
#    На Android/iOS pressed может не прийти, если палец чуть сдвинулся.
# 2. Добавлен дебаунс MIN_TAP_INTERVAL_MSEC (150 мс), чтобы одно касание
#    на телефоне не засчитывалось дважды (touch + эмуляция мыши).
# 3. Палец-подсказка не перехватывает касания (mouse_filter = IGNORE),
#    иначе на мобильном тапы уходят в него, а не в кнопку.
# 4. Сравнение mark_time с ожидаемыми тиками идёт с допуском
#    TICK_MATCH_TOLERANCE (0.05 сек), а не через is_equal_approx.
# ============================================================

# ------------------------------------------------------------
# КОНСТАНТЫ
# ------------------------------------------------------------
# Длительность пульсации одной карточки ёжика (сек)
const CARD_PULSE_DURATION := 0.4

# Длительность звука taka.mp3 / анимации одной карточки пчёлки (2 сек = 2 пчелы)
const TAKA_DURATION := 2.0

# Пути к папкам со звуками
const SOUND_DIR_LESSON7 := "res://assets/sounds/lesson7/"
const SOUND_DIR_LESSON1 := "res://assets/sounds/lesson1/"
const SOUND_DIR_LESSON3 := "res://assets/sounds/lesson3/"

# Размер пула аудиоплееров для коротких SFX (da, taka)
const SFX_POOL_SIZE := 4

# Время опускания пальца для ёжика (1.0 сек в show_single_knock)
const FINGER_DOWN_TIME := 1.0

# Время опускания пальца до первого удара для пчёлки (0.5 сек в show_bee_knock)
const BEE_FINGER_DOWN_TIME := 0.5

# Пауза до и после каждой реплики Ушастика (сек)
const REPLICA_PAUSE := 1.0

# Ёжик: раз в 2 секунды (тики на 1.0 и 3.0 сек)
const HEDGEHOG_TICKS := [1.0, 3.0]

# Пчёлка:
# BEE_TICKS — вспышка сиденья каждую 1 сек
# BEE_SOUND_MARKS — запуск taka.mp3 и animate_bees(2.0) раз в 2 сек
const BEE_TICKS := [1.0, 2.0, 3.0, 3.9]
const BEE_SOUND_MARKS := [1.0, 3.0]

# Ожидаемые удары ребёнка для пчёлки за один цикл
const BEE_TAP_MARKS := [1.0, 2.0, 3.0, 4.0]

# Допуск по времени для тапов ребёнка (сек)
const TAP_TOLERANCE := 0.45

# ⭐ Допуск сравнения mark_time с ожидаемыми тиками (сек).
# На мобильных из-за FPS/таймеров mark_time может прийти как 1.0003,
# поэтому is_equal_approx (точность ~1e-5) пропускает тики.
const TICK_MATCH_TOLERANCE := 0.05

# ⭐ Минимальный интервал между тапами (мс) для защиты от двойного события
# на мобильных (touch + эмуляция мыши).
const MIN_TAP_INTERVAL_MSEC := 150

# Комбинации для задания (3 персонажа в последовательности)
const TASK_COMBOS := [
	["hedgehog", "bee", "hedgehog"],
	["hedgehog", "hedgehog", "bee"],
	["bee", "bee", "hedgehog"],
]

# ------------------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ------------------------------------------------------------
@onready var start_button: Button = $MarginContainer/CustomButton
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var swing_set: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/SwingSet
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer

@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox
@onready var finger: Control = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton/Finger
@onready var home_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/HomeButton

const MAP_SCENE_PATH := "res://scenes/map.tscn"

# Динамические массивы карточек в визуальном порядке HBox
var hedgehog_cards: Array[Control] = []
var bee_cards: Array[Control] = []

# ------------------------------------------------------------
# ПЕРЕМЕННЫЕ ЛОГИКИ
# ------------------------------------------------------------
# Активные твины пульсации карточек: {instance_id: Tween}
var _card_tweens: Dictionary = {}

# Флаг: разрешена ли сейчас пульсация карточек и звуки da/taka
var pulse_enabled: bool = false

# Флаг: показывать ли палец-подсказку
var _finger_hint_enabled: bool = false

# Текущий персонаж на качелях: "hedgehog" или "bee"
var _active_group: String = "hedgehog"

# Пул плееров для коротких звуков
var _sfx_pool: Array[AudioStreamPlayer] = []

# Индекс следующей карточки пчёлки (0..3)
var _next_bee_card_index: int = 0

# Последняя выбранная комбинация задания (чтобы не повторять подряд)
var _last_task_combo: Array = []

# Компонент прогресса урока
var progress: LessonProgress

# Сбор тапов по пеньку
var _tap_collecting: bool = false
var _tap_times: Array[float] = []
var _tap_start_time: float = 0.0

# ⭐ Время последнего засчитанного тапа (мс) для дебаунса на мобильных
var _last_tap_msec: int = 0


# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	home_button.pressed.connect(_on_home_pressed)
	print("--- Урок 7 загружен ---")

	_collect_cards()
	_init_sfx_pool()

	# Создаём общий компонент прогресса урока
	progress = LessonProgress.new()
	add_child(progress)
	progress.setup(self)

	# Прячем всё лишнее до нажатия «Начать»
	cards_container_v_box.hide()
	swing_set.hide()
	stump_button.hide()

	# ⭐ ВАЖНО ДЛЯ МОБИЛЬНЫХ:
	# Палец-подсказка лежит внутри StumpButton. Если у него mouse_filter = STOP,
	# он будет перехватывать касания по пеньку на телефоне.
	if finger:
		finger.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Прячем палец-подсказку
	if finger and finger.has_method("hide_hint"):
		finger.hide_hint()

	# Блокируем пенёк на старте
	if stump_button.has_method("set_locked"):
		stump_button.set_locked(true)

	# На качелях никого нет, все карточки скрыты
	swing_set.show_none()
	hide_all_cards()

	# Подключаем сигнал тика качелей
	if not swing_set.is_connected("swing_tick", _on_swing_tick):
		swing_set.connect("swing_tick", _on_swing_tick)

	# Подключаем кнопку «Начать»
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)

	# ⭐ ВАЖНО ДЛЯ МОБИЛЬНЫХ:
	# Слушаем button_down (момент касания), а не pressed.
	# button_down стабильно срабатывает на Android/iOS и не отменяется,
	# если ребёнок слегка сдвинул палец.
	if not stump_button.button_down.is_connected(_on_stump_tap):
		stump_button.button_down.connect(_on_stump_tap)


# Возврат на карту с паузой для анимации нажатия
func _on_home_pressed() -> void:
	home_button.disabled = true

	if voice_player.playing:
		voice_player.stop()

	await get_tree().create_timer(0.12).timeout

	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_SCENE_PATH)
	else:
		push_error("Сцена карты не найдена: " + MAP_SCENE_PATH)
		home_button.disabled = false


# Собираем карточки в порядке их следования в HBox
func _collect_cards() -> void:
	hedgehog_cards.clear()
	bee_cards.clear()

	for child in cards_container_h_box.get_children():
		var n: String = child.name.to_lower()
		if n.begins_with("hedgehog"):
			hedgehog_cards.append(child)
		elif n.begins_with("bee"):
			bee_cards.append(child)

	print("Карточки ёжиков: ", hedgehog_cards.map(func(c): return c.name))
	print("Карточки пчёлок: ", bee_cards.map(func(c): return c.name))


# Создаёт несколько AudioStreamPlayer для полифонических SFX
func _init_sfx_pool() -> void:
	_sfx_pool.clear()
	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "SfxPoolPlayer_%d" % i
		add_child(player)
		_sfx_pool.append(player)


# Возвращает свободный плеер из пула
func _get_free_sfx_player() -> AudioStreamPlayer:
	for player in _sfx_pool:
		if not player.playing:
			return player
	return _sfx_pool[0]


# ============================================================
# СЧИТЫВАНИЕ ТАПОВ ПО ПЕНЬКУ И ПРОВЕРКА РИТМА
# ============================================================
# Коллектор тапов: записывает время каждого нажатия по пеньку.
# ⭐ Дебаунс: на мобильных одно касание может прийти дважды
# (touch + эмуляция мыши), поэтому игнорируем события чаще 150 мс.
func _on_stump_tap() -> void:
	if not _tap_collecting:
		return

	var now_msec: int = Time.get_ticks_msec()

	if now_msec - _last_tap_msec < MIN_TAP_INTERVAL_MSEC:
		return
	_last_tap_msec = now_msec

	var t: float = (now_msec / 1000.0) - _tap_start_time
	_tap_times.append(t)
	print("👆 Тап по пеньку: ", t)


# Возвращает длину цикла анимации "swing" (обычно 4.0 сек)
func _get_cycle_length() -> float:
	var anim_player = swing_set.get_node_or_null("AnimationPlayer")
	if anim_player and anim_player.has_animation("swing"):
		return anim_player.get_animation("swing").length
	return 4.0


# Строит список ожидаемых моментов тапов на cycles циклов
func _build_expected_taps(group: String, cycles: int) -> Array[float]:
	var result: Array[float] = []
	var cycle_length: float = _get_cycle_length()

	for c in range(cycles):
		var base: float = c * cycle_length
		if group == "hedgehog":
			for m in HEDGEHOG_TICKS:
				result.append(base + float(m))
		else:
			for m in BEE_TAP_MARKS:
				result.append(base + float(m))

	return result


# Считает, сколько ожидаемых тапов ребёнок попал в допуск
func _count_rhythm_hits(expected: Array[float], actual: Array[float], tolerance: float) -> int:
	var used: Array[bool] = []
	used.resize(actual.size())
	for i in range(used.size()):
		used[i] = false

	var hits: int = 0

	for e in expected:
		var best_i: int = -1
		var best_diff: float = 999.0

		for i in range(actual.size()):
			if used[i]:
				continue

			var d: float = abs(actual[i] - e)
			if d <= tolerance and d < best_diff:
				best_diff = d
				best_i = i

		if best_i >= 0:
			used[best_i] = true
			hits += 1

	return hits


# Проверяет ритм: засчитываем, если попаданий больше половины
func _evaluate_taps(expected: Array[float], actual: Array[float]) -> Dictionary:
	var hits: int = _count_rhythm_hits(expected, actual, TAP_TOLERANCE)
	var required: int = int(floor(expected.size() * 0.5)) + 1
	var correct: bool = hits >= required

	print("🎯 Тапы: попаданий ", hits, " из ", expected.size(),
		", нужно >= ", required, " -> ", "ВЕРНО" if correct else "НЕВЕРНО")

	return {"hits": hits, "required": required, "correct": correct}


# ============================================================
# ПАУЗА МЕЖДУ РЕПЛИКАМИ
# ============================================================
func pause_between_replica() -> void:
	await get_tree().create_timer(REPLICA_PAUSE).timeout


# ============================================================
# СИНХРОНИЗАЦИЯ ПАЛЬЦА С ТИКАМИ КАЧЕЛЕЙ
# ============================================================
# Ёжик: 1 медленный удар за 2 сек (опускание пальца 1.0 сек)
func _run_finger_sync(times: int, tick_marks: Array) -> void:
	var cycle_length: float = _get_cycle_length()
	var elapsed: float = 0.0

	for c in range(times):
		for mark in tick_marks:
			if not _finger_hint_enabled:
				return

			# Запускаем анимацию за 1 сек до тика, чтобы касание совпало с тиком
			var start_time: float = c * cycle_length + float(mark) - FINGER_DOWN_TIME
			var wait_time: float = start_time - elapsed

			if wait_time > 0.0:
				await get_tree().create_timer(wait_time).timeout
				if not _finger_hint_enabled:
					return

			elapsed = maxf(elapsed, start_time)

			if finger and finger.has_method("show_single_knock"):
				finger.show_single_knock(false)


# Пчёлка: 2 быстрых удара за 2 сек (первый через 0.5 сек после старта)
func _run_bee_finger_sync(times: int) -> void:
	var cycle_length: float = _get_cycle_length()
	var elapsed: float = 0.0

	for c in range(times):
		for pair_start in [1.0, 3.0]:
			if not _finger_hint_enabled:
				return

			var start_time: float = c * cycle_length + float(pair_start) - BEE_FINGER_DOWN_TIME
			var wait_time: float = start_time - elapsed

			if wait_time > 0.0:
				await get_tree().create_timer(wait_time).timeout
				if not _finger_hint_enabled:
					return

			elapsed = maxf(elapsed, start_time)

			if finger and finger.has_method("show_bee_knock"):
				finger.show_bee_knock(false)


# ============================================================
# ЭТАП 1: СТАРТ И ЗНАКОМСТВО (ЁЖИК И ПЧЁЛКА)
# ============================================================
func _on_start_button_pressed() -> void:
	print("--- Нажата кнопка Начать (урок 7) ---")
	start_button.hide()

	# 1. Приветствие (с паузами 1 сек до и после)
	await play_ushastik_voice("greetingRu.mp3")

	# 2. Показ элементов
	show_elements_smoothly()

	# 3. Сброс качелей
	swing_set.show_none()
	swing_set.reset_swing()

	# 4. Качание пустых качелей (2 цикла)
	await play_ushastik_voice("watchSwingRu.mp3")
	pulse_enabled = false
	await swing_set.swing_set(2, HEDGEHOG_TICKS)

	# 5. Реплика про ёжика
	await play_ushastik_voice("hedgehogSwingRu.mp3")

	# 6. Ёжик на качели
	await swing_set.show_hedgehog()

	# 7. Карточки ёжиков
	_active_group = "hedgehog"
	show_cards_group("hedgehog")
	await get_tree().create_timer(0.5).timeout

	# 8. Простое качание 2 цикла
	pulse_enabled = false
	await swing_set.swing_set(2, HEDGEHOG_TICKS)

	# 9. 2 цикла с пульсацией карточек ёжиков (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2, HEDGEHOG_TICKS)
	pulse_enabled = false

	# 10. Ещё 2 цикла с пульсацией (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2, HEDGEHOG_TICKS)
	pulse_enabled = false

	# 11. Реплика «Повторяй за мной»
	await play_ushastik_voice("repeatSwingRu.mp3")

	# ⭐ Переход: 2 цикла (4 стука метронома), пенёк начинает мигать
	print("--- Переход: 4 стука метронома + пенёк начинает мигать ---")

	if stump_button.has_method("set_locked"):
		stump_button.set_locked(false)
	if stump_button.has_method("start_pulse"):
		stump_button.start_pulse()

	pulse_enabled = false
	await swing_set.swing_set(2, HEDGEHOG_TICKS)

	# ⭐ Палец на 4 цикла (ёжик)
	_finger_hint_enabled = true
	_run_finger_sync(4, HEDGEHOG_TICKS)

	# 12. 2 цикла с пульсацией + палец
	pulse_enabled = true
	await swing_set.swing_set(2, HEDGEHOG_TICKS)
	pulse_enabled = false

	# 13. Ещё 2 цикла с пульсацией + палец
	pulse_enabled = true
	await swing_set.swing_set(2, HEDGEHOG_TICKS)
	pulse_enabled = false

	_finger_hint_enabled = false
	if finger and finger.has_method("hide_hint"):
		finger.hide_hint()

	# ========================================================
	# ЭТАП 2: ЗНАКОМСТВО С ПЧЁЛКОЙ
	# ========================================================
	if stump_button.has_method("set_locked"):
		stump_button.set_locked(true)
	if stump_button.has_method("stop_pulse"):
		stump_button.stop_pulse()

	# Показываем карточки пчёлок
	show_cards_group("bee")

	# Сажаем пчёлку на качели
	await swing_set.show_bee()
	_active_group = "bee"

	await play_ushastik_voice("beeSwingRu.mp3")

	# ⭐ Простое качание с пчёлкой 2 цикла (без пульсации карточек)
	pulse_enabled = false
	await swing_set.swing_set(2, BEE_TICKS, BEE_SOUND_MARKS)

	# ⭐ Первый проход: 2 цикла * 2 карточки = 4 карточки пчёлок
	_next_bee_card_index = 0
	pulse_enabled = true
	await swing_set.swing_set(2, BEE_TICKS, BEE_SOUND_MARKS)
	pulse_enabled = false

	# ⭐ Второй проход: повторяем цикл с пчёлками ещё раз (карточки 1–4)
	_next_bee_card_index = 0
	pulse_enabled = true
	await swing_set.swing_set(2, BEE_TICKS, BEE_SOUND_MARKS)
	pulse_enabled = false

	# Реплика «Повторяй за мной»
	await play_ushastik_voice("repeatSwingRu.mp3")

	# ========================================================
	# ПОВТОР ЦИКЛА С ПЧЁЛКАМИ + ПАЛЕЦ КАЖДУЮ СЕКУНДУ
	# ========================================================
	if stump_button.has_method("set_locked"):
		stump_button.set_locked(false)
	if stump_button.has_method("start_pulse"):
		stump_button.start_pulse()

	# ⭐ Простое покачивание качелей с пчёлкой 2 цикла (без пульсации карточек)
	pulse_enabled = false
	await swing_set.swing_set(2, BEE_TICKS, BEE_SOUND_MARKS)

	# ⭐ Включаем палец на 4 цикла (2 прохода по 2 цикла с пульсацией карточек)
	_finger_hint_enabled = true
	_run_bee_finger_sync(4)

	_next_bee_card_index = 0
	pulse_enabled = true
	await swing_set.swing_set(2, BEE_TICKS, BEE_SOUND_MARKS)
	pulse_enabled = false

	_next_bee_card_index = 0
	pulse_enabled = true
	await swing_set.swing_set(2, BEE_TICKS, BEE_SOUND_MARKS)
	pulse_enabled = false

	_finger_hint_enabled = false
	if finger and finger.has_method("hide_hint"):
		finger.hide_hint()

	# ⭐ Блокируем пенёк и останавливаем его пульсацию перед кнопкой «Задание»
	if stump_button.has_method("set_locked"):
		stump_button.set_locked(true)
	if stump_button.has_method("stop_pulse"):
		stump_button.stop_pulse()

	# ⭐ Показываем кнопку «Задание» и перепривязываем её обработчик
	await pause_between_replica()
	_show_task_button()


# ============================================================
# КНОПКА «ЗАДАНИЕ»
# ============================================================
# Показывает кнопку с текстом «Задание» и переключает её на новый обработчик
func _show_task_button() -> void:
	start_button.text = "Задание"
	for child in start_button.get_children():
		if child is Label:
			child.text = "Задание"

	# Отвязываем старый обработчик «Начать»
	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)

	# Подключаем новый обработчик «Задание»
	if not start_button.pressed.is_connected(_on_task_button_pressed):
		start_button.pressed.connect(_on_task_button_pressed)

	start_button.show()


# Обработчик кнопки «Задание»: запуск генерации задания
func _on_task_button_pressed() -> void:
	print("--- Нажата кнопка Задание (урок 7) ---")
	start_button.hide()

	# ⭐ Скрываем героев на карточках через modulate.a = 0.0 (без сдвига верстки)
	_hide_card_characters_keep_layout()

	# ⭐ Скрываем героев на качелях
	swing_set.show_none()

	await play_ushastik_voice("clapTaskRu.mp3")

	# Выбираем случайную комбинацию из 3 персонажей
	var combo: Array = _pick_random_task_combo()
	print("Задание: комбинация = ", combo)

	# Проигрываем блок для каждого персонажа по очереди
	for group in combo:
		while true:
			var ok: bool = await _play_task_block(group)

			if ok:
				# Верно: Ушастик радуется, звучит successRu, закрашивается морковка
				await progress.on_correct_answer()
				await get_tree().create_timer(1.0).timeout
				break
			else:
				# Неверно: Ушастик грустит, звучит failRu, повторяем этот же блок
				await progress.on_wrong_answer()
				await get_tree().create_timer(1.0).timeout

	# Все 3 блока пройдены — победа и конфетти
	await progress.trigger_victory()


# Выбирает случайную комбинацию задания (с защитой от повтора подряд)
func _pick_random_task_combo() -> Array:
	var combo: Array = []
	var guard := 0

	while guard < 10:
		combo = TASK_COMBOS[randi() % TASK_COMBOS.size()]
		if combo != _last_task_combo:
			break
		guard += 1

	_last_task_combo = combo
	return combo


# Проигрывает один блок задания для выбранного персонажа:
# показ -> простое качание -> пульсация пенька -> палец + сбор тапов -> проверка
func _play_task_block(group: String) -> bool:
	_active_group = group

	# Сажаем персонажа на качели и показываем его карточки
	if group == "hedgehog":
		await swing_set.show_hedgehog()
	else:
		await swing_set.show_bee()

	show_cards_group(group)
	await get_tree().create_timer(0.3).timeout

	# 1. Простое качание 2 цикла (без пульсации карточек)
	await _swing_group(group, 2, false)

	# 2. Разблокируем пенёк и запускаем его пульсацию
	if stump_button.has_method("set_locked"):
		stump_button.set_locked(false)
	if stump_button.has_method("start_pulse"):
		stump_button.start_pulse()

	# 3. Начинаем сбор тапов до старта пальца и пульсации карточек
	_tap_times.clear()
	_last_tap_msec = 0  # ⭐ Сбрасываем дебаунс для нового блока
	_tap_start_time = Time.get_ticks_msec() / 1000.0
	_tap_collecting = true

	# 4. Включаем палец-подсказку на 4 цикла
	_finger_hint_enabled = true
	if group == "hedgehog":
		_run_finger_sync(4, HEDGEHOG_TICKS)
	else:
		_run_bee_finger_sync(4)

	# 5. Два прохода по 2 цикла с пульсацией карточек + палец
	if group == "bee":
		_next_bee_card_index = 0
	await _swing_group(group, 2, true)

	if group == "bee":
		_next_bee_card_index = 0
	await _swing_group(group, 2, true)

	# Небольшая пауза, чтобы успеть поймать последние тапы
	await get_tree().create_timer(0.6).timeout

	# 6. Останавливаем сбор тапов
	_tap_collecting = false

	# 7. Прячем палец и блокируем пенёк
	_finger_hint_enabled = false
	if finger and finger.has_method("hide_hint"):
		finger.hide_hint()

	if stump_button.has_method("set_locked"):
		stump_button.set_locked(true)
	if stump_button.has_method("stop_pulse"):
		stump_button.stop_pulse()

	# 8. Строим ожидаемые тапы и проверяем
	var expected: Array[float] = _build_expected_taps(group, 4)
	var result: Dictionary = _evaluate_taps(expected, _tap_times)

	# Небольшая пауза перед следующим блоком
	await get_tree().create_timer(0.5).timeout

	return bool(result.get("correct", false))


# Универсальный запуск качелей для нужного персонажа
func _swing_group(group: String, cycles: int, pulse: bool) -> void:
	pulse_enabled = pulse
	if group == "hedgehog":
		await swing_set.swing_set(cycles, HEDGEHOG_TICKS)
	else:
		await swing_set.swing_set(cycles, BEE_TICKS, BEE_SOUND_MARKS)
	pulse_enabled = false


# ============================================================
# РЕАКЦИЯ НА ТИКИ КАЧЕЛЕЙ
# ============================================================
func _on_swing_tick(cycle_idx: int, mark_time: float) -> void:
	print("➡ _on_swing_tick: cycle_idx=", cycle_idx, " mark=", mark_time, " group=", _active_group)

	# ⭐ Подсветка сиденья качелей на каждый тик активного персонажа
	if _active_group == "bee":
		if swing_set.has_method("flash_active_character"):
			swing_set.flash_active_character("bee")
	elif _active_group == "hedgehog":
		if swing_set.has_method("flash_active_character"):
			swing_set.flash_active_character("hedgehog")

	# --- Логика пчёлки ---
	if _active_group == "bee":
		if not pulse_enabled:
			return

		var is_sound_tick: bool = false
		# ⭐ Сравнение с допуском, а не is_equal_approx
		for sm in BEE_SOUND_MARKS:
			if absf(mark_time - float(sm)) <= TICK_MATCH_TOLERANCE:
				is_sound_tick = true
				break

		if not is_sound_tick or bee_cards.is_empty():
			return

		# Берём следующую карточку по порядку (1, 2, 3, 4)
		var bee_card: Control = bee_cards[_next_bee_card_index % bee_cards.size()]
		_next_bee_card_index += 1

		print("   пчёлка: карточка #", _next_bee_card_index, " -> ", bee_card.name)

		if bee_card and bee_card.visible:
			play_taka_sound()
			if bee_card.has_method("animate_bees"):
				# Две пчелы по очереди за 2 секунды
				bee_card.animate_bees(TAKA_DURATION)
			else:
				pulse_card(bee_card)

	# --- Логика ёжика ---
	elif _active_group == "hedgehog":
		if not pulse_enabled or hedgehog_cards.is_empty():
			return

		var sub_idx: int = -1
		# ⭐ Сравнение с допуском, а не is_equal_approx
		for i in range(HEDGEHOG_TICKS.size()):
			if absf(mark_time - float(HEDGEHOG_TICKS[i])) <= TICK_MATCH_TOLERANCE:
				sub_idx = i
				break

		if sub_idx < 0:
			return

		var card_idx: int = (cycle_idx * HEDGEHOG_TICKS.size() + sub_idx) % hedgehog_cards.size()
		var hedge_card: Control = hedgehog_cards[card_idx]

		if hedge_card and hedge_card.visible:
			play_da_sound()
			pulse_card(hedge_card)


# ============================================================
# ПУЛЬСАЦИЯ ЁЖИКА В КАРТОЧКЕ
# ============================================================
func pulse_card(card: Control) -> void:
	var inner := card.get_node_or_null("MarginContainer/VBoxContainer") as Control
	if not inner:
		inner = card.find_child("VBoxContainer", true, false) as Control
	if not inner:
		inner = card

	card.z_index = 1

	var id: int = inner.get_instance_id()
	if _card_tweens.has(id) and _card_tweens[id] and _card_tweens[id].is_valid():
		_card_tweens[id].kill()

	inner.pivot_offset = inner.size / 2.0

	var tween := create_tween()
	_card_tweens[id] = tween

	tween.tween_property(inner, "scale", Vector2(1.2, 1.2), CARD_PULSE_DURATION * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(inner, "scale", Vector2(1.0, 1.0), CARD_PULSE_DURATION * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	tween.tween_callback(func() -> void:
		card.z_index = 0
		_card_tweens.erase(id)
	)


# ============================================================
# ПОЯВЛЕНИЕ ЭЛЕМЕНТОВ И КАРТОЧКИ
# ============================================================
func show_elements_smoothly() -> void:
	ushastic.show()
	swing_set.show()
	stump_button.show()
	cards_container_v_box.show()

	cards_container_h_box.modulate.a = 0.0
	ushastic.modulate.a = 0.0
	swing_set.modulate.a = 0.0
	stump_button.modulate.a = 0.0

	ushastic.scale = Vector2(0.5, 0.5)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(ushastic, "modulate:a", 1.0, 0.4)
	tween.tween_property(swing_set, "modulate:a", 1.0, 0.4)
	tween.tween_property(stump_button, "modulate:a", 1.0, 0.4)


func hide_all_cards() -> void:
	cards_container_h_box.modulate.a = 0.0
	for child in cards_container_h_box.get_children():
		child.hide()


func show_cards_group(group: String) -> void:
	cards_container_h_box.modulate.a = 1.0

	for child in cards_container_h_box.get_children():
		var n: String = child.name.to_lower()
		if group == "hedgehog":
			child.visible = n.begins_with("hedgehog")
		elif group == "bee":
			child.visible = n.begins_with("bee")

		if child is Control:
			_reset_card_visual(child)


func _reset_card_visual(card: Control) -> void:
	if card.has_method("reset_bees"):
		card.reset_bees()
	if card.has_method("reset_visual"):
		card.reset_visual()

	# ⭐ Возвращаем видимость контейнерам ёжика/пчёлок через modulate.a = 1.0
	var hedge_inner := card.get_node_or_null("MarginContainer/VBoxContainer") as Control
	if hedge_inner:
		hedge_inner.modulate.a = 1.0

	var c1 := card.get_node_or_null("MarginContainer/HBoxContainer/VBoxContainer") as Control
	if c1:
		c1.modulate.a = 1.0
	var c2 := card.get_node_or_null("MarginContainer/HBoxContainer/VBoxContainer2") as Control
	if c2:
		c2.modulate.a = 1.0

	card.scale = Vector2.ONE
	card.modulate = Color.WHITE
	card.z_index = 0


# Скрывает персонажей на карточках через modulate.a = 0.0, не ломая размер карточек
func _hide_card_characters_keep_layout() -> void:
	# Ёжики: контент внутри MarginContainer/VBoxContainer
	for card in hedgehog_cards:
		if not card:
			continue
		var content := card.get_node_or_null("MarginContainer/VBoxContainer") as Control
		if content:
			content.modulate.a = 0.0

	# Пчёлки: два VBoxContainer внутри MarginContainer/HBoxContainer
	for card in bee_cards:
		if not card:
			continue
		var c1 := card.get_node_or_null("MarginContainer/HBoxContainer/VBoxContainer") as Control
		var c2 := card.get_node_or_null("MarginContainer/HBoxContainer/VBoxContainer2") as Control
		if c1:
			c1.modulate.a = 0.0
		if c2:
			c2.modulate.a = 0.0


# ============================================================
# ЗВУКИ
# ============================================================
func play_sfx_from(dir_path: String, file_name: String) -> void:
	var path: String = dir_path + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	var player := _get_free_sfx_player()
	player.stream = load(path)
	player.play()


func play_da_sound() -> void:
	play_sfx_from(SOUND_DIR_LESSON3, "da.mp3")


func play_taka_sound() -> void:
	play_sfx_from(SOUND_DIR_LESSON3, "taka.mp3")


# Реплика Ушастика с паузой 1 сек до и 1 сек после
func play_ushastik_voice(file_name: String) -> void:
	var path: String = SOUND_DIR_LESSON7 + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	await pause_between_replica()
	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	await pause_between_replica()


# Общая реплика из папки lesson1 — тоже с паузой до и после
func play_ushastik_voice_1(file_name: String) -> void:
	var path: String = SOUND_DIR_LESSON1 + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	await pause_between_replica()
	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	await pause_between_replica()

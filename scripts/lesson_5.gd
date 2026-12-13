extends Control

# ============================================================
# ⭐ КОНСТАНТЫ И НАСТРОЙКИ
# ============================================================
# Сцены карточек
const HEDGEHOG_SCENE = preload("res://scenes/hedgehogCard.tscn")
const BEE_SCENE = preload("res://scenes/bee_card.tscn")

# Звук удара по пеньку (загружается один раз при старте сцены для быстрого отклика)
const KNOCK_SOUND = preload("res://assets/sounds/lesson5/knock.mp3")

# Цвета для морковок (пустая и закрашенная)
const BODY_EMPTY_COLOR = Color(1.0, 0.6, 0.0, 0.3)
const TAIL_EMPTY_COLOR = Color(0.2, 0.8, 0.2, 0.3)
const BODY_FILLED_COLOR = Color(1.0, 0.6, 0.0, 1.0)
const TAIL_FILLED_COLOR = Color(0.2, 0.8, 0.2, 1.0)

# ⭐ Тайминги (вынесены в константы для удобной настройки)
const TAP_TIMEOUT = 5.0             # Сколько ждать первого тапа, прежде чем показать подсказку
const DOUBLE_TAP_WINDOW = 0.6       # Окно между двумя ударами для "пчёлки"
const SILENCE_AFTER_ENOUGH = 0.6    # Тишина, чтобы понять, что ребёнок закончил (если тапов достаточно)
const SILENCE_AFTER_PARTIAL = 2.5   # Тишина, чтобы понять, что ребёнок закончил (если тапов мало)
const DELAY_BETWEEN_CARDS = 0.5     # Пауза между озвучкой карточек
const MAX_CARROWS = 3               # Сколько морковок нужно для победы

# ============================================================
# ⭐ ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ============================================================
@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var start_buttom: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var persons_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/StumpButton
@onready var finger: Control = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/StumpButton/Finger
@onready var spacer: Control = $MarginContainer/VBoxContainer/PersonsContainer/Spacer
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton
@onready var confetti_particles = $ConfettiParticles
@onready var victory_player = $Victory

# Опциональная ссылка (get_node_or_null не выдаст ошибку, если узла нет)
@onready var jumping_ushastic: Node2D = get_node_or_null("MarginContainer/VBoxContainer/PersonsContainer/JumpingUshastic")

# ⭐ Массив морковок для удобной работы (вместо body_one, body_two и т.д.)
@onready var carrots: Array[Node] = [
	$MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1,
	$MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2,
	$MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3
]

# ============================================================
# ⭐ ПЕРЕМЕННЫЕ СОСТОЯНИЯ
# ============================================================
var carrots_collected: int = 0
var _stump_pulse_tween: Tween
var _default_sfx_stream: AudioStream

# Для сбора тапов
var _collecting_taps: bool = false
var _collected_taps: Array[float] = []
var _repeat_requested: bool = false

# ============================================================
# ⭐ ЖИЗНЕННЫЙ ЦИКЛ (ИНИЦИАЛИЗАЦИЯ)
# ============================================================
func _ready() -> void:
	cards_container_v_box.hide()
	stump_button.hide()
	spacer.hide()
	spacer.custom_minimum_size.x = 200
	
	for card in cards_container_h_box.get_children():
		card.queue_free()
		
	# Делаем все морковки "пустыми"
	for carrot in carrots:
		carrot.get_node("body").modulate = BODY_EMPTY_COLOR
		carrot.get_node("tail").modulate = TAIL_EMPTY_COLOR
		
	confetti_particles.emitting = false
	if jumping_ushastic:
		jumping_ushastic.hide()
		
	# Запоминаем "родной" звук SFX (bump.mp3) из инспектора
	_default_sfx_stream = sfx_player.stream
	
	start_buttom.pressed.connect(_on_start_button_pressed, CONNECT_ONE_SHOT)
	
	# Кнопка "Повтор" подключается к лямбда-функции, которая просто ставит флаг
	repeat_button.pressed.connect(func(): _repeat_requested = true)
	_set_repeat_enabled(false)


# ============================================================
# ⭐ ОСНОВНОЙ СЦЕНАРИЙ УРОКА
# ============================================================
func _on_start_button_pressed() -> void:
	start_buttom.hide()
	
	# --- 1. Приветствие ---
	await play_voice("lesson5", "greetingRu.mp3")
	await pause_between_replica()
	
	# --- 2. Уменьшение Ушастика ---
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.7, 0.7), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	spacer.show()
	
	cards_container_v_box.show()
	cards_container_h_box.modulate.a = 0.0 # Карточки прозрачные
	stump_button.show()
	_set_stump_locked(true)
	await pause_between_replica()
	
	# --- 3. Знакомство: Ёжик (1 удар) ---
	await play_voice("lesson5", "watchStumpRu.mp3")
	await pause_between_replica()
	await play_voice("lesson5", "oneKnockRu.mp3")
	
	finger.show_single_knock()
	await finger.finger_tween.finished
	await get_tree().create_timer(0.5).timeout
	
	await _wait_for_intro_taps(["hedgehog"])
	
	# ⭐ Звук и карточка появляются одновременно
	_play_sound("res://assets/sounds/lesson3/da.mp3")
	cards_container_h_box.modulate.a = 1.0
	show_cards(["hedgehog"])
	
	await get_tree().create_timer(1.5).timeout
	cards_container_h_box.modulate.a = 0.0 # Скрываем карточку
	
	# --- 4. Знакомство: Пчёлка (2 удара) ---
	await play_voice("lesson5", "twoKnockRu.mp3")
	
	finger.show_double_knock()
	await finger.finger_tween.finished
	await get_tree().create_timer(0.5).timeout
	
	await _wait_for_intro_taps(["bee"])
	
	# ⭐ Звук и карточка появляются одновременно
	_play_sound("res://assets/sounds/lesson3/taka.mp3")
	cards_container_h_box.modulate.a = 1.0
	show_cards(["bee"])
	
	await get_tree().create_timer(2.0).timeout
	cards_container_h_box.modulate.a = 0.0
	await pause_between_replica()
	
	_stop_all_audio()
	
	# --- 5. Кнопка "Задание" ---
	start_buttom.text = "Задание"
	start_buttom.show()
	await start_buttom.pressed
	start_buttom.hide()
	
	_stop_all_audio()
	await get_tree().create_timer(0.3).timeout
	
	# --- 6. Викторина ---
	await play_voice("lesson5", "taskRu.mp3")
	await pause_between_replica()
	await play_voice("lesson5", "2cardRu.mp3")
	await pause_between_replica()
	
	carrots_collected = 0
	# Генерируем все 4 комбинации по 2 карточки и перемешиваем их
	var combo_pool = _generate_all_combinations(2)
	combo_pool.shuffle()
	
	for i in range(MAX_CARROWS):
		await _execute_round(combo_pool[i], false) # false = режим викторины
		
	await trigger_victory()


# ============================================================
# ⭐ РЕЖИМ СВОБОДНОЙ ИГРЫ
# ============================================================
func _run_free_mode() -> void:
	const ROUNDS_3 = 2
	const ROUNDS_4 = 4
	var last_combo = []
	
	for i in range(ROUNDS_3 + ROUNDS_4):
		var combo_size = 3 if i < ROUNDS_3 else 4
		var chosen_combo = _generate_random_combo(combo_size)
		var guard = 0
		
		# Защита от повтора предыдущей комбинации
		while chosen_combo == last_combo and guard < 10:
			chosen_combo = _generate_random_combo(combo_size)
			guard += 1
		last_combo = chosen_combo
		
		await _execute_round(chosen_combo, true) # true = свободный режим


# ============================================================
# ⭐ УНИВЕРСАЛЬНЫЙ РАУНД (Для викторины и свободной игры)
# ============================================================
func _execute_round(combo: Array, is_free_mode: bool) -> void:
	cards_container_h_box.modulate.a = 1.0
	show_cards(combo)
	_set_repeat_enabled(true) # Включаем кнопку "Повтор"
	
	await _play_card_sequence_voice(combo)
	await get_tree().create_timer(1.5).timeout
	
	# Цикл попыток: пока ребёнок не протапает верно
	while true:
		_set_stump_locked(false)
		_start_stump_pulse()
		
		var correct = await _wait_for_card_sequence(combo)
		
		_set_stump_locked(true)
		_stop_stump_pulse()
		
		if correct:
			break # Выходим из цикла, если верно
			
		# Если неверно — звук ошибки и показ пальцем
		await play_voice("lesson1", "failRu.mp3")
		await get_tree().create_timer(0.5).timeout
		await _show_finger_hint(combo)
	
	_set_repeat_enabled(false) # Выключаем кнопку "Повтор"
	await play_voice("lesson1", "successRu.mp3")
	
	if ushastic.has_method("jump_ushastic"):
		ushastic.jump_ushastic()
	
	# Обработка победы в раунде (разная логика для викторины и свободной игры)
	if is_free_mode:
		await get_tree().create_timer(0.5).timeout
		cards_container_h_box.modulate.a = 0.0
		await get_tree().create_timer(0.6).timeout
	else:
		color_next_carrot() # Закрашиваем морковку только в викторине
		await get_tree().create_timer(1.0).timeout
		cards_container_h_box.modulate.a = 0.0
		await get_tree().create_timer(0.3).timeout


# ============================================================
# ⭐ ВВОД И ПРОВЕРКА ТАПОВ
# ============================================================

# Ожидание правильного ввода в интро (с подсказками пальца)
func _wait_for_intro_taps(combo: Array) -> void:
	_start_stump_pulse()
	_set_stump_locked(false)
	
	while true:
		var correct = await _wait_for_card_sequence(combo)
		_set_stump_locked(true)
		_stop_stump_pulse()
		
		if correct:
			break
			
		# При ошибке в интро показываем пальцем и даем попробовать снова
		await _show_finger_hint(combo)
		_set_stump_locked(false)
		_start_stump_pulse()


# Сбор и проверка тапов (ядро логики)
func _wait_for_card_sequence(sequence: Array) -> bool:
	finger.hide_hint()
	var expected_count = _get_expected_taps(sequence)
	var result = false
	var done = false
	
	while not done:
		# --- Начинаем сбор тапов ---
		_collected_taps.clear()
		_collecting_taps = true
		if stump_button.pressed.is_connected(_on_tap_collector):
			stump_button.pressed.disconnect(_on_tap_collector)
		stump_button.pressed.connect(_on_tap_collector)
		
		var collection_start = Time.get_ticks_msec() / 1000.0
		var last_tap_time = collection_start
		var last_count = 0
		var first_tap_seen = false
		var need_hint = false
		var repeat_hint = false
		
		# --- Внутренний цикл ожидания ---
		while true:
			await get_tree().create_timer(0.1).timeout
			var now = Time.get_ticks_msec() / 1000.0
			var tap_count = _collected_taps.size()
			
			# Прерывание по кнопке "Повтор"
			if _repeat_requested:
				_repeat_requested = false
				repeat_hint = true
				break
			
			# Если был новый тап — обновляем таймер тишины
			if tap_count != last_count:
				last_count = tap_count
				last_tap_time = now
				first_tap_seen = true
			
			var silent_for = now - last_tap_time
			
			# Условие: прошло 5 секунд, а тапов вообще не было -> показываем подсказку
			if not first_tap_seen and (now - collection_start) >= TAP_TIMEOUT:
				need_hint = true
				break
				
			# Условие: набрали достаточно тапов и помолчали 0.6 сек -> заканчиваем
			if tap_count >= expected_count and silent_for >= SILENCE_AFTER_ENOUGH:
				break
			# Условие: набрали мало тапов, но помолчали 2.5 сек -> заканчиваем (с ошибкой)
			elif tap_count > 0 and tap_count < expected_count and silent_for >= SILENCE_AFTER_PARTIAL:
				break
				
			# Защита от зависания (не больше 30 сек на один ввод)
			if now - collection_start > 30.0:
				break
		
		stump_button.pressed.disconnect(_on_tap_collector)
		_collecting_taps = false
		
		# --- Реакция на прерывания ---
		if repeat_hint:
			# Переигрываем озвучку карточек и начинаем сбор заново
			await _play_card_sequence_voice(sequence)
			await get_tree().create_timer(0.5).timeout
		elif need_hint:
			# Показываем пальцем и начинаем сбор заново
			await _show_finger_hint(sequence)
		else:
			# Ввод завершен — проверяем паттерн и выходим из внешнего цикла
			result = _check_tap_pattern(sequence, _collected_taps)
			done = true
	
	return result


# Проверка ритмического паттерна (совпадает ли количество и интервалы)
func _check_tap_pattern(sequence: Array, taps: Array) -> bool:
	if taps.size() != _get_expected_taps(sequence):
		return false
	
	var tap_idx = 0
	for i in range(sequence.size()):
		if sequence[i] == "hedgehog":
			tap_idx += 1 # Ёжик = 1 удар, просто пропускаем
		else:
			# Пчелка = 2 удара, проверяем интервал
			if tap_idx + 1 >= taps.size(): return false
			if taps[tap_idx + 1] - taps[tap_idx] > DOUBLE_TAP_WINDOW: return false
			tap_idx += 2
	return true


# ============================================================
# ⭐ ВИЗУАЛЬНЫЕ И ЗВУКОВЫЕ ПОМОЩНИКИ
# ============================================================
func _on_tap_collector() -> void:
	if not _collecting_taps: return
	_collected_taps.append(Time.get_ticks_msec() / 1000.0)
	_animate_knock()

# Анимация и звук удара по пеньку
func _animate_knock() -> void:
	sfx_player.stream = KNOCK_SOUND
	sfx_player.play()
	var squash = create_tween()
	squash.tween_property(stump_button, "scale", Vector2(1.2, 0.8), 0.1)
	squash.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.2)

# Показ пальцем нужного ритма
func _show_finger_hint(sequence: Array) -> void:
	for expected in sequence:
		if expected == "hedgehog":
			finger.show_single_knock(false) # false = не скрывать палец между карточками
		else:
			finger.show_double_knock(false)
		await finger.finger_tween.finished
	finger.hide_hint()
	await get_tree().create_timer(0.3).timeout

# Озвучка всех карточек в последовательности
func _play_card_sequence_voice(sequence: Array) -> void:
	for i in range(sequence.size()):
		if i > 0:
			await get_tree().create_timer(DELAY_BETWEEN_CARDS).timeout
		var file = "hedgehogRu.mp3" if sequence[i] == "hedgehog" else "beeRu.mp3"
		await play_voice("lesson5", file)

# Универсальное воспроизведение голоса
func play_voice(folder: String, file_name: String) -> void:
	var path = "res://assets/sounds/%s/%s" % [folder, file_name]
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ Звук не найден: ", path)

# Короткий звук (SFX)
func _play_sound(path: String) -> void:
	if ResourceLoader.exists(path):
		sfx_player.stream = load(path)
		sfx_player.play()
	else:
		print("⚠️ Звук не найден: ", path)

# Принудительная остановка звуков и сброс SFX на "родной"
func _stop_all_audio() -> void:
	sfx_player.stop()
	voice_player.stop()
	sfx_player.stream = _default_sfx_stream


# ============================================================
# ⭐ UI И АНИМАЦИИ
# ============================================================
func _set_stump_locked(is_locked: bool) -> void:
	stump_button.disabled = is_locked
	stump_button.modulate = Color(0.5, 0.5, 0.5, 1.0) if is_locked else Color(1, 1, 1, 1)
	if is_locked: _stop_stump_pulse()

func _start_stump_pulse() -> void:
	_stop_stump_pulse()
	_stump_pulse_tween = create_tween().set_loops(0)
	_stump_pulse_tween.tween_property(stump_button, "scale", Vector2(1.08, 1.08), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stump_pulse_tween.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_stump_pulse() -> void:
	if _stump_pulse_tween and _stump_pulse_tween.is_valid():
		_stump_pulse_tween.kill()
	stump_button.scale = Vector2(1.0, 1.0)

func _set_repeat_enabled(enabled: bool) -> void:
	repeat_button.disabled = not enabled
	repeat_button.modulate = Color(1, 1, 1, 1) if enabled else Color(0.5, 0.5, 0.5, 1.0)
	if not enabled: _repeat_requested = false

# Пересоздание карточек на экране
func show_cards(sequence: Array) -> void:
	for card in cards_container_h_box.get_children():
		card.queue_free()
	for card_type in sequence:
		var new_card = HEDGEHOG_SCENE.instantiate() if card_type == "hedgehog" else BEE_SCENE.instantiate()
		if new_card: cards_container_h_box.add_child(new_card)

# Закрашивание следующей морковки
func color_next_carrot() -> void:
	if carrots_collected >= carrots.size(): return
	var carrot = carrots[carrots_collected]
	carrot.get_node("body").modulate = BODY_FILLED_COLOR
	carrot.get_node("tail").modulate = TAIL_FILLED_COLOR
	animate_carrot_pop(carrot)
	carrots_collected += 1

# Анимация "поп" для морковки
func animate_carrot_pop(carrot_node: Control) -> void:
	sfx_player.stream = _default_sfx_stream
	sfx_player.play()
	carrot_node.pivot_offset = carrot_node.size / 2
	var tween = create_tween()
	tween.tween_property(carrot_node, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(carrot_node, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Финальная победа (запуск свободного режима)
func trigger_victory() -> void:
	_set_repeat_enabled(false)
	_set_stump_locked(true)
	confetti_particles.emitting = true
	if ushastic.has_method("jump_ushastic"): ushastic.jump_ushastic()
	
	victory_player.play()
	await victory_player.finished
	await get_tree().create_timer(1.5).timeout
	await play_voice("lesson1", "hoorayRu.mp3")
	await get_tree().create_timer(1.5).timeout
	await play_voice("lesson1", "freeRu.mp3")
	await pause_between_replica()
	
	await _run_free_mode()
	_set_stump_locked(false)


# ============================================================
# ⭐ ГЕНЕРАТОРЫ И УТИЛИТЫ
# ============================================================
func pause_between_replica() -> void:
	await get_tree().create_timer(1.0).timeout

# Сколько всего ударов нужно для комбинации
func _get_expected_taps(sequence: Array) -> int:
	var count = 0
	for card in sequence: count += 1 if card == "hedgehog" else 2
	return count

# Генерирует ВСЕ возможные комбинации (например, для n=2 это 4 варианта)
func _generate_all_combinations(n: int) -> Array[Array]:
	var result: Array[Array] = []
	for i in range(1 << n):
		var combo = []
		for j in range(n):
			combo.append("bee" if (i & (1 << j)) else "hedgehog")
		result.append(combo)
	return result

# Генерирует случайную комбинацию для свободного режима (с фильтрами)
func _generate_random_combo(n: int) -> Array:
	var combo: Array = []
	for i in range(n):
		var candidates = ["hedgehog", "bee"]
		# Не разрешаем 3 пчёлки подряд
		if combo.size() >= 2 and combo[-1] == "bee" and combo[-2] == "bee":
			candidates = ["hedgehog"] 
		combo.append(candidates[randi() % candidates.size()])
		
	# Хотя бы один ёжик (иначе 4 пчёлки подряд — слишком тяжело)
	if not combo.has("hedgehog"):
		combo[randi() % n] = "hedgehog" 
	return combo

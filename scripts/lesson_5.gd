extends Control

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

const HEDGEHOG_SCENE = preload("res://scenes/hedgehogCard.tscn")
const BEE_SCENE = preload("res://scenes/bee_card.tscn")
const KNOCK_SOUND = preload("res://assets/sounds/lesson5/knock.mp3")   # ⭐ звук удара

@onready var body_one: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1/body
@onready var tail_one: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1/tail
@onready var body_two: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2/body
@onready var tail_two: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2/tail
@onready var body_three: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3/body
@onready var tail_three: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3/tail

@onready var confetti_particles = $ConfettiParticles
@onready var victory_player = $Victory
@onready var jumping_ushastic: Node2D = get_node_or_null("MarginContainer/VBoxContainer/PersonsContainer/JumpingUshastic")

# ⭐ ЦВЕТА МОРКОВОК
const BODY_EMPTY_COLOR = Color(1.0, 0.6, 0.0, 0.3)
const TAIL_EMPTY_COLOR = Color(0.2, 0.8, 0.2, 0.3)
const BODY_FILLED_COLOR = Color(1.0, 0.6, 0.0, 1.0)
const TAIL_FILLED_COLOR = Color(0.2, 0.8, 0.2, 1.0)

# ⭐ ЛОГИЧЕСКИЕ ПЕРЕМЕННЫЕ
var carrots_collected: int = 0
const MAX_CARROWS: int = 3

var _stump_pulse_tween: Tween

# ⭐ ДЛЯ ВИКТОРИНЫ: сбор тапов и проверка паттерна
var _collecting_taps: bool = false
var _collected_taps: Array = []   # времена тапов в секундах

# ⭐ Флаг «Повтор»: ребёнок нажал кнопку — нужно переиграть последовательность
var _repeat_requested: bool = false

# ⭐ «Родной» звук sfx_player из сцены (bump.mp3) — чтобы морковка играла его,
# а не «залипший» da/taka от intro
var _default_sfx_stream: AudioStream


# ============================================================
# ⭐ УТИЛИТА: ЖДЁТ ТАП, НО НЕ ДОЛЬШЕ timeout СЕКУНД
# Возвращает true, если тап случился, false — если истёк таймаут.
# ВАЖНО: выходит СРАЗУ по тапу, а не ждёт полный таймаут.
# ============================================================
func _wait_for_tap_or_timeout(timeout: float) -> bool:
	# Массив — обходим ограничение GDScript: лямбда захватывает по значению,
	# но элементы массива менять можно
	var tapped = [false]
	var cb = func():
		tapped[0] = true
		_animate_knock()      # ⭐ мгновенная визуальная отдача
	stump_button.pressed.connect(cb)
	
	var start_ms = Time.get_ticks_msec()
	var timeout_ms = int(timeout * 1000)
	
	# ⭐ Опрос каждые 20 мс: выходим сразу по тапу
	while not tapped[0] and (Time.get_ticks_msec() - start_ms) < timeout_ms:
		await get_tree().create_timer(0.02).timeout
	
	if stump_button.pressed.is_connected(cb):
		stump_button.pressed.disconnect(cb)
	
	return tapped[0]


# ============================================================
# ⭐ КНОПКА «ПОВТОР»
# ============================================================

# ⭐ Включить/выключить кнопку «Повтор» (и сбросить «зависший» флаг)
func _set_repeat_enabled(enabled: bool):
	repeat_button.disabled = not enabled
	if enabled:
		repeat_button.modulate = Color(1, 1, 1, 1)
	else:
		repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
		_repeat_requested = false  # ⭐ сбрасываем накопленный клик

# ⭐ Колбэк кнопки «Повтор»
func _on_repeat_button_pressed():
	_repeat_requested = true


# ============================================================
# ⭐ ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	cards_container_v_box.hide()
	stump_button.hide()
	
	spacer.hide()
	spacer.custom_minimum_size.x = 200
	
	for card in cards_container_h_box.get_children():
		card.queue_free()
	
	start_buttom.pressed.connect(_on_start_button_pressed, CONNECT_ONE_SHOT)
	
	body_one.modulate = BODY_EMPTY_COLOR
	tail_one.modulate = TAIL_EMPTY_COLOR
	body_two.modulate = BODY_EMPTY_COLOR
	tail_two.modulate = TAIL_EMPTY_COLOR
	body_three.modulate = BODY_EMPTY_COLOR
	tail_three.modulate = TAIL_EMPTY_COLOR
	
	confetti_particles.emitting = false
	
	if jumping_ushastic:
		jumping_ushastic.hide()
	
	# ⭐ Запоминаем «родной» звук SFX — именно его будет играть морковка
	_default_sfx_stream = sfx_player.stream
	
	# ⭐ Кнопка «Повтор» — подключение и изначальная блокировка
	repeat_button.pressed.connect(_on_repeat_button_pressed)
	_set_repeat_enabled(false)


# ============================================================
# ⭐ ОСНОВНОЙ СЦЕНАРИЙ
# ============================================================
func _on_start_button_pressed():
	start_buttom.hide()
	
	# --- ШАГ 1: приветствие ---
	await play_voice("greetingRu.mp3")
	await pause_between_replica()
	
	# --- ШАГ 2: уменьшение Ушастика ---
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.7, 0.7), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	spacer.show()
	
	cards_container_v_box.show()
	cards_container_h_box.modulate.a = 0.0
	
	stump_button.show()
	_set_stump_locked(true)
	await pause_between_replica()
	
	# --- ШАГ 3: смотри на пенек ---
	await play_voice("watchStumpRu.mp3")
	await pause_between_replica()
	
	
	# --- ШАГ 4: один удар ---
	await play_voice("oneKnockRu.mp3")
	
	# ⭐ ПАЛЕЦ ПОКАЗЫВАЕТ ОДИН УДАР (демонстрация)
	finger.show_single_knock()
	await finger.finger_tween.finished
	await get_tree().create_timer(0.5).timeout
	
	_start_stump_pulse()
	_set_stump_locked(false)
	await _wait_for_single_knock()
	
	cards_container_h_box.modulate.a = 1.0
	show_cards(["hedgehog"])
	await get_tree().create_timer(1.5).timeout
	cards_container_h_box.modulate.a = 0.0
	
	# --- ШАГ 5: два удара ---
	await play_voice("twoKnockRu.mp3")
	
	# ⭐ ПАЛЕЦ ПОКАЗЫВАЕТ ДВА БЫСТРЫХ УДАРА (демонстрация)
	finger.show_double_knock()
	await finger.finger_tween.finished
	await get_tree().create_timer(0.5).timeout
	
	_start_stump_pulse()
	_set_stump_locked(false)
	await _wait_for_double_knock()
	
	cards_container_h_box.modulate.a = 1.0
	show_cards(["bee"])
	await get_tree().create_timer(2.0).timeout
	cards_container_h_box.modulate.a = 0.0
	await pause_between_replica()
	
	# ⭐ Глушим и возвращаем «родной» звук SFX
	sfx_player.stop()
	voice_player.stop()
	sfx_player.stream = _default_sfx_stream
	
	# ============================================================
	# ⭐ ШАГ 6: КНОПКА "Задание"
	# ============================================================
	start_buttom.text = "Задание"
	start_buttom.show()
	await start_buttom.pressed
	start_buttom.hide()
	
	sfx_player.stop()
	voice_player.stop()
	sfx_player.stream = _default_sfx_stream
	await get_tree().create_timer(0.3).timeout
	
	# ============================================================
	# ⭐ ШАГ 7: ВИКТОРИНА — 3 раунда по 2 карточки (без повторов)
	# ============================================================
	await play_voice("taskRu.mp3")
	await pause_between_replica()
	await play_voice("2cardRu.mp3")
	await pause_between_replica()

	
	# ⭐ Пул комбинаций — перемешиваем один раз, потом берём по одной
	var combo_pool = [
		["hedgehog", "hedgehog"],
		["hedgehog", "bee"],
		["bee", "hedgehog"],
		["bee", "bee"]
	]
	combo_pool.shuffle()
	
	carrots_collected = 0
	
	for round_idx in range(MAX_CARROWS):
		var chosen_combo = combo_pool[round_idx]
		
		await _run_tap_check_round(chosen_combo)
		
		await play_voice_1("successRu.mp3")
		
		if ushastic.has_method("jump_ushastic"):
			ushastic.jump_ushastic()
		color_next_carrot()
		await get_tree().create_timer(1.0).timeout
		
		cards_container_h_box.modulate.a = 0.0
		await get_tree().create_timer(0.3).timeout
	
	await trigger_victory()


# ============================================================
# ⭐ ОДИН РАУНД ВИКТОРИНЫ (по 2 карточки)
# ============================================================
func _run_tap_check_round(chosen_combo: Array):
	cards_container_h_box.modulate.a = 1.0
	show_cards(chosen_combo)
	
	# ⭐ Кнопка «Повтор» доступна во время этого раунда
	_set_repeat_enabled(true)
	
	# Озвучка по одной карточке
	for i in range(chosen_combo.size()):
		if i > 0:
			await get_tree().create_timer(0.5).timeout
		if chosen_combo[i] == "hedgehog":
			await play_voice("hedgehogRu.mp3")
		else:
			await play_voice("beeRu.mp3")
	
	await get_tree().create_timer(1.5).timeout
	
	while true:
		_set_stump_locked(false)
		_start_stump_pulse()
		
		var correct = await _wait_for_card_sequence(chosen_combo)
		
		_set_stump_locked(true)
		_stop_stump_pulse()
		
		if correct:
			# ⭐ Раунд пройден — повтор больше не нужен
			_set_repeat_enabled(false)
			return
		else:
			await play_voice_1("failRu.mp3")
			
			await get_tree().create_timer(0.5).timeout
			
			for expected in chosen_combo:
				if expected == "hedgehog":
					finger.show_single_knock(false)
				else:
					finger.show_double_knock(false)
				await finger.finger_tween.finished
			
			finger.hide_hint()
			await get_tree().create_timer(0.3).timeout


# ============================================================
# ⭐ МОРКОВКИ
# ============================================================
func color_next_carrot():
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


func animate_carrot_pop(carrot_node: Control):
	sfx_player.stream = _default_sfx_stream
	sfx_player.play()
	
	carrot_node.pivot_offset = carrot_node.size / 2
	var tween = create_tween()
	tween.tween_property(carrot_node, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(carrot_node, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ============================================================
# ⭐ ПОБЕДА → СВОБОДНЫЙ РЕЖИМ
# ============================================================
func trigger_victory():
	_set_repeat_enabled(false)   # ⭐ на время победы повтор не нужен
	_set_stump_locked(true)
	confetti_particles.emitting = true
	if ushastic.has_method("jump_ushastic"):
		ushastic.jump_ushastic()
	victory_player.play()
	await victory_player.finished
	await get_tree().create_timer(1.5).timeout
	await play_voice_1("hoorayRu.mp3")
	await get_tree().create_timer(1.5).timeout
	await play_voice_1("freeRu.mp3")
	await pause_between_replica()

	
	await _run_free_mode()
	
	_set_stump_locked(false)


# ============================================================
# ⭐ СВОБОДНЫЙ РЕЖИМ для 3–5 лет
# 2 раунда по 3 карточки + 4 раунда по 4 карточки = 6 раундов
# ============================================================
func _run_free_mode():
	const ROUNDS_3 = 2
	const ROUNDS_4 = 4
	
	var last_combo = []
	
	for i in range(ROUNDS_3):
		var chosen_combo = _generate_random_combo(3)
		var guard = 0
		while chosen_combo == last_combo and guard < 10:
			chosen_combo = _generate_random_combo(3)
			guard += 1
		last_combo = chosen_combo
		
		await _run_free_round(chosen_combo)
		
		cards_container_h_box.modulate.a = 0.0
		await get_tree().create_timer(0.6).timeout
	
	for i in range(ROUNDS_4):
		var chosen_combo = _generate_random_combo(4)
		var guard = 0
		while chosen_combo == last_combo and guard < 10:
			chosen_combo = _generate_random_combo(4)
			guard += 1
		last_combo = chosen_combo
		
		await _run_free_round(chosen_combo)
		
		cards_container_h_box.modulate.a = 0.0
		await get_tree().create_timer(0.6).timeout


# ⭐ Генерирует случайную последовательность из N карточек.
# Фильтры для 3–5 лет:
#   - не больше 2 пчёлок подряд
#   - хотя бы один ёжик
func _generate_random_combo(n: int) -> Array:
	var combo: Array = []
	var types = ["hedgehog", "bee"]
	
	for i in range(n):
		var candidates = types.duplicate()
		
		# Не разрешаем 3 bee подряд
		if combo.size() >= 2 and combo[-1] == "bee" and combo[-2] == "bee":
			candidates = ["hedgehog"]
		
		combo.append(candidates[randi() % candidates.size()])
	
	# Хотя бы один ёжик — иначе слишком тяжело для малыша
	if not combo.has("hedgehog"):
		combo[randi() % n] = "hedgehog"
	
	return combo


# Один раунд свободного режима
func _run_free_round(chosen_combo: Array):
	cards_container_h_box.modulate.a = 1.0
	show_cards(chosen_combo)
	
	# ⭐ Кнопка «Повтор» доступна во время этого раунда
	_set_repeat_enabled(true)
	
	# Озвучка по одной карточке
	for i in range(chosen_combo.size()):
		if i > 0:
			await get_tree().create_timer(0.5).timeout
		if chosen_combo[i] == "hedgehog":
			await play_voice("hedgehogRu.mp3")
		else:
			await play_voice("beeRu.mp3")
	
	await get_tree().create_timer(1.5).timeout
	
	while true:
		_set_stump_locked(false)
		_start_stump_pulse()
		
		var correct = await _wait_for_card_sequence(chosen_combo)
		
		_set_stump_locked(true)
		_stop_stump_pulse()
		
		if correct:
			_set_repeat_enabled(false)  # ⭐ повтор больше не нужен
			await play_voice_1("successRu.mp3")
			if ushastic.has_method("jump_ushastic"):
				ushastic.jump_ushastic()
			await get_tree().create_timer(0.5).timeout
			return
		else:
			await play_voice_1("failRu.mp3")
			await get_tree().create_timer(0.5).timeout
			
			for expected in chosen_combo:
				if expected == "hedgehog":
					finger.show_single_knock(false)
				else:
					finger.show_double_knock(false)
				await finger.finger_tween.finished
			
			finger.hide_hint()
			await get_tree().create_timer(0.3).timeout


# ============================================================
# ⭐ ПЕНЁК
# ============================================================
func _set_stump_locked(is_locked: bool):
	stump_button.disabled = is_locked
	if is_locked:
		stump_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
		_stop_stump_pulse()
	else:
		stump_button.modulate = Color(1, 1, 1, 1)


func _start_stump_pulse():
	_stop_stump_pulse()
	_stump_pulse_tween = create_tween().set_loops(0)
	_stump_pulse_tween.tween_property(stump_button, "scale", Vector2(1.08, 1.08), 0.6)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stump_pulse_tween.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.6)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_stump_pulse():
	if _stump_pulse_tween and _stump_pulse_tween.is_valid():
		_stump_pulse_tween.kill()
	stump_button.scale = Vector2(1.0, 1.0)


# ============================================================
# ⭐ ЗНАКОМСТВО: ОДИН УДАР
# ============================================================
func _wait_for_single_knock():
	finger.hide_hint()
	
	const NO_TAP_TIMEOUT = 5.0
	const DOUBLE_TAP_WINDOW = 0.6
	
	var last_activity = Time.get_ticks_msec() / 1000.0
	
	while true:
		var now = Time.get_ticks_msec() / 1000.0
		var wait_time = max(0.1, NO_TAP_TIMEOUT - (now - last_activity))
		
		var got_tap = await _wait_for_tap_or_timeout(wait_time)
		now = Time.get_ticks_msec() / 1000.0
		
		if not got_tap:
			finger.show_single_knock()
			await finger.finger_tween.finished
			await get_tree().create_timer(0.5).timeout
			last_activity = Time.get_ticks_msec() / 1000.0
			continue
		
		last_activity = now
		
		var got_second = await _wait_for_tap_or_timeout(DOUBLE_TAP_WINDOW)
		
		_set_stump_locked(true)
		
		if got_second:
			await get_tree().create_timer(1.0).timeout
			finger.show_single_knock()
			await finger.finger_tween.finished
			await get_tree().create_timer(0.5).timeout
			_set_stump_locked(false)
			_start_stump_pulse()
			last_activity = Time.get_ticks_msec() / 1000.0
			continue
		
		finger.hide_hint()
		await get_tree().create_timer(1.0).timeout
		_play_sound("res://assets/sounds/lesson3/da.mp3")
		return


# ============================================================
# ⭐ ЗНАКОМСТВО: ДВА УДАРА
# ============================================================
func _wait_for_double_knock():
	finger.hide_hint()
	
	const NO_TAP_TIMEOUT = 5.0
	const DOUBLE_TAP_WINDOW = 0.6
	
	var first_tap_time = -1.0
	var last_activity = Time.get_ticks_msec() / 1000.0
	
	while true:
		var now = Time.get_ticks_msec() / 1000.0
		
		var wait_time
		if first_tap_time == -1.0:
			wait_time = max(0.1, NO_TAP_TIMEOUT - (now - last_activity))
		else:
			wait_time = max(0.1, DOUBLE_TAP_WINDOW - (now - first_tap_time))
		
		var got_tap = await _wait_for_tap_or_timeout(wait_time)
		now = Time.get_ticks_msec() / 1000.0
		
		if got_tap:
			last_activity = now
			
			if first_tap_time == -1.0:
				first_tap_time = now
			else:
				if now - first_tap_time <= DOUBLE_TAP_WINDOW:
					_set_stump_locked(true)
					finger.hide_hint()
					await get_tree().create_timer(1.0).timeout
					_play_sound("res://assets/sounds/lesson3/taka.mp3")
					return
				else:
					first_tap_time = now
		else:
			if first_tap_time == -1.0:
				finger.show_double_knock()
				await finger.finger_tween.finished
				await get_tree().create_timer(0.5).timeout
				last_activity = Time.get_ticks_msec() / 1000.0
			else:
				finger.show_double_knock()
				await finger.finger_tween.finished
				await get_tree().create_timer(0.5).timeout
				first_tap_time = -1.0
				last_activity = Time.get_ticks_msec() / 1000.0


# ============================================================
# ⭐ ВСПОМОГАТЕЛЬНЫЕ
# ============================================================
func _animate_knock():
	# ⭐ Звук удара по пеньку — на каждый тап
	sfx_player.stream = KNOCK_SOUND
	sfx_player.play()
	
	# Визуальная «отдача» пенька
	var squash = create_tween()
	squash.tween_property(stump_button, "scale", Vector2(1.2, 0.8), 0.1)
	squash.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.2)

func _play_sound(path: String):
	if ResourceLoader.exists(path):
		sfx_player.stream = load(path)
		sfx_player.play()
	else:
		print("    ⚠️ Звук не найден: ", path)


func pause_between_replica():
	await get_tree().create_timer(1.0).timeout


func show_cards(sequence: Array):
	for card in cards_container_h_box.get_children():
		card.queue_free()
	for card_type in sequence:
		var new_card
		if card_type == "hedgehog":
			new_card = HEDGEHOG_SCENE.instantiate()
		elif card_type == "bee":
			new_card = BEE_SCENE.instantiate()
		if new_card:
			cards_container_h_box.add_child(new_card)


func play_voice(file_name: String):
	var path = "res://assets/sounds/lesson5/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("    ⚠️ Звук не найден: ", path)


func play_voice_1(file_name: String):
	var path = "res://assets/sounds/lesson1/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("    ⚠️ Звук не найден: ", path)


# ============================================================
# ⭐ ПРОВЕРКА ПОСЛЕДОВАТЕЛЬНОСТИ — СБОР ТАПОВ + ПРОВЕРКА ПАТТЕРНА
# ============================================================

# Колбэк на каждый удар во время сбора
func _on_tap_collector():
	if not _collecting_taps:
		return
	_collected_taps.append(Time.get_ticks_msec() / 1000.0)
	_animate_knock()


# Собирает ВСЕ тапы до тишины, потом проверяет паттерн.
# Если нажали «Повтор» — переигрывает последовательность и начинает сбор заново.
# Если ребёнок вообще не нажимает за 5с — палец показывает полный ритм.
func _wait_for_card_sequence(sequence: Array) -> bool:
	finger.hide_hint()
	
	const NO_TAP_TIMEOUT = 5.0
	const SILENCE_AFTER_ENOUGH = 0.6
	const SILENCE_AFTER_PARTIAL = 2.5
	
	var expected_count = 0
	for card in sequence:
		expected_count += 1 if card == "hedgehog" else 2
	
	var result = false
	var done = false
	
	while not done:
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
		var repeat_hint = false     # ⭐ нажали «Повтор»
		
		while true:
			await get_tree().create_timer(0.1).timeout
			var now = Time.get_ticks_msec() / 1000.0
			var tap_count = _collected_taps.size()
			
			# ⭐ Нажата кнопка «Повтор» — прерываем сбор и переигрываем последовательность
			if _repeat_requested:
				_repeat_requested = false
				repeat_hint = true
				break
			
			if tap_count != last_count:
				last_count = tap_count
				last_tap_time = now
				first_tap_seen = true
			
			var silent_for = now - last_tap_time
			
			if not first_tap_seen and (now - collection_start) >= NO_TAP_TIMEOUT:
				need_hint = true
				break
			if tap_count >= expected_count and silent_for >= SILENCE_AFTER_ENOUGH:
				break
			elif tap_count > 0 and tap_count < expected_count and silent_for >= SILENCE_AFTER_PARTIAL:
				break
			if now - collection_start > 30.0:
				break
		
		stump_button.pressed.disconnect(_on_tap_collector)
		_collecting_taps = false
		
		if repeat_hint:
			# ⭐ Переигрываем всю последовательность и начинаем сбор заново
			for card in sequence:
				if card == "hedgehog":
					await play_voice("hedgehogRu.mp3")
				else:
					await play_voice("beeRu.mp3")
				await get_tree().create_timer(0.3).timeout
			await get_tree().create_timer(0.5).timeout
			continue
		elif need_hint:
			for expected in sequence:
				if expected == "hedgehog":
					finger.show_single_knock(false)
				else:
					finger.show_double_knock(false)
				await finger.finger_tween.finished
			finger.hide_hint()
			await get_tree().create_timer(0.3).timeout
		else:
			result = _check_tap_pattern(sequence, _collected_taps)
			done = true
	
	return result


# Проверяет количество тапов и интервалы внутри каждой пчёлки
func _check_tap_pattern(sequence: Array, taps: Array) -> bool:
	var expected_count = 0
	for card in sequence:
		expected_count += 1 if card == "hedgehog" else 2
	
	# 1. Количество должно совпасть
	if taps.size() != expected_count:
		return false
	
	# 2. Проверяем интервалы внутри bee
	var tap_idx = 0
	for i in range(sequence.size()):
		var card = sequence[i]
		if card == "hedgehog":
			tap_idx += 1
		else:
			if tap_idx + 1 >= taps.size():
				return false
			var dt = taps[tap_idx + 1] - taps[tap_idx]
			if dt > 0.6:
				return false
			tap_idx += 2
	
	return true
	

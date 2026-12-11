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

const HEDGEHOG_SCENE = preload("res://scenes/hedgehogCard.tscn")
const BEE_SCENE = preload("res://scenes/bee_card.tscn")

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

# Для intro (знакомство)
var _is_double_tap: bool = false
var _first_tap_time: float = -1.0
var _double_tap_watchdog_active: bool = false
var _stump_pulse_tween: Tween

# ⭐ ДЛЯ ВИКТОРИНЫ: сбор тапов и проверка паттерна
var _collecting_taps: bool = false
var _collected_taps: Array = []   # времена тапов в секундах

# ⭐ «Родной» звук sfx_player из сцены (bump.mp3) — чтобы морковка играла его,
# а не «залипший» da/taka от intro
var _default_sfx_stream: AudioStream


# ============================================================
# ⭐ УТИЛИТА: ИМЯ ФАЙЛА ИЗ AUDIOSTREAM
# ============================================================
func _stream_name(player: AudioStreamPlayer) -> String:
	if player == null or player.stream == null:
		return "<null>"
	return player.stream.resource_path.get_file()


# ============================================================
# ⭐ УТИЛИТА: СНИМОК СОСТОЯНИЯ ЗВУКОВ (можно оставить/убрать)
# ============================================================
func _dump_audio_state(tag: String):
	print("🔊 [%s] sfx.playing=%s | sfx.stream=%s | voice.playing=%s | voice.stream=%s" % [
		tag,
		sfx_player.playing,
		_stream_name(sfx_player),
		voice_player.playing,
		_stream_name(voice_player)
	])


# ============================================================
# ⭐ ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("=== _ready() ===")
	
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
	print("💾 Запомнили default SFX = ", _stream_name(sfx_player))


# ============================================================
# ⭐ ОСНОВНОЙ СЦЕНАРИЙ
# ============================================================
func _on_start_button_pressed():
	print("\n=== _on_start_button_pressed() START ===")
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
	print("Показываем пальцем ОДИН удар для Ежика...")
	finger.show_single_knock()
	await finger.finger_tween.finished
	await get_tree().create_timer(0.5).timeout
	
	print("Теперь ждем ОДИН медленный удар по пеньку для Ежика...")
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
	print("Показываем пальцем ДВА удара для Пчелок...")
	finger.show_double_knock()
	await finger.finger_tween.finished
	await get_tree().create_timer(0.5).timeout
	
	print("Теперь ждем два быстрых удара по пеньку для Пчелок...")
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
	print("Ждём нажатия кнопки 'Задание'...")
	await start_buttom.pressed
	start_buttom.hide()
	
	sfx_player.stop()
	voice_player.stop()
	sfx_player.stream = _default_sfx_stream
	await get_tree().create_timer(0.3).timeout
	
	# ============================================================
	# ⭐ ШАГ 7: ВИКТОРИНА — 3 раунда по 2 карточки
	# ============================================================
	await play_voice("2cardRu.mp3")
	
	var combinations_2 = [
		["hedgehog", "hedgehog"],
		["hedgehog", "bee"],
		["bee", "hedgehog"],
		["bee", "bee"]
	]
	
	carrots_collected = 0
	
	for round_idx in range(MAX_CARROWS):
		print("\n--- РАУНД ", round_idx + 1, " из ", MAX_CARROWS, " ---")
		
		var chosen_combo = combinations_2.pick_random()
		print("Выбрана комбинация: ", chosen_combo)
		
		await _run_tap_check_round(chosen_combo)
		
		print("▶️ Играем successRu.mp3")
		await play_voice_1("successRu.mp3")
		
		if ushastic.has_method("jump_ushastic"):
			ushastic.jump_ushastic()
		color_next_carrot()
		await get_tree().create_timer(1.0).timeout
		
		cards_container_h_box.modulate.a = 0.0
		await get_tree().create_timer(0.3).timeout
	
	await trigger_victory()


# ============================================================
# ⭐ ОДИН РАУНД ВИКТОРИНЫ
# ============================================================
func _run_tap_check_round(chosen_combo: Array):
	print(">>> _run_tap_check_round(", chosen_combo, ")")
	
	cards_container_h_box.modulate.a = 1.0
	show_cards(chosen_combo)
	
	# Озвучка по одной карточке
	for i in range(chosen_combo.size()):
		if i > 0:
			await get_tree().create_timer(0.2).timeout
		if chosen_combo[i] == "hedgehog":
			await play_voice("hedgehogRu.mp3")
		else:
			await play_voice("beeRu.mp3")
	
	await get_tree().create_timer(1.5).timeout
	print("Теперь протапай ритм по карточкам!")
	
	while true:
		_set_stump_locked(false)
		_start_stump_pulse()
		
		var correct = await _wait_for_card_sequence(chosen_combo)
		
		_set_stump_locked(true)
		_stop_stump_pulse()
		
		if correct:
			print("✅ Верно")
			return
		else:
			print("❌ Неверно — играем failRu.mp3")
			await play_voice_1("failRu.mp3")
			
			await get_tree().create_timer(0.5).timeout
			
			# Палец показывает правильный ритм — без скрытия между карточками
			for expected in chosen_combo:
				if expected == "hedgehog":
					finger.show_single_knock(false)
				else:
					finger.show_double_knock(false)
				await finger.finger_tween.finished
			
			finger.hide_hint()
			await get_tree().create_timer(0.3).timeout


# ============================================================
# ⭐ МОРКОВКИ И ПОБЕДА
# ============================================================
func color_next_carrot():
	print("🥕 color_next_carrot, собрано: ", carrots_collected)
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

func animate_carrot_pop(carrot_node: Control):
	# Явно восстанавливаем «родной» SFX, чтобы не играл залипший da/taka
	sfx_player.stream = _default_sfx_stream
	print("💥 animate_carrot_pop: играем SFX stream=", _stream_name(sfx_player))
	sfx_player.play()
	
	carrot_node.pivot_offset = carrot_node.size / 2
	var tween = create_tween()
	tween.tween_property(carrot_node, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(carrot_node, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func trigger_victory():
	print("\n🎉 === VICTORY ===")
	_set_stump_locked(true)
	confetti_particles.emitting = true
	if ushastic.has_method("jump_ushastic"):
		ushastic.jump_ushastic()
	victory_player.play()
	await victory_player.finished
	await get_tree().create_timer(1.5).timeout
	await play_voice_1("hoorayRu.mp3")
	await play_voice_1("freeRu.mp3")
	_set_stump_locked(false)
	print("Свободный режим!")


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
	while true:
		await stump_button.pressed
		_animate_knock()
		
		_is_double_tap = false
		stump_button.pressed.connect(_on_temp_second_tap)
		await get_tree().create_timer(0.6).timeout
		stump_button.pressed.disconnect(_on_temp_second_tap)
		
		_set_stump_locked(true)
		
		if _is_double_tap:
			print("  ❌ был двойной — просим один")
			await get_tree().create_timer(1.0).timeout
			finger.show_single_knock()
			await get_tree().create_timer(1.5).timeout
			_set_stump_locked(false)
			_start_stump_pulse()
		else:
			print("  ✅ одиночный — успех")
			finger.hide_hint()
			await get_tree().create_timer(1.0).timeout
			_play_sound("res://assets/sounds/lesson3/da.mp3")
			return

func _on_temp_second_tap():
	_is_double_tap = true
	_animate_knock()


# ============================================================
# ⭐ ЗНАКОМСТВО: ДВА УДАРА
# ============================================================
func _wait_for_double_knock():
	_first_tap_time = -1.0
	_double_tap_watchdog_active = false
	finger.hide_hint()
	
	while true:
		await stump_button.pressed
		_animate_knock()
		
		var current_time = Time.get_ticks_msec() / 1000.0
		
		if _first_tap_time == -1.0:
			_first_tap_time = current_time
			_double_tap_watchdog_active = true
			_double_tap_timeout(current_time)
		else:
			if current_time - _first_tap_time <= 0.6:
				print("  ✅ два быстрых удара — успех")
				_set_stump_locked(true)
				_first_tap_time = -1.0
				_double_tap_watchdog_active = false
				finger.hide_hint()
				await get_tree().create_timer(1.0).timeout
				_play_sound("res://assets/sounds/lesson3/taka.mp3")
				return
			else:
				_first_tap_time = current_time
				_double_tap_watchdog_active = true
				_double_tap_timeout(current_time)

func _double_tap_timeout(tap_time: float):
	await get_tree().create_timer(0.6).timeout
	if _double_tap_watchdog_active and _first_tap_time == tap_time:
		_double_tap_watchdog_active = false
		_first_tap_time = -1.0
		print("  ❌ слишком медленно — нужны два удара")
		_set_stump_locked(true)
		await get_tree().create_timer(1.0).timeout
		finger.show_double_knock()
		await get_tree().create_timer(1.5).timeout
		_set_stump_locked(false)
		_start_stump_pulse()


# ============================================================
# ⭐ ВСПОМОГАТЕЛЬНЫЕ
# ============================================================
func _animate_knock():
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
	print("    👆 тап #", _collected_taps.size())

# Собирает ВСЕ тапы до тишины, потом проверяет паттерн.
# Больше нет окна 0.6с после ёжика, которое «съедало» первый тап пчёлки.
func _wait_for_card_sequence(sequence: Array) -> bool:
	finger.hide_hint()
	
	# Сколько всего тапов должно быть
	var expected_count = 0
	for card in sequence:
		expected_count += 1 if card == "hedgehog" else 2
	
	# Начинаем сбор
	_collected_taps.clear()
	_collecting_taps = true
	if stump_button.pressed.is_connected(_on_tap_collector):
		stump_button.pressed.disconnect(_on_tap_collector)
	stump_button.pressed.connect(_on_tap_collector)
	print("  ⌛ Сбор тапов (ожидается ", expected_count, ")")
	
	var last_count = 0
	var last_tap_time = Time.get_ticks_msec() / 1000.0
	var start_time = last_tap_time
	
	while true:
		await get_tree().create_timer(0.1).timeout
		var now = Time.get_ticks_msec() / 1000.0
		var tap_count = _collected_taps.size()
		
		# Новый тап — сбрасываем «таймер тишины»
		if tap_count != last_count:
			last_count = tap_count
			last_tap_time = now
		
		var silent_for = now - last_tap_time
		
		# Закончили, когда:
		# - набрали нужное количество И 0.6с тишины (не будет лишних)
		# - набрали меньше нужного И 2.5с тишины (ребёнок явно закончил раньше)
		if tap_count >= expected_count and silent_for >= 0.6:
			break
		elif tap_count > 0 and tap_count < expected_count and silent_for >= 2.5:
			break
		
		# Защита от зависания
		if now - start_time > 30.0:
			break
	
	stump_button.pressed.disconnect(_on_tap_collector)
	_collecting_taps = false
	print("  📊 Собрано тапов: ", _collected_taps.size(), " (ожидалось ", expected_count, ")")
	
	return _check_tap_pattern(sequence, _collected_taps)

# Проверяет количество тапов и интервалы внутри каждой пчёлки
func _check_tap_pattern(sequence: Array, taps: Array) -> bool:
	var expected_count = 0
	for card in sequence:
		expected_count += 1 if card == "hedgehog" else 2
	
	# 1. Количество должно совпасть
	if taps.size() != expected_count:
		print("  ❌ Неверное количество тапов")
		return false
	
	# 2. Проверяем интервалы внутри bee
	var tap_idx = 0
	for i in range(sequence.size()):
		var card = sequence[i]
		if card == "hedgehog":
			# Ёжик = 1 удар, без ограничений по времени
			print("    карточка ", i + 1, " (hedgehog): тап #", tap_idx + 1)
			tap_idx += 1
		else:
			# Пчёлка = 2 удара, между ними <= 0.6с
			if tap_idx + 1 >= taps.size():
				return false
			var dt = taps[tap_idx + 1] - taps[tap_idx]
			print("    карточка ", i + 1, " (bee): тапы #", tap_idx + 1, "+", tap_idx + 2, " dt=", dt)
			if dt > 0.6:
				print("  ❌ Bee слишком медленно")
				return false
			tap_idx += 2
	
	return true

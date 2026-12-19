extends Control

# ============================================================
# УРОК 7: «Качели в лесу» (Ёжик и пчёлки)
# Карточки собираются в визуальном порядке HBox.
# Пчёлка: 1 карточка = 2 тика (2 пчелы по очереди).
# ============================================================

# ------------------------------------------------------------
# КОНСТАНТЫ
# ------------------------------------------------------------
const CARD_PULSE_DURATION := 0.4

const SOUND_DIR_LESSON7 := "res://assets/sounds/lesson7/"
const SOUND_DIR_LESSON1 := "res://assets/sounds/lesson1/"
const SOUND_DIR_LESSON3 := "res://assets/sounds/lesson3/"

const SFX_POOL_SIZE := 4
const FINGER_DOWN_TIME := 1.0

# Ёжик: раз в 2 секунды
const HEDGEHOG_TICKS := [1.0, 3.0]

# Пчёлка:
# BEE_TICKS — тики каждую 1 сек (пульсация пчелы + вспышка)
# BEE_SOUND_MARKS — taka.mp3 и метроном раз в 2 сек (1.0 и 3.0)
const BEE_TICKS := [1.0, 2.0, 3.0, 4.0]
const BEE_SOUND_MARKS := [1.0, 3.0]

# ------------------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ------------------------------------------------------------
@onready var start_button: Button = $MarginContainer/CustomButtom
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var swing_set: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/SwingSet
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer

@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox
@onready var finger: Control = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton/Finger

# Динамические массивы карточек (заполняются в визуальном порядке)
var hedgehog_cards: Array[Control] = []
var bee_cards: Array[Control] = []

# ------------------------------------------------------------
# ПЕРЕМЕННЫЕ ЛОГИКИ
# ------------------------------------------------------------
var _card_tweens: Dictionary = {}
var pulse_enabled: bool = false
var _finger_hint_enabled: bool = false

var _active_group: String = "hedgehog"
var _sfx_pool: Array[AudioStreamPlayer] = []

# Счётчик тиков пчёлки: 0 -> карточка 0 пчела 0, 1 -> карточка 0 пчела 1, ...
var _bee_tick_counter: int = 0


# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("--- Урок 7 загружен ---")

	_collect_cards()
	_init_sfx_pool()

	cards_container_v_box.hide()
	swing_set.hide()
	stump_button.hide()

	if finger and finger.has_method("hide_hint"):
		finger.hide_hint()

	if stump_button.has_method("set_locked"):
		stump_button.set_locked(true)

	swing_set.show_none()
	hide_all_cards()

	if not swing_set.is_connected("swing_tick", _on_swing_tick):
		swing_set.connect("swing_tick", _on_swing_tick)

	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)


# Собираем карточки в порядке их следования в HBox (визуальный порядок)
func _collect_cards() -> void:
	hedgehog_cards.clear()
	bee_cards.clear()

	for child in cards_container_h_box.get_children():
		var n := child.name.to_lower()
		if n.begins_with("hedgehog"):
			hedgehog_cards.append(child)
		elif n.begins_with("bee"):
			bee_cards.append(child)

	print("Карточки ёжиков (порядок HBox): ", hedgehog_cards.map(func(c): return c.name))
	print("Карточки пчёлок (порядок HBox): ", bee_cards.map(func(c): return c.name))


func _init_sfx_pool() -> void:
	_sfx_pool.clear()
	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "SfxPoolPlayer_%d" % i
		add_child(player)
		_sfx_pool.append(player)


func _get_free_sfx_player() -> AudioStreamPlayer:
	for player in _sfx_pool:
		if not player.playing:
			return player
	return _sfx_pool[0]


# ============================================================
# СИНХРОНИЗАЦИЯ ПАЛЬЦА С ТИКАМИ КАЧЕЛЕЙ
# ============================================================
func _run_finger_sync(times: int, tick_marks: Array) -> void:
	var cycle_length: float = 4.0
	var anim_player = swing_set.get_node_or_null("AnimationPlayer")
	if anim_player and anim_player.has_animation("swing"):
		cycle_length = anim_player.get_animation("swing").length

	var elapsed: float = 0.0

	for c in range(times):
		for mark in tick_marks:
			if not _finger_hint_enabled:
				return

			var start_time: float = c * cycle_length + float(mark) - FINGER_DOWN_TIME
			var wait_time: float = start_time - elapsed

			if wait_time > 0.0:
				await get_tree().create_timer(wait_time).timeout
				if not _finger_hint_enabled:
					return

			elapsed = max(elapsed, start_time)

			if finger and finger.has_method("show_single_knock"):
				finger.show_single_knock(false)


# ============================================================
# ЭТАП 1: СТАРТ И ЗНАКОМСТВО (ЁЖИК)
# ============================================================
func _on_start_button_pressed() -> void:
	print("--- Нажата кнопка Начать (урок 7) ---")
	start_button.hide()

	# 1. Приветствие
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

	# 9. 2 цикла с пульсацией карточек (1–4)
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

	# ⭐ Палец на 4 цикла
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
	await play_ushastik_voice("beeSwingRu.mp3")

	await swing_set.show_bee()
	_active_group = "bee"

	show_cards_group("bee")
	await get_tree().create_timer(0.5).timeout

	# ⭐ Сбрасываем счётчик тиков пчёлки и запускаем пульсацию
	_bee_tick_counter = 0
	pulse_enabled = true
	await swing_set.swing_set(2, BEE_TICKS, BEE_SOUND_MARKS)
	pulse_enabled = false


# ============================================================
# РЕАКЦИЯ НА ТИКИ КАЧЕЛЕЙ
# ============================================================
func _on_swing_tick(cycle_idx: int, mark_time: float) -> void:
	print("➡ _on_swing_tick: cycle_idx=", cycle_idx, " mark=", mark_time, " group=", _active_group)

	# Является ли тик моментом для звука (для пчёлки — 1.0 и 3.0)
	var is_sound_tick := false
	if _active_group == "bee":
		for sm in BEE_SOUND_MARKS:
			if is_equal_approx(float(sm), mark_time):
				is_sound_tick = true
				break

	if not pulse_enabled:
		if _active_group == "bee":
			if swing_set.has_method("flash_active_character"):
				swing_set.flash_active_character("bee")
			if is_sound_tick:
				play_taka_sound()
		return

	var cards: Array[Control] = hedgehog_cards if _active_group == "hedgehog" else bee_cards
	if cards.is_empty():
		return

	var card_idx: int = 0
	var beat_idx: int = 0

	if _active_group == "hedgehog":
		# Ёжик: 1 тик = 1 карточка
		var ticks: Array = HEDGEHOG_TICKS
		var sub_idx: int = -1
		for i in range(ticks.size()):
			if is_equal_approx(float(ticks[i]), mark_time):
				sub_idx = i
				break
		if sub_idx < 0:
			return
		card_idx = (cycle_idx * ticks.size() + sub_idx) % cards.size()
	else:
		# Пчёлка: счётчик гарантирует порядок
		card_idx = int(_bee_tick_counter / 2.0) % cards.size()
		beat_idx = _bee_tick_counter % 2
		_bee_tick_counter += 1

	if card_idx < 0 or card_idx >= cards.size():
		return

	var card := cards[card_idx]
	print("   пульсирует ", _active_group, " карточка #", card_idx + 1,
		" (пчела ", beat_idx + 1, "): ", card.name)

	if card and card.visible:
		if swing_set.has_method("flash_active_character"):
			swing_set.flash_active_character(_active_group)

		if _active_group == "hedgehog":
			play_da_sound()
			pulse_card(card)
		else:
			if is_sound_tick:
				play_taka_sound()
			pulse_bee_card(card, beat_idx)


# ============================================================
# ПУЛЬСАЦИЯ ПЧЁЛКИ В КАРТОЧКЕ (по очереди 1-я, 2-я)
# ============================================================
func pulse_bee_card(card: Control, beat_idx: int) -> void:
	var bee_nodes := _get_bee_nodes(card)
	var target: Control = card

	if bee_nodes.size() > 0:
		var clamped_idx := clampi(beat_idx, 0, bee_nodes.size() - 1)
		target = bee_nodes[clamped_idx]

	print("      целевой узел пчелы: ", target.name, " (всего узлов: ", bee_nodes.size(), ")")
	pulse_control(target, card)


# Возвращает список VBoxContainer внутри HBoxContainer карточки (две пчелы)
func _get_bee_nodes(card: Control) -> Array[Control]:
	var result: Array[Control] = []

	var hbox := card.find_child("HBoxContainer", true, false) as HBoxContainer
	if hbox:
		for child in hbox.get_children():
			if child is VBoxContainer:
				result.append(child)

	# Фолбэк: все VBoxContainer внутри карточки
	if result.is_empty():
		for node in card.find_children("VBoxContainer", "VBoxContainer", true, false):
			result.append(node)

	if result.is_empty():
		result.append(card)

	return result


# ============================================================
# ПУЛЬСАЦИЯ ЁЖИКА В КАРТОЧКЕ
# ============================================================
func pulse_card(card: Control) -> void:
	var inner := card.get_node_or_null("MarginContainer/VBoxContainer") as Control
	if not inner:
		inner = card.find_child("VBoxContainer", true, false) as Control
	pulse_control(inner if inner else card, card)


func pulse_control(control: Control, card: Control) -> void:
	card.z_index = 1

	var id := control.get_instance_id()
	if _card_tweens.has(id) and _card_tweens[id] and _card_tweens[id].is_valid():
		_card_tweens[id].kill()

	control.pivot_offset = control.size / 2.0

	var tween := create_tween()
	_card_tweens[id] = tween

	tween.tween_property(control, "scale", Vector2(1.2, 1.2), CARD_PULSE_DURATION * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", Vector2(1.0, 1.0), CARD_PULSE_DURATION * 0.5)\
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
		var n := child.name.to_lower()
		if group == "hedgehog":
			child.visible = n.begins_with("hedgehog")
		elif group == "bee":
			child.visible = n.begins_with("bee")

		if child is Control:
			_reset_card_visual(child)


func _reset_card_visual(card: Control) -> void:
	# Сброс через метод самой карточки (если есть)
	if card.has_method("reset_visual"):
		card.reset_visual()

	# Сброс всех VBoxContainer (для пчёлок — две пчелы)
	var bee_nodes := _get_bee_nodes(card)
	for node in bee_nodes:
		if node:
			var id := node.get_instance_id()
			if _card_tweens.has(id) and _card_tweens[id] and _card_tweens[id].is_valid():
				_card_tweens[id].kill()
			_card_tweens.erase(id)
			if node is Control:
				node.scale = Vector2.ONE

	# Сброс вложенного контейнера ёжика
	var inner := card.get_node_or_null("MarginContainer/VBoxContainer") as Control
	if inner:
		var id2 := inner.get_instance_id()
		if _card_tweens.has(id2) and _card_tweens[id2] and _card_tweens[id2].is_valid():
			_card_tweens[id2].kill()
		_card_tweens.erase(id2)
		inner.scale = Vector2.ONE

	card.scale = Vector2.ONE
	card.modulate = Color.WHITE
	card.z_index = 0


# ============================================================
# ЗВУКИ
# ============================================================
func play_sfx_from(dir_path: String, file_name: String) -> void:
	var path := dir_path + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	var player := _get_free_sfx_player()
	player.stream = load(path)
	player.play()


func play_character_sound(group: String) -> void:
	var file := "da.mp3" if group == "hedgehog" else "taka.mp3"
	play_sfx_from(SOUND_DIR_LESSON3, file)


func play_da_sound() -> void:
	play_character_sound("hedgehog")


func play_taka_sound() -> void:
	play_character_sound("bee")


func play_ushastik_voice(file_name: String) -> void:
	var path := SOUND_DIR_LESSON7 + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished


func play_ushastik_voice_1(file_name: String) -> void:
	var path := SOUND_DIR_LESSON1 + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished

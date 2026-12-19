extends Control

# ============================================================
# УРОК 7: «Качели в лесу» (Ёжик и пчёлки)
# Метроном у пчёлки теперь стучит так же, как у ёжика: [1.0, 3.0]
# ============================================================

# ------------------------------------------------------------
# КОНСТАНТЫ
# ------------------------------------------------------------
const CARD_PULSE_DURATION := 0.4

const SOUND_DIR_LESSON7 := "res://assets/sounds/lesson7/"
const SOUND_DIR_LESSON1 := "res://assets/sounds/lesson1/"
const SOUND_DIR_LESSON3 := "res://assets/sounds/lesson3/"

const SFX_POOL_SIZE := 4

# Время опускания пальца в show_single_knock (1.0 сек)
const FINGER_DOWN_TIME := 1.0

# Тики метронома/пульсации (одинаковые для ёжика и пчёлки)
const HEDGEHOG_TICKS := [1.0, 3.0]
const BEE_TICKS := [1.0, 3.0]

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

# 4 карточки ёжиков
@onready var hedgehog_cards: Array[Control] = [
	cards_container_h_box.get_node("Hedgehog_Card_Container"),
	cards_container_h_box.get_node("Hedgehog_Card_Container2"),
	cards_container_h_box.get_node("Hedgehog_Card_Container3"),
	cards_container_h_box.get_node("Hedgehog_Card_Container4"),
]

# 4 карточки пчёлок
@onready var bee_cards: Array[Control] = [
	cards_container_h_box.get_node("Bee_Card_Container"),
	cards_container_h_box.get_node("Bee_Card_Container2"),
	cards_container_h_box.get_node("Bee_Card_Container3"),
	cards_container_h_box.get_node("Bee_Card_Container4"),
]

# ------------------------------------------------------------
# ПЕРЕМЕННЫЕ ЛОГИКИ
# ------------------------------------------------------------
var _card_tweens: Dictionary = {}
var pulse_enabled: bool = false
var _finger_hint_enabled: bool = false

# Текущая группа: "hedgehog" или "bee"
var _active_group: String = "hedgehog"

var _sfx_pool: Array[AudioStreamPlayer] = []


# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("--- Урок 7 загружен ---")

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
# ЭТАП 1: СТАРТ И ЗНАКОМСТВО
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

	# ⭐ Переходный блок: ёжик остаётся на качелях,
	# 2 цикла (4 стука метронома) без пульсации карточек,
	# пенёк разблокируется и начинает пульсировать
	print("--- Переход: 4 стука метронома + пенёк начинает мигать ---")

	if stump_button.has_method("set_locked"):
		stump_button.set_locked(false)
	if stump_button.has_method("start_pulse"):
		stump_button.start_pulse()

	pulse_enabled = false
	await swing_set.swing_set(2, HEDGEHOG_TICKS)

	# ⭐ Включаем палец на 4 цикла (2 цикла шаг 12 + 2 цикла шаг 13)
	_finger_hint_enabled = true
	_run_finger_sync(4, HEDGEHOG_TICKS)

	# 12. 2 цикла с пульсацией (4 карточки) + палец стучит в ритм (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2, HEDGEHOG_TICKS)
	pulse_enabled = false

	# 13. Ещё 2 цикла с пульсацией (4 карточки) + палец стучит в ритм (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2, HEDGEHOG_TICKS)
	pulse_enabled = false

	# ⭐ После повторов выключаем и прячем палец
	_finger_hint_enabled = false
	if finger and finger.has_method("hide_hint"):
		finger.hide_hint()

	# 14. Реплика про пчёлку
	await play_ushastik_voice("beeSwingRu.mp3")

	# ⭐ Сажаем пчёлку на качели
	await swing_set.show_bee()
	_active_group = "bee"

	# ⭐ Меняем карточки ёжиков на карточки пчёлок (не скрываем, а заменяем)
	show_cards_group("bee")

	# ⭐ Просто качаем как метроном (как у ёжиков: тики [1.0, 3.0])
	pulse_enabled = false
	await swing_set.swing_set(2, BEE_TICKS)


# ============================================================
# РЕАКЦИЯ НА ТИКИ КАЧЕЛЕЙ
# ============================================================
func _on_swing_tick(cycle_idx: int, mark_time: float) -> void:
	print("➡ _on_swing_tick: cycle_idx=", cycle_idx, " mark=", mark_time, " group=", _active_group)

	if not pulse_enabled:
		return

	var cards: Array[Control] = hedgehog_cards if _active_group == "hedgehog" else bee_cards
	if cards.is_empty():
		return

	# Оба персонажа теперь имеют 2 тика на цикл: 1.0 -> 0, 3.0 -> 1
	var sub_idx := 0 if is_equal_approx(mark_time, 1.0) else 1
	var card_idx := (cycle_idx * 2 + sub_idx) % cards.size()

	if card_idx < 0 or card_idx >= cards.size():
		return

	var card := cards[card_idx]
	print("   пульсирует ", _active_group, " карточка #", card_idx + 1, ": ", card.name)

	if card and card.visible:
		if swing_set.has_method("flash_active_character"):
			swing_set.flash_active_character(_active_group)

		play_character_sound(_active_group)
		pulse_card(card)


# ============================================================
# ПУЛЬСАЦИЯ ПЕРСОНАЖА В КАРТОЧКЕ
# ============================================================
func pulse_card(card: Control) -> void:
	card.z_index = 1

	var inner := card.get_node_or_null("MarginContainer/VBoxContainer") as Control
	if not inner:
		inner = card.find_child("VBoxContainer", true, false) as Control
	if not inner:
		card.z_index = 0
		return

	var id := inner.get_instance_id()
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
		var n := child.name.to_lower()
		if group == "hedgehog":
			child.visible = n.begins_with("hedgehog")
		elif group == "bee":
			child.visible = n.begins_with("bee")

		if child is Control:
			_reset_card_visual(child)


func _reset_card_visual(card: Control) -> void:
	var inner := card.get_node_or_null("MarginContainer/VBoxContainer") as Control
	if not inner:
		inner = card.find_child("VBoxContainer", true, false) as Control

	if inner:
		var id := inner.get_instance_id()
		if _card_tweens.has(id) and _card_tweens[id] and _card_tweens[id].is_valid():
			_card_tweens[id].kill()
		_card_tweens.erase(id)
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

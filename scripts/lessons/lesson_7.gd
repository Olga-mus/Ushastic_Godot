extends Control

# ============================================================
# УРОК 7: «Качели в лесу» (Ёжик и пчёлки)
# ============================================================

# ------------------------------------------------------------
# КОНСТАНТЫ
# ------------------------------------------------------------
const CARD_PULSE_DURATION := 0.4

const SOUND_DIR_LESSON7 := "res://assets/sounds/lesson7/"
const SOUND_DIR_LESSON1 := "res://assets/sounds/lesson1/"
const SOUND_DIR_LESSON3 := "res://assets/sounds/lesson3/"
const SOUND_DIR_LESSON5 := "res://assets/sounds/lesson5/"

# Количество одновременно звучащих SFX-плееров
const SFX_POOL_SIZE := 4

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

# 4 карточки ёжиков по порядку (1–4)
@onready var hedgehog_cards: Array[Control] = [
	cards_container_h_box.get_node("Hedgehog_Card_Container"),
	cards_container_h_box.get_node("Hedgehog_Card_Container2"),
	cards_container_h_box.get_node("Hedgehog_Card_Container3"),
	cards_container_h_box.get_node("Hedgehog_Card_Container4"),
]

# ------------------------------------------------------------
# ПЕРЕМЕННЫЕ ЛОГИКИ
# ------------------------------------------------------------
var _card_tweens: Dictionary = {}
var pulse_enabled: bool = false

# Пул коротких звуков (da, knock и т.д.), чтобы они не прерывали друг друга
var _sfx_pool: Array[AudioStreamPlayer] = []


# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("--- Урок 7 загружен ---")

	# Создаём пул независимых плееров для коротких звуков
	_init_sfx_pool()

	# Прячем всё лишнее до нажатия «Начать»
	cards_container_v_box.hide()
	swing_set.hide()
	stump_button.hide()

	# На качелях никого нет, фон белый, все карточки скрыты
	swing_set.show_none()
	hide_all_cards()

	# Подключаем сигнал тика качелей
	if not swing_set.is_connected("swing_tick", _on_swing_tick):
		swing_set.connect("swing_tick", _on_swing_tick)

	# Подключаем кнопку «Начать»
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)

	# Подключаем кнопку пенька
	if not stump_button.pressed.is_connected(_on_stump_button_pressed):
		stump_button.pressed.connect(_on_stump_button_pressed)


# Создаёт несколько AudioStreamPlayer для полифонических SFX
func _init_sfx_pool() -> void:
	_sfx_pool.clear()
	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "SfxPoolPlayer_%d" % i
		add_child(player)
		_sfx_pool.append(player)


# Берёт свободный плеер из пула (или первый занятый, если все заняты)
func _get_free_sfx_player() -> AudioStreamPlayer:
	for player in _sfx_pool:
		if not player.playing:
			return player
	return _sfx_pool[0]


# ============================================================
# ОБРАБОТКА КЛИКА ПО ПЕНЬКУ
# ============================================================
func _on_stump_button_pressed() -> void:
	print("--- Клик по пеньку ---")
	play_knock_sound()


# ============================================================
# ЭТАП 1: СТАРТ И ЗНАКОМСТВО
# ============================================================
func _on_start_button_pressed() -> void:
	print("--- Нажата кнопка Начать (урок 7) ---")
	start_button.hide()

	# 1. Приветствие Ушастика
	await play_ushastik_voice("greetingRu.mp3")

	# 2. Плавно показываем Ушастика, качели, пенёк и контейнер карточек
	show_elements_smoothly()

	# 3. Сбрасываем качели
	swing_set.show_none()
	swing_set.reset_swing()

	# 4. Реплика про качели + качание пустых качелей (2 цикла)
	await play_ushastik_voice("watchSwingRu.mp3")
	pulse_enabled = false
	await swing_set.swing_set(2)

	# 5. Реплика про ёжика
	await play_ushastik_voice("hedgehogSwingRu.mp3")

	# 6. Сажаем ёжика на качели
	await swing_set.show_hedgehog()

	# 7. Показываем 4 карточки ёжиков
	show_cards_group("hedgehog")
	await get_tree().create_timer(0.5).timeout

	# 8. 2 цикла простого качания
	pulse_enabled = false
	await swing_set.swing_set(2)

	# 9. 2 цикла с пульсацией (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2)
	pulse_enabled = false

	# 10. Повтор 2 цикла с пульсацией (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2)
	pulse_enabled = false

	# 11. Реплика «Повторяй за мной»
	await play_ushastik_voice("repeatSwingRu.mp3")

	# 12. Ещё 2 цикла с пульсацией (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2)
	pulse_enabled = false

	# 13. И ещё 2 цикла с пульсацией (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2)
	pulse_enabled = false


# ============================================================
# РЕАКЦИЯ НА ТИКИ КАЧЕЛЕЙ
# ============================================================
func _on_swing_tick(cycle_idx: int, mark_time: float) -> void:
	print("➡ _on_swing_tick: cycle_idx=", cycle_idx, " mark=", mark_time)

	if not pulse_enabled:
		return

	var sub_idx := 0 if is_equal_approx(mark_time, 1.0) else 1
	var card_idx := cycle_idx * 2 + sub_idx

	if card_idx < 0 or card_idx >= hedgehog_cards.size():
		return

	var card := hedgehog_cards[card_idx]
	print("   пульсирует карточка #", card_idx + 1, ": ", card.name)

	if card and card.visible:
		if swing_set.has_method("flash_active_character"):
			swing_set.flash_active_character("hedgehog")

		play_da_sound()
		pulse_card(card)


# ============================================================
# ПУЛЬСАЦИЯ ЁЖИКА В КАРТОЧКЕ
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
# ПОЯВЛЕНИЕ ЭЛЕМЕНТОВ И УПРАВЛЕНИЕ КАРТОЧКАМИ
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
# Универсальный запуск короткого SFX без обрыва других звуков
func play_sfx_from(dir_path: String, file_name: String) -> void:
	var path := dir_path + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	var player := _get_free_sfx_player()
	player.stream = load(path)
	player.play()


# Звук «да» (da.mp3 из lesson3)
func play_da_sound() -> void:
	play_sfx_from(SOUND_DIR_LESSON3, "da.mp3")


# Звук стука по пеньку (knock.mp3 из lesson5)
func play_knock_sound() -> void:
	play_sfx_from(SOUND_DIR_LESSON5, "knock.mp3")


# Реплики Ушастика из папки lesson7
func play_ushastik_voice(file_name: String) -> void:
	var path := SOUND_DIR_LESSON7 + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished


# Общие реплики из папки lesson1
func play_ushastik_voice_1(file_name: String) -> void:
	var path := SOUND_DIR_LESSON1 + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished

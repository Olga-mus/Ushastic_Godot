extends Control

# ============================================================
# УРОК 7: «Качели в лесу» (Ёжик и пчёлки)
# Логика:
# 1. Приветствие Ушастика.
# 2. Плавное появление Ушастика, пустых качелей, пенька и контейнера карточек.
# 3. Качели качаются пустыми (2 цикла).
# 4. Реплика про ёжика → на сиденье появляется ёжик → показываются 4 карточки ёжиков.
# 5. Качели качаются 2 цикла просто так (без карточек и звука).
# 6. 2 цикла с пульсацией карточек: на 1 и 3 сек каждого цикла
#    - вспыхивает белый фон сиденья качелей;
#    - пульсирует ёжик внутри очередной карточки (1, 2, 3, 4);
#    - звучит da.mp3.
# 7. Повтор: ещё 2 цикла с пульсацией карточек и da (1–4).
# ============================================================

# ------------------------------------------------------------
# КОНСТАНТЫ
# ------------------------------------------------------------
# Полная длительность пульсации ёжика (половина — увеличение, половина — возврат)
const CARD_PULSE_DURATION := 0.4

# ------------------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ------------------------------------------------------------
@onready var start_button: Button = $MarginContainer/CustomButtom
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var swing_set: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/SwingSet
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer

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
# Хранилище активных Tween-анимаций пульсации по id внутреннего узла
var _card_tweens: Dictionary = {}

# Включает/выключает реакцию на тики качелей:
# при false качели просто качаются, карточки не пульсируют и da не звучит
var pulse_enabled: bool = false


# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("--- Урок 7 загружен ---")

	# Прячем всё лишнее до нажатия «Начать»
	cards_container_v_box.hide()
	swing_set.hide()
	stump_button.hide()

	# На качелях никого нет, фон белый, все карточки скрыты
	swing_set.show_none()
	hide_all_cards()

	# Подключаем сигнал тика качелей (через строковое имя —
	# работает надёжно, даже когда переменная типизирована как Node2D)
	if not swing_set.is_connected("swing_tick", _on_swing_tick):
		swing_set.connect("swing_tick", _on_swing_tick)

	# Подключаем кнопку «Начать» с защитой от двойного подключения
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)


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

	# 3. Сбрасываем качели: на сиденье пусто, угол 0
	swing_set.show_none()
	swing_set.reset_swing()

	# 4. Реплика про качели + показ качания пустых качелей (2 цикла)
	await play_ushastik_voice("watchSwingRu.mp3")
	pulse_enabled = false
	await swing_set.swing_set(2)

	# 5. Реплика про ёжика
	await play_ushastik_voice("hedgehogSwingRu.mp3")

	# 6. Сажаем ёжика на качели (фон при этом остаётся белым)
	await swing_set.show_hedgehog()

	# 7. Показываем 4 карточки ёжиков
	show_cards_group("hedgehog")
	await get_tree().create_timer(0.5).timeout

	# 8. Сначала 2 цикла просто качаем качели — без мигания карточек и da
	pulse_enabled = false
	await swing_set.swing_set(2)

	# 9. Затем 2 цикла с пульсацией:
	# на 1 и 3 сек каждого цикла: вспышка фона сиденья, da.mp3, пульс ёжика в карточке (1–4)
	pulse_enabled = true
	await swing_set.swing_set(2)
	pulse_enabled = false

	# 10. Повтор: ещё 2 цикла с пульсацией (4 тика = 4 карточки)
	pulse_enabled = true
	await swing_set.swing_set(2)
	pulse_enabled = false

	# --- ДАЛЬШЕ ЛОГИКА УРОКА ---
	# Когда дойдём до пчёлок, будет примерно так:
	# await play_ushastik_voice("beeSwingRu.mp3")
	# await swing_set.show_bee()
	# show_cards_group("bee")
	# pulse_enabled = true
	# await swing_set.swing_set(4, [1.0, 2.0, 3.0, 4.0])
	# pulse_enabled = false


# ============================================================
# РЕАКЦИЯ НА ТИКИ КАЧЕЛЕЙ (1 и 3 секунда каждого цикла)
# ============================================================
func _on_swing_tick(cycle_idx: int, mark_time: float) -> void:
	print("➡ _on_swing_tick: cycle_idx=", cycle_idx, " mark=", mark_time)

	# Если пульсация выключена (например, на этапе простого качания) — выходим
	if not pulse_enabled:
		return

	# Определяем номер тика внутри повтора:
	# 1.0 сек -> первый (0), 3.0 сек -> второй (1)
	var sub_idx := 0 if is_equal_approx(mark_time, 1.0) else 1

	# Общий номер карточки за серию циклов: 0, 1, 2, 3
	var card_idx := cycle_idx * 2 + sub_idx

	if card_idx < 0 or card_idx >= hedgehog_cards.size():
		return

	var card := hedgehog_cards[card_idx]
	print("   пульсирует карточка #", card_idx + 1, ": ", card.name)

	if card and card.visible:
		# Короткая вспышка белого фона сиденья качелей
		if swing_set.has_method("flash_active_character"):
			swing_set.flash_active_character("hedgehog")

		# Звук «да» на каждую подсвеченную карточку
		play_da_sound()

		# Пульсация ёжика внутри карточки
		pulse_card(card)


# ============================================================
# ПУЛЬСАЦИЯ ЁЖИКА В КАРТОЧКЕ (как в hedgehogCard.gd)
# ============================================================
func pulse_card(card: Control) -> void:
	# Поднимаем карточку поверх соседних на время пульсации
	card.z_index = 1

	# Ищем внутренний контейнер с ёжиком (MarginContainer/VBoxContainer)
	var inner := card.get_node_or_null("MarginContainer/VBoxContainer") as Control
	if not inner:
		inner = card.find_child("VBoxContainer", true, false) as Control
	if not inner:
		card.z_index = 0
		return

	# Если у этого контейнера уже идёт твин — останавливаем старый
	var id := inner.get_instance_id()
	if _card_tweens.has(id) and _card_tweens[id] and _card_tweens[id].is_valid():
		_card_tweens[id].kill()

	# Точка масштабирования — центр внутреннего контейнера с ёжиком
	inner.pivot_offset = inner.size / 2.0

	var tween := create_tween()
	_card_tweens[id] = tween

	# Плавное увеличение до 1.2 и возврат к 1.0 (как в animate_hedgehog)
	tween.tween_property(inner, "scale", Vector2(1.2, 1.2), CARD_PULSE_DURATION * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(inner, "scale", Vector2(1.0, 1.0), CARD_PULSE_DURATION * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# После завершения возвращаем z_index и чистим словарь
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


# Скрыть все карточки в ряду
func hide_all_cards() -> void:
	cards_container_h_box.modulate.a = 0.0
	for child in cards_container_h_box.get_children():
		child.hide()


# Показать карточки только одной группы: "hedgehog" или "bee"
func show_cards_group(group: String) -> void:
	cards_container_h_box.modulate.a = 1.0

	for child in cards_container_h_box.get_children():
		var n := child.name.to_lower()
		if group == "hedgehog":
			child.visible = n.begins_with("hedgehog")
		elif group == "bee":
			child.visible = n.begins_with("bee")

		# Сбрасываем возможные остатки пульсации
		if child is Control:
			_reset_card_visual(child)


# Сброс визуального состояния карточки и её внутреннего ёжика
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
# Звук «да» на каждую подсвеченную карточку (из папки lesson3)
func play_da_sound() -> void:
	var path: String = "res://assets/sounds/lesson3/da.mp3"
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	sfx_player.stream = load(path)
	sfx_player.play()


# Реплики Ушастика из папки lesson7
func play_ushastik_voice(file_name: String) -> void:
	var path: String = "res://assets/sounds/lesson7/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished


# Общие реплики успеха/провала/победы из папки lesson1
func play_ushastik_voice_1(file_name: String) -> void:
	var path: String = "res://assets/sounds/lesson1/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished

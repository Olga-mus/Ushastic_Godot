extends Control

@onready var start_button: Button = $MarginContainer/CustomButtom
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var swing_set: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/SwingSet
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox


func _ready() -> void:
	# Прячем всё лишнее до нажатия «Начать»
	cards_container_v_box.hide()
	swing_set.hide()
	stump_button.hide()

	# На качелях никого нет, все карточки скрыты
	swing_set.show_none()
	hide_all_cards()

	# Подключаем кнопку (с защитой от двойного подключения)
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)


func _on_start_button_pressed() -> void:
	print("--- Нажата кнопка Начать (урок 7) ---")
	start_button.hide()

	# 1. Реплика приветствия из 7 урока
	await play_ushastik_voice("greetingRu.mp3")

	# 2. Показываем Ушастика, качели и пенёк
	show_elements_smoothly()

	# 3. Качели пустые, угол сброшен
	swing_set.show_none()
	swing_set.reset_swing()

	# 4. Реплика про качели + анимация качелей (2 раза)
	await play_ushastik_voice("watchSwingRu.mp3")
	await swing_set.swing_set(2)

	# 5. Реплика: на качелях ёжик
	await play_ushastik_voice("hedgehogSwingRu.mp3")

	# Показываем ёжика на качелях и карточки ёжиков
	await swing_set.show_hedgehog()
	show_cards_group("hedgehog")

	# --- ДАЛЬШЕ ЛОГИКА УРОКА ---
	# Когда дойдёшь до пчёлки, будет так:
	# await play_ushastik_voice("beeSwingRu.mp3")
	# await swing_set.show_bee()
	# show_cards_group("bee")


# Плавное появление Ушастика, качелей и пенька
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


# --- КАРТОЧКИ ---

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


# --- ЗВУК ---

func play_ushastik_voice(file_name: String) -> void:
	var path: String = "res://assets/sounds/lesson7/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished


func play_ushastik_voice_1(file_name: String) -> void:
	var path: String = "res://assets/sounds/lesson1/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished

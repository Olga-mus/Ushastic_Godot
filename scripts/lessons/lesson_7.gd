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

	# Подключаем кнопку (с защитой от двойного подключения)
	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)


func _on_start_button_pressed() -> void:
	print("--- Нажата кнопка Начать (урок 7) ---")
	start_button.hide()
	# Реплика приветствия из 7 урока
	await play_ushastik_voice("greetingRu.mp3")

	# Показываем Ушастика, качели и пенёк
	show_elements_smoothly()

	swing_set.get_node("SwingPivot/Board/Panel/MarginContainer").hide()
	swing_set.get_node("SwingPivot").rotation = 0.0
# 4. Реплика про качели
	await play_ushastik_voice("watchSwingRu.mp3")
	#анимация качелей
	await swing_set.swing_set(2)
	# Реплика На качелях ежик
	await play_ushastik_voice("hedgehogSwingRu.mp3")
	# показываем карточки с ежиками
	cards_container_h_box.modulate.a = 1.0
	#swing_set.get_node("SwingPivot/Board/Panel/MarginContainer").show()


	# --- ДАЛЬШЕ ЛОГИКА УРОКА ---
	# Например, запуск качания качелей, знакомство с ёжиком/пчёлками и т.д.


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

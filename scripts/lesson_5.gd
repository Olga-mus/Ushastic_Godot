extends Control

@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var start_buttom: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var persons_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer

func _ready() -> void:
	# Прячем игровые элементы при старте
	cards_container_v_box.hide()
	stump_button.hide()
	
	# ⭐ Подключаем нажатие на кнопку START
	start_buttom.pressed.connect(_on_start_button_pressed)

# ⭐ ФУНКЦИЯ: Срабатывает при нажатии на START
func _on_start_button_pressed():
	# 1. Сразу прячем кнопку
	start_buttom.hide()
	
	# 3. Включаем реплику Ушастика и ждем, пока он договорит
	await play_voice("greetingRu.mp3")
	
	# ⭐ 2. Плавно уменьшаем Ушастика до 0.3
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.3, 0.3), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# 4. Показываем карточки и пенек
	# (Так ребенок не будет отвлекаться на них, пока слушает Ушастика)
	cards_container_v_box.show()
	stump_button.show()
		

# Воспроизводит голос Ушастика и ждет окончания
func play_voice(file_name: String):
	var path = "res://assets/sounds/lesson5/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)
	
# Воспроизводит голос Ушастика из 1 урока
func play_voice_1(file_name: String):
	var path = "res://assets/sounds/lesson1/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)

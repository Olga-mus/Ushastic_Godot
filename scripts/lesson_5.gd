extends Control

@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var start_buttom: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var persons_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox

# ⭐ ССЫЛКИ НА СЦЕНЫ КАРТОЧЕК
const HEDGEHOG_SCENE = preload("res://scenes/hedgehogCard.tscn")
const BEE_SCENE = preload("res://scenes/bee_card.tscn")

func _ready() -> void:
	# Прячем игровые элементы при старте
	cards_container_v_box.hide()
	stump_button.hide()
	
	# ⭐ ОЧИЩАЕМ КОНТЕЙНЕР ОТ КАРТОЧЕК (на всякий случай)
	for card in cards_container_h_box.get_children():
		card.queue_free()
	
	# Подключаем нажатие на кнопку START
	start_buttom.pressed.connect(_on_start_button_pressed)

func _on_start_button_pressed():
	start_buttom.hide()
	
	# 1. Приветствие
	await play_voice("greetingRu.mp3")
	await pause_between_replica() # ⭐ ПАУЗА 1 СЕК
	
	# 2. Плавно уменьшаем Ушастика до 0.3
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.3, 0.3), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		
	# Делаем контейнер с карточками прозрачным (место сохраняется)
	cards_container_v_box.show()
	cards_container_v_box.modulate.a = 0.0
	
	# 3. Показываем ТОЛЬКО пенек
	stump_button.show()
	await pause_between_replica() # ⭐ ПАУЗА 1 СЕК
	
	# 4. Реплика: "Смотри на пенек"
	await play_voice("watchStumpRu.mp3")
	await pause_between_replica() # ⭐ ПАУЗА 1 СЕК
	
	# 5. Реплика: "Один удар"
	await play_voice("oneKnockRu.mp3")
	# (Здесь можно добавить паузу, если дальше будет какое-то действие)
	# await pause_between_replica() 

# ⭐ НОВАЯ ФУНКЦИЯ: Пауза между репликами
func pause_between_replica():
	await get_tree().create_timer(1.0).timeout

# ⭐ ФУНКЦИЯ: Создает и показывает карточки по массиву
func show_cards(sequence: Array):
	# 1. Очищаем старые карточки (если они были)
	for card in cards_container_h_box.get_children():
		card.queue_free()
		
	# 2. Создаем новые карточки
	for card_type in sequence:
		var new_card
		if card_type == "hedgehog":
			new_card = HEDGEHOG_SCENE.instantiate()
		elif card_type == "bee":
			new_card = BEE_SCENE.instantiate()
			
		if new_card:
			cards_container_h_box.add_child(new_card)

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

extends Control

@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var start_buttom: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var persons_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer

# ⭐ ССЫЛКИ НА СЦЕНЫ КАРТОЧЕК
const HEDGEHOG_SCENE = preload("res://scenes/hedgehogCard.tscn")
const BEE_SCENE = preload("res://scenes/bee_card.tscn")

func _ready() -> void:
	cards_container_v_box.hide()
	stump_button.hide()
	
	for card in cards_container_h_box.get_children():
		card.queue_free()
	
	start_buttom.pressed.connect(_on_start_button_pressed)

func _on_start_button_pressed():
	start_buttom.hide()
	
	# 1. Приветствие
	await play_voice("greetingRu.mp3")
	await pause_between_replica()
	
	# 2. Уменьшаем Ушастика
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.3, 0.3), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		
	cards_container_v_box.show()
	cards_container_v_box.modulate.a = 0.0
	
	stump_button.show()
	await pause_between_replica()
	
	# 3. Смотри на пенек
	await play_voice("watchStumpRu.mp3")
	await pause_between_replica()
	
	# 4. Один удар
	await play_voice("oneKnockRu.mp3")
	
	# ⭐ 5. ЖДЕМ ОДИН УДАР
	print("Ждем нажатия на пенек для Ежика...")
	var pulse_tween = create_tween().set_loops(3)
	pulse_tween.tween_property(stump_button, "scale", Vector2(1.1, 1.1), 0.4)
	pulse_tween.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.4)
	
	await stump_button.pressed 
	pulse_tween.kill()
	stump_button.scale = Vector2(1.0, 1.0)
	
	# Анимация и звук для первого удара
	_animate_knock()
	_play_sound("res://assets/sounds/lesson3/da.mp3")
	
	# Показываем карточку Ежика
	cards_container_v_box.modulate.a = 1.0 
	show_cards(["hedgehog"]) 
	await get_tree().create_timer(1.5).timeout
	
	# ⭐ 6. РЕПЛИКА: ДВА УДАРА
	await play_voice("twoKnockRu.mp3")
	print("Ждем два быстрых удара по пеньку для Пчелок...")
	
	# Запускаем пульсацию снова
	var pulse_tween_2 = create_tween().set_loops(3)
	pulse_tween_2.tween_property(stump_button, "scale", Vector2(1.1, 1.1), 0.4)
	pulse_tween_2.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.4)
	
	# ⭐ ЖДЕМ ДВА БЫСТРЫХ УДАРА
	await _wait_for_double_knock()
	pulse_tween_2.kill()
	stump_button.scale = Vector2(1.0, 1.0)
	
	# ⭐ 7. ПОКАЗЫВАЕМ КАРТОЧКУ ПЧЕЛКИ
	show_cards(["bee"]) 
	await get_tree().create_timer(2.0).timeout

# ⭐ НОВАЯ ФУНКЦИЯ: Ждет два быстрых удара (в течение 0.6 сек)
# ⭐ НОВАЯ ФУНКЦИЯ: Ждет два быстрых удара (в течение 0.6 сек)
func _wait_for_double_knock():
	var first_tap_time = -1.0
	
	while true:
		# Ждем нажатия
		await stump_button.pressed
		
		# Анимация удара (визуальный отклик на пеньке есть всегда)
		_animate_knock()
		
		var current_time = Time.get_ticks_msec() / 1000.0
		
		if first_tap_time == -1.0:
			# Это первый удар
			first_tap_time = current_time
			# ⭐ УБРАЛИ ЗВУК da.mp3 ОТСЮДА, чтобы он не накладывался
			
		else:
			# Проверяем, успел ли ребенок стукнуть второй раз
			if current_time - first_tap_time <= 0.6: 
				# УСПЕХ! Два быстрых удара. Играем ТОЛЬКО "Така"
				_play_sound("res://assets/sounds/lesson3/taka.mp3") 
				return 
			else:
				# Если ребенок стукнул слишком поздно, считаем это новым первым ударом.
				first_tap_time = current_time
				# (Здесь мы тоже не играем da, чтобы не сбивать ритм)

# ⭐ Вспомогательная функция для анимации пенька
func _animate_knock():
	var squash = create_tween()
	squash.tween_property(stump_button, "scale", Vector2(1.2, 0.8), 0.1)
	squash.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.2)

# ⭐ Вспомогательная функция для звука
func _play_sound(path: String):
	if ResourceLoader.exists(path):
		sfx_player.stream = load(path)
		sfx_player.play()

# ⭐ ФУНКЦИЯ: Пауза между репликами
func pause_between_replica():
	await get_tree().create_timer(1.0).timeout

# ⭐ ФУНКЦИЯ: Создает и показывает карточки по массиву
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

extends Control

@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var start_buttom: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var persons_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer
@onready var finger: Control = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton/Finger

# ⭐ ССЫЛКИ НА СЦЕНЫ КАРТОЧЕК
const HEDGEHOG_SCENE = preload("res://scenes/hedgehogCard.tscn")
const BEE_SCENE = preload("res://scenes/bee_card.tscn")

var _is_double_tap: bool = false
var _first_tap_time: float = -1.0
var _double_tap_watchdog_active: bool = false

func _ready() -> void:
	cards_container_v_box.hide()
	stump_button.hide()
	
	for card in cards_container_h_box.get_children():
		card.queue_free()
	
	start_buttom.pressed.connect(_on_start_button_pressed)

func _on_start_button_pressed():
	start_buttom.hide()
	
	# 1. Приветствие (пенек заблокирован)
	await play_voice("greetingRu.mp3")
	await pause_between_replica()
	
	# 2. Уменьшаем Ушастика и показываем пенек (но он всё еще заблокирован)
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.3, 0.3), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		
	cards_container_v_box.show()
	cards_container_v_box.modulate.a = 0.0
	
	stump_button.show()
	_set_stump_locked(true) # ⭐ Блокируем перед репликами
	await pause_between_replica()
	
	# 3. Смотри на пенек
	await play_voice("watchStumpRu.mp3")
	await pause_between_replica()
	
	# 4. Один удар
	await play_voice("oneKnockRu.mp3")
	
	# ⭐ 5. ЖДЕМ ОДИН МЕДЛЕННЫЙ УДАР
	print("Ждем ОДИН медленный удар по пеньку для Ежика...")
	
	# Начинаем пульсацию (она сработает, когда пенек разблокируется)
	var pulse_tween = create_tween().set_loops(3)
	pulse_tween.tween_property(stump_button, "scale", Vector2(1.1, 1.1), 0.4)
	pulse_tween.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.4)
	
	_set_stump_locked(false) # ⭐ РАЗБЛОКИРУЕМ ПЕРЕД УДАРОМ
	await _wait_for_single_knock()
	
	pulse_tween.kill()
	stump_button.scale = Vector2(1.0, 1.0)
	
	# Показываем карточку (пенек блокируется внутри функции)
	cards_container_v_box.modulate.a = 1.0 
	show_cards(["hedgehog"]) 
	await get_tree().create_timer(1.5).timeout
	
	# ⭐ 6. РЕПЛИКА: ДВА УДАРА
	await play_voice("twoKnockRu.mp3")
	print("Ждем два быстрых удара по пеньку для Пчелок...")
	
	var pulse_tween_2 = create_tween().set_loops(3)
	pulse_tween_2.tween_property(stump_button, "scale", Vector2(1.1, 1.1), 0.4)
	pulse_tween_2.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.4)
	
	# ⭐ 7. ЖДЕМ ДВА БЫСТРЫХ УДАРА
	_set_stump_locked(false) # ⭐ РАЗБЛОКИРУЕМ ПЕРЕД УДАРОМ
	await _wait_for_double_knock()
	
	pulse_tween_2.kill()
	stump_button.scale = Vector2(1.0, 1.0)
	
	# ⭐ 8. ПОКАЗЫВАЕМ КАРТОЧКУ ПЧЕЛКИ
	show_cards(["bee"]) 
	await get_tree().create_timer(2.0).timeout

# ============================================================
# ⭐ ЛОГИКА ПЕНЬКА
# ============================================================

# ⭐ ФУНКЦИЯ: Блокирует или разблокирует пенек
func _set_stump_locked(is_locked: bool):
	stump_button.disabled = is_locked
	if is_locked:
		stump_button.modulate = Color(0.5, 0.5, 0.5, 1.0) # Серый цвет
	else:
		stump_button.modulate = Color(1, 1, 1, 1)       # Обычный цвет

# ⭐ ФУНКЦИЯ: Ждет ОДИН удар
# ⭐ ФУНКЦИЯ: Ждет ОДИН удар
func _wait_for_single_knock():
	while true:
		await stump_button.pressed
		_animate_knock()
		
		_is_double_tap = false
		stump_button.pressed.connect(_on_temp_second_tap)
		
		# Ждем 0.6 сек, чтобы понять, будет ли второй удар
		await get_tree().create_timer(0.6).timeout
		
		stump_button.pressed.disconnect(_on_temp_second_tap)
		
		# ⭐ ТЕПЕРЬ БЛОКИРУЕМ ЗДЕСЬ (после того как проверили на двойной клик)
		_set_stump_locked(true) 
		
		if _is_double_tap:
			print("Ой, слишком быстро! Нам нужен один удар.")
			await get_tree().create_timer(1.0).timeout
			finger.show_single_knock() 
			await get_tree().create_timer(1.5).timeout 
			_set_stump_locked(false) # Разблокируем для новой попытки
		else:
			finger.hide_hint()
			await get_tree().create_timer(1.0).timeout
			_play_sound("res://assets/sounds/lesson3/da.mp3")
			return
			

# ⭐ ФУНКЦИЯ: Ждет ДВА быстрых удара
func _wait_for_double_knock():
	_first_tap_time = -1.0
	_double_tap_watchdog_active = false
	finger.hide_hint()
	
	while true:
		await stump_button.pressed
		_animate_knock()
		
		var current_time = Time.get_ticks_msec() / 1000.0
		
		if _first_tap_time == -1.0:
			# Это первый удар. НЕ БЛОКИРУЕМ, ждем второй!
			_first_tap_time = current_time
			_double_tap_watchdog_active = true
			_double_tap_timeout(current_time) 
		else:
			# Это второй удар
			if current_time - _first_tap_time <= 0.6: 
				# ✅ УСПЕХ! Два удара были быстрыми
				_set_stump_locked(true) # ⭐ Блокируем после успеха
				_first_tap_time = -1.0
				_double_tap_watchdog_active = false
				finger.hide_hint()
				
				await get_tree().create_timer(1.0).timeout
				_play_sound("res://assets/sounds/lesson3/taka.mp3") 
				return 
			else:
				# Ребенок стукнул слишком поздно. Считаем это новым первым ударом
				_first_tap_time = current_time
				_double_tap_watchdog_active = true
				_double_tap_timeout(current_time)

# ⭐ Таймер, который проверяет, не забыл ли ребенок стукнуть второй раз
func _double_tap_timeout(tap_time: float):
	await get_tree().create_timer(0.6).timeout
	
	if _double_tap_watchdog_active and _first_tap_time == tap_time:
		_double_tap_watchdog_active = false
		_first_tap_time = -1.0 
		print("Слишком медленно! Нужно два удара.")
		
		_set_stump_locked(true) # ⭐ Блокируем на время подсказки
		await get_tree().create_timer(1.0).timeout
		finger.show_double_knock()
		await get_tree().create_timer(1.5).timeout
		_set_stump_locked(false) # ⭐ Разблокируем для новой попытки

# ============================================================
# ⭐ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
# ============================================================

# ⭐ Вспомогательная функция для фиксации второго нажатия
func _on_temp_second_tap():
	_is_double_tap = true
	_animate_knock() # ⭐ Добавили анимацию, чтобы ребенок видел, что второй клик засчитан

func _animate_knock():
	var squash = create_tween()
	squash.tween_property(stump_button, "scale", Vector2(1.2, 0.8), 0.1)
	squash.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.2)

func _play_sound(path: String):
	if ResourceLoader.exists(path):
		sfx_player.stream = load(path)
		sfx_player.play()
	else:
		print("⚠️ Звук не найден: ", path)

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
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)
	
func play_voice_1(file_name: String):
	var path = "res://assets/sounds/lesson1/" + file_name
	if ResourceLoader.exists(path):
		voice_player.stream = load(path)
		voice_player.play()
		await voice_player.finished
	else:
		print("⚠️ ВНИМАНИЕ: Звук не найден: ", path)

extends Control

@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var start_buttom: Button = $MarginContainer/CustomButtom
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var persons_container: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/StumpButton
@onready var finger: Control = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/StumpButton/Finger
@onready var spacer: Control = $MarginContainer/VBoxContainer/PersonsContainer/Spacer

# ⭐ ССЫЛКИ НА СЦЕНЫ КАРТОЧЕК
const HEDGEHOG_SCENE = preload("res://scenes/hedgehogCard.tscn")
const BEE_SCENE = preload("res://scenes/bee_card.tscn")

var _is_double_tap: bool = false
var _first_tap_time: float = -1.0
var _double_tap_watchdog_active: bool = false
var _stump_pulse_tween: Tween 
var _sequence_second_tap: bool = false

func _ready() -> void:
	cards_container_v_box.hide()
	stump_button.hide()
	
	# ⭐ Прячем Spacer при старте и задаем ему ширину 200
	spacer.hide()
	spacer.custom_minimum_size.x = 200
	
	for card in cards_container_h_box.get_children():
		card.queue_free()
	
	start_buttom.pressed.connect(_on_start_button_pressed)

func _on_start_button_pressed():
	start_buttom.hide()
	
	# 1. Приветствие (пенек заблокирован)
	await play_voice("greetingRu.mp3")
	await pause_between_replica()
	
	# 2. Уменьшаем Ушастика
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.7, 0.7), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# ⭐ ЖДЕМ, ПОКА УШАСТИК УМЕНЬШИТСЯ, И ПОКАЗЫВАЕМ SPACER
	await tween.finished
	spacer.show()
		
	cards_container_v_box.show()
	cards_container_h_box.modulate.a = 0.0 #невидим
	
	stump_button.show()
	_set_stump_locked(true)
	await pause_between_replica()
	
	# 3. Смотри на пенек
	await play_voice("watchStumpRu.mp3")
	await pause_between_replica()
	
	# 4. Один удар
	await play_voice("oneKnockRu.mp3")
	
	# ⭐ 5. ЖДЕМ ОДИН МЕДЛЕННЫЙ УДАР
	print("Ждем ОДИН медленный удар по пеньку для Ежика...")
	_start_stump_pulse()
	_set_stump_locked(false)
	await _wait_for_single_knock()
	
	# Показываем карточку ёжика
	cards_container_h_box.modulate.a = 1.0 
	show_cards(["hedgehog"]) 
	await get_tree().create_timer(1.5).timeout
	
	# ⭐ СКРЫВАЕМ КАРТОЧКУ ЕЖИКА
	cards_container_h_box.modulate.a = 0.0
	
	# ⭐ 6. РЕПЛИКА: ДВА УДАРА
	await play_voice("twoKnockRu.mp3")
	print("Ждем два быстрых удара по пеньку для Пчелок...")
	
	# Запускаем пульсацию снова
	_start_stump_pulse()
	_set_stump_locked(false)
	await _wait_for_double_knock()
	
	# ⭐ 7. ПОКАЗЫВАЕМ КАРТОЧКУ ПЧЕЛКИ
	cards_container_h_box.modulate.a = 1.0 
	show_cards(["bee"]) 
	await get_tree().create_timer(2.0).timeout
	
	# ⭐ СКРЫВАЕМ КАРТОЧКУ ПЧЕЛКИ
	cards_container_h_box.modulate.a = 0.0
	await pause_between_replica()
	
	# ============================================================
	# ⭐ 8. ЭТАП С ДВУМЯ КАРТОЧКАМИ
	# ============================================================
	await play_voice("2cardRu.mp3")
	print("Ушастик говорит про 2 карточки. Выбираем случайную комбинацию...")
	
	# Все возможные комбинации из двух карточек
	var combinations_2 = [
		["hedgehog", "hedgehog"],
		["hedgehog", "bee"],
		["bee", "hedgehog"],
		["bee", "bee"]
	]
	var chosen_combo_2 = combinations_2.pick_random()
	print("Выбрана комбинация (2): ", chosen_combo_2)
	
	# Показываем, озвучиваем и проверяем протапывание
	await _run_tap_check_stage(chosen_combo_2)
	
	# Карточки НЕ убираем — они остаются висеть
	await pause_between_replica()
	
	# ============================================================
	# ⭐ 9. ЭТАП С ТРЕМЯ КАРТОЧКАМИ
	# ============================================================
	await play_voice("3cardRu.mp3")
	print("Ушастик говорит про 3 карточки. Выбираем случайную комбинацию...")
	
	# Все возможные комбинации из трёх карточек (2^3 = 8 вариантов)
	var combinations_3 = [
		["hedgehog", "hedgehog", "hedgehog"],
		["hedgehog", "hedgehog", "bee"],
		["hedgehog", "bee", "hedgehog"],
		["hedgehog", "bee", "bee"],
		["bee", "hedgehog", "hedgehog"],
		["bee", "hedgehog", "bee"],
		["bee", "bee", "hedgehog"],
		["bee", "bee", "bee"]
	]
	var chosen_combo_3 = combinations_3.pick_random()
	print("Выбрана комбинация (3): ", chosen_combo_3)
	
	# Показываем, озвучиваем и проверяем протапывание
	await _run_tap_check_stage(chosen_combo_3)
	
	# Карточки НЕ убираем — они остаются висеть


# ============================================================
# ⭐ УНИВЕРСАЛЬНЫЙ ЭТАП: ПОКАЗ + ОЗВУЧКА + ПРОВЕРКА ПРОТАПЫВАНИЯ
# Работает для любого количества карточек (2, 3, ...)
# ============================================================
func _run_tap_check_stage(chosen_combo: Array):
	# Показываем карточки
	cards_container_h_box.modulate.a = 1.0
	show_cards(chosen_combo)
	
	# Озвучиваем последовательность карточек по одной с паузой 0.2с
	for i in range(chosen_combo.size()):
		if i > 0:
			await get_tree().create_timer(0.2).timeout
		if chosen_combo[i] == "hedgehog":
			await play_voice("hedgehogRu.mp3")
		else:
			await play_voice("beeRu.mp3")
	
	# Даём время рассмотреть карточки
	await get_tree().create_timer(1.5).timeout
	
	print("Теперь протапай ритм по карточкам!")
	
	# Цикл попыток: пока не протапает верно
	while true:
		_set_stump_locked(false)
		_start_stump_pulse()
		
		var correct = await _wait_for_card_sequence(chosen_combo)
		
		_set_stump_locked(true)
		_stop_stump_pulse()
		
		if correct:
			print("Верно")
			await get_tree().create_timer(0.5).timeout
			break
		else:
			print("Неверно, показываем нужный ритм...")
			await get_tree().create_timer(0.5).timeout
			
			# Палец показывает нужный ритм по карточкам.
			# hide_at_end = false → палец НЕ исчезает между карточками.
			# Ждём окончания именно этой анимации, а не таймер — следующая
			# карточка стартует сразу, без паузы.
			for expected in chosen_combo:
				if expected == "hedgehog":
					finger.show_single_knock(false)
				else:
					finger.show_double_knock(false)
				await finger.finger_tween.finished
			
			# Скрываем палец только после всей последовательности
			finger.hide_hint()
			await get_tree().create_timer(0.3).timeout


# ============================================================
# ⭐ ЛОГИКА ПЕНЬКА
# ============================================================

func _set_stump_locked(is_locked: bool):
	stump_button.disabled = is_locked
	if is_locked:
		stump_button.modulate = Color(0.5, 0.5, 0.5, 1.0) # Серый
		_stop_stump_pulse()
	else:
		stump_button.modulate = Color(1, 1, 1, 1) # Обычный

func _start_stump_pulse():
	_stop_stump_pulse()
	_stump_pulse_tween = create_tween().set_loops(0)
	_stump_pulse_tween.tween_property(stump_button, "scale", Vector2(1.08, 1.08), 0.6)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stump_pulse_tween.tween_property(stump_button, "scale", Vector2(1.0, 1.0), 0.6)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _stop_stump_pulse():
	if _stump_pulse_tween and _stump_pulse_tween.is_valid():
		_stump_pulse_tween.kill()
	stump_button.scale = Vector2(1.0, 1.0)

# ⭐ Ждет ОДИН удар (для этапа знакомства)
func _wait_for_single_knock():
	while true:
		await stump_button.pressed
		_animate_knock()
		
		_is_double_tap = false
		stump_button.pressed.connect(_on_temp_second_tap)
		
		await get_tree().create_timer(0.6).timeout
		
		stump_button.pressed.disconnect(_on_temp_second_tap)
		
		_set_stump_locked(true) 
		
		if _is_double_tap:
			print("Ой, слишком быстро! Нам нужен один удар.")
			await get_tree().create_timer(1.0).timeout
			finger.show_single_knock() 
			await get_tree().create_timer(1.5).timeout 
			_set_stump_locked(false)
			_start_stump_pulse()
		else:
			finger.hide_hint()
			await get_tree().create_timer(1.0).timeout
			_play_sound("res://assets/sounds/lesson3/da.mp3")
			return

func _on_temp_second_tap():
	_is_double_tap = true
	_animate_knock()

# ⭐ Ждет ДВА быстрых удара (для этапа знакомства)
func _wait_for_double_knock():
	_first_tap_time = -1.0
	_double_tap_watchdog_active = false
	finger.hide_hint()
	
	while true:
		await stump_button.pressed
		_animate_knock()
		
		var current_time = Time.get_ticks_msec() / 1000.0
		
		if _first_tap_time == -1.0:
			_first_tap_time = current_time
			_double_tap_watchdog_active = true
			_double_tap_timeout(current_time) 
		else:
			if current_time - _first_tap_time <= 0.6: 
				_set_stump_locked(true)
				_first_tap_time = -1.0
				_double_tap_watchdog_active = false
				finger.hide_hint()
				
				await get_tree().create_timer(1.0).timeout
				_play_sound("res://assets/sounds/lesson3/taka.mp3") 
				return 
			else:
				_first_tap_time = current_time
				_double_tap_watchdog_active = true
				_double_tap_timeout(current_time)

func _double_tap_timeout(tap_time: float):
	await get_tree().create_timer(0.6).timeout
	
	if _double_tap_watchdog_active and _first_tap_time == tap_time:
		_double_tap_watchdog_active = false
		_first_tap_time = -1.0 
		print("Слишком медленно! Нужно два удара.")
		
		_set_stump_locked(true)
		await get_tree().create_timer(1.0).timeout
		finger.show_double_knock()
		await get_tree().create_timer(1.5).timeout
		_set_stump_locked(false)
		_start_stump_pulse()

# ============================================================
# ⭐ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
# ============================================================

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

# ============================================================
# ⭐ ПРОВЕРКА ПОСЛЕДОВАТЕЛЬНОСТИ УДАРОВ ПО КАРТОЧКАМ
# ============================================================

func _on_sequence_second_tap():
	_sequence_second_tap = true
	_animate_knock()

# Проверяет всю последовательность. Возвращает true, если всё протапано верно.
# Работает для любого количества карточек.
func _wait_for_card_sequence(sequence: Array) -> bool:
	finger.hide_hint()
	for expected in sequence:
		var success: bool
		if expected == "hedgehog":
			success = await _wait_single_for_sequence()
		else: # bee
			success = await _wait_double_for_sequence()
		if not success:
			return false
	return true

# Ждёт ОДИН удар (одиночный). Возвращает false, если ребёнок сделал двойной.
func _wait_single_for_sequence() -> bool:
	await stump_button.pressed
	_animate_knock()
	
	_is_double_tap = false
	stump_button.pressed.connect(_on_temp_second_tap)
	
	await get_tree().create_timer(0.6).timeout
	
	stump_button.pressed.disconnect(_on_temp_second_tap)
	
	return not _is_double_tap

# Ждёт ДВА быстрых удара. Возвращает false, если второго удара не последовало.
func _wait_double_for_sequence() -> bool:
	await stump_button.pressed
	_animate_knock()
	
	_sequence_second_tap = false
	stump_button.pressed.connect(_on_sequence_second_tap)
	
	await get_tree().create_timer(0.6).timeout
	
	stump_button.pressed.disconnect(_on_sequence_second_tap)
	
	return _sequence_second_tap

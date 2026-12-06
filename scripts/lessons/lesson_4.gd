extends Control

# ============================================================
# ⭐ СОСТОЯНИЯ УРОКА (Конечный автомат)
# ============================================================
enum State {
	IDLE,           
	SHOWING_UP,     
	WAITING_UP,     
	SHOWING_DOWN,   
	WAITING_DOWN,   
	TASK,
	SHOWING_QUIZ,   
	WAITING_QUIZ,
	FREE_MODE       
}

var current_state: State = State.IDLE

# ============================================================
# ⭐ ССЫЛКИ НА УЗЛЫ
# ============================================================
const SEQUENCE_UP = ["Key_C", "Key_D", "Key_E", "Key_F", "Key_G", "Key_A", "Key_B"]
const SEQUENCE_DOWN = ["Key_B", "Key_A", "Key_G", "Key_F", "Key_E", "Key_D", "Key_C"]

# ⭐ ТАЙМИНГИ
const DELAY_BETWEEN_NOTES = 0.15
const QUIZ_NOTE_DELAY = 0.75 

@onready var piano: Control = $MarginContainer/VBoxContainer/PersonsContainer/Piano
@onready var start_button: Button = $MarginContainer/CustomButtom 
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic

# ⭐ ССЫЛКА НА ВТОРОГО УШАСТИКА (прыгающего)
# ⚠️ Проверьте путь, он должен совпадать с тем, куда вы его положили!
@onready var jumping_ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/JumpingUshastic
@onready var repeat_button: Button = $MarginContainer/VBoxContainer/PanelContainer/HBoxContainer/RepeatButton

# ⭐ Ссылки на морковки и эффекты
@onready var body_one: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1/body
@onready var tail_one: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot1/tail
@onready var body_two: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2/body
@onready var tail_two: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot2/tail
@onready var body_three: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3/body
@onready var tail_three: TextureRect = $MarginContainer/VBoxContainer/PanelContainer/CarrotContainer/HBoxContainer/Carrot3/tail

@onready var confetti_particles = $ConfettiParticles
@onready var sfx_player = $SfxPlayer
@onready var victory_player = $Victory

# ============================================================
# ⭐ ПЕРЕМЕННЫЕ ЛОГИКИ
# ============================================================
var current_key_index: int = 0
var active_sequence: Array = []

var quiz_direction_queue: Array[String] = []
var last_direction: String = ""
var direction_repeat_count: int = 0

var carrots_collected: int = 0 
const MAX_CARROWS: int = 3     

const BODY_EMPTY_COLOR = Color(1.0, 0.6, 0.0, 0.3)
const TAIL_EMPTY_COLOR = Color(0.2, 0.8, 0.2, 0.3)
const BODY_FILLED_COLOR = Color(1.0, 0.6, 0.0, 1.0)
const TAIL_FILLED_COLOR = Color(0.2, 0.8, 0.2, 1.0)

var quiz_notes_pressed: Array[String] = []
var eval_timer: Timer
var is_repeating: bool = false

# ============================================================
# ⭐ ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready():
	piano.hide()
	jumping_ushastic.hide() # Прячем второго Ушастика при старте
	
	start_button.pressed.connect(_on_start_button_pressed)
	piano.key_played.connect(_on_piano_key_played)
	
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0) 
	repeat_button.pressed.connect(_on_repeat_button_pressed)
	
	eval_timer = Timer.new()
	eval_timer.one_shot = true
	eval_timer.wait_time = 2.0
	eval_timer.timeout.connect(_evaluate_quiz_direction)
	add_child(eval_timer)
	
	body_one.modulate = BODY_EMPTY_COLOR
	tail_one.modulate = TAIL_EMPTY_COLOR
	body_two.modulate = BODY_EMPTY_COLOR
	tail_two.modulate = TAIL_EMPTY_COLOR
	body_three.modulate = BODY_EMPTY_COLOR
	tail_three.modulate = TAIL_EMPTY_COLOR
	
	confetti_particles.emitting = false

func _on_start_button_pressed():
	start_button.hide()
	
	piano.lock_keys(true)
	await play_voice("greetingRu.mp3")
	
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.4, 0.4), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	piano.show()
	await _start_phase_up()

# ============================================================
# ⭐ ЭТАПЫ УРОКА (Обучение)
# ============================================================

func _start_phase_up():
	current_state = State.SHOWING_UP
	active_sequence = SEQUENCE_UP
	current_key_index = 0
	
	await play_voice("goToHighSoundsRu.mp3")
	await _demonstrate_sequence(active_sequence)
	await play_voice("repeatRu.mp3")
	
	piano.lock_keys(false)
	current_state = State.WAITING_UP

func _start_phase_down():
	current_state = State.SHOWING_DOWN
	active_sequence = SEQUENCE_DOWN
	current_key_index = 0
	
	await play_voice("goToLowSoundsRu.mp3")
	await _demonstrate_sequence(active_sequence)
	await play_voice("repeatRu.mp3")
	
	piano.lock_keys(false)
	current_state = State.WAITING_DOWN

func _start_phase_task():
	current_state = State.TASK
	print("Переход к Заданию!")
	_show_button_as_task()

# ============================================================
# ⭐ ВИКТОРИНА (Задание)
# ============================================================

func _on_task_button_pressed():
	start_button.hide()
	
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)
	
	await play_voice("taskRu.mp3")
	
	carrots_collected = 0
	quiz_direction_queue.clear()
	await _start_quiz_round()

func _get_next_direction() -> String:
	if quiz_direction_queue.is_empty():
		quiz_direction_queue = ["up", "up", "down", "down"]
		quiz_direction_queue.shuffle()
	
	var next_dir = quiz_direction_queue.pop_back()
	
	if next_dir == last_direction and direction_repeat_count >= 2:
		next_dir = "down" if last_direction == "up" else "up"
		quiz_direction_queue.push_front(last_direction)
	
	if next_dir == last_direction:
		direction_repeat_count += 1
	else:
		last_direction = next_dir
		direction_repeat_count = 1
		
	return next_dir

func _start_quiz_round():
	print("--- РАУНД ВИКТОРИНЫ ", carrots_collected + 1, " ---")
	
	current_state = State.SHOWING_QUIZ
	piano.lock_keys(true)
	
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
	
	quiz_notes_pressed.clear()
	eval_timer.stop()
	
	var direction = _get_next_direction()
	active_sequence = SEQUENCE_UP if direction == "up" else SEQUENCE_DOWN
	current_key_index = 0
	
	print("Ушастик загадал (", direction, "): ", active_sequence)
	
	for key_name in active_sequence:
		var sound = piano.white_keys.get_node(key_name).note_sound
		piano._play_sound(sound)
		await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout
		
	await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout
	
	print("Ждем ответа ребенка...")
	piano.lock_keys(false)
	current_state = State.WAITING_QUIZ
	
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)

func _on_repeat_button_pressed():
	if current_state != State.WAITING_QUIZ or is_repeating:
		return
		
	if voice_player.playing:
		return
		
	is_repeating = true
	
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
	piano.lock_keys(true)
	eval_timer.stop() 
	quiz_notes_pressed.clear()
	
	for key_name in active_sequence:
		var sound = piano.white_keys.get_node(key_name).note_sound
		piano._play_sound(sound)
		await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout
		
	await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout
	
	piano.lock_keys(false)
	repeat_button.disabled = false
	repeat_button.modulate = Color(1, 1, 1, 1)
	is_repeating = false

func _evaluate_quiz_direction():
	if current_state != State.WAITING_QUIZ:
		return
		
	if quiz_notes_pressed.size() < 2:
		return 
		
	current_state = State.SHOWING_QUIZ
	piano.lock_keys(true)
	
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
	
	var notes_order = ["Key_C", "Key_D", "Key_E", "Key_F", "Key_G", "Key_A", "Key_B"]
	
	var pressed_indices: Array[int] = []
	for note in quiz_notes_pressed:
		pressed_indices.append(notes_order.find(note))
		
	var is_correct = false
	
	if active_sequence == SEQUENCE_UP:
		is_correct = true
		for i in range(1, pressed_indices.size()):
			if pressed_indices[i] <= pressed_indices[i-1]:
				is_correct = false
				break
				
	elif active_sequence == SEQUENCE_DOWN:
		is_correct = true
		for i in range(1, pressed_indices.size()):
			if pressed_indices[i] >= pressed_indices[i-1]:
				is_correct = false
				break
				
	if is_correct:
		print("ВЕРНО! Направление соблюдено.")
		ushastic.jump_ushastic()
		await play_voice_1("successRu.mp3")
		color_next_carrot()
		await get_tree().create_timer(1.0).timeout
		
		if carrots_collected >= MAX_CARROWS:
			trigger_victory()
		else:
			await get_tree().create_timer(1.0).timeout
			await _start_quiz_round()
	else:
		print("НЕВЕРНО! Направление сбилось.")
		if ushastic.has_method("play_fail"):
			ushastic.play_fail()
		await play_voice_1("failRu.mp3")
		await get_tree().create_timer(1.0).timeout
		
		for key_name in active_sequence:
			var sound = piano.white_keys.get_node(key_name).note_sound
			piano._play_sound(sound)
			await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout
			
		await get_tree().create_timer(QUIZ_NOTE_DELAY).timeout
		quiz_notes_pressed.clear()
		piano.lock_keys(false)
		current_state = State.WAITING_QUIZ
		
		repeat_button.disabled = false
		repeat_button.modulate = Color(1, 1, 1, 1)

# ============================================================
# ⭐ ОБРАБОТКА НАЖАТИЙ РЕБЕНКА
# ============================================================
func _on_piano_key_played(note_name):
	if current_state != State.WAITING_UP and current_state != State.WAITING_DOWN and current_state != State.WAITING_QUIZ:
		return
		
	if current_state == State.WAITING_QUIZ:
		quiz_notes_pressed.append(note_name)
		eval_timer.start()
		return
		
	var expected_note = active_sequence[current_key_index]
	
	if note_name == expected_note:
		current_key_index += 1
		
		if current_key_index >= active_sequence.size():
			piano.lock_keys(true)
			
			if current_state == State.WAITING_UP:
				await _start_phase_down()
			elif current_state == State.WAITING_DOWN:
				await get_tree().create_timer(0.5).timeout
				await _start_phase_task()
	else:
		piano.show_hint(expected_note)

# ============================================================
# ⭐ ЛОГИКА МОРКОВОК И ПОБЕДЫ
# ============================================================

func color_next_carrot():
	if carrots_collected == 0:
		body_one.modulate = BODY_FILLED_COLOR
		tail_one.modulate = TAIL_FILLED_COLOR
		animate_carrot_pop(body_one.get_parent())
	elif carrots_collected == 1:
		body_two.modulate = BODY_FILLED_COLOR
		tail_two.modulate = TAIL_FILLED_COLOR
		animate_carrot_pop(body_two.get_parent())
	elif carrots_collected == 2:
		body_three.modulate = BODY_FILLED_COLOR
		tail_three.modulate = TAIL_FILLED_COLOR
		animate_carrot_pop(body_three.get_parent())
	
	carrots_collected += 1
	print("Закрашено морковок: ", carrots_collected)

func animate_carrot_pop(carrot_node: Control):
	sfx_player.play()
	carrot_node.pivot_offset = carrot_node.size / 2
	var tween = create_tween()
	tween.tween_property(carrot_node, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
	tween.tween_property(carrot_node, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func trigger_victory():
	print("УРОК ПРОЙДЕН! Праздник начался!")
	
	piano.lock_keys(true)
	repeat_button.disabled = true
	repeat_button.modulate = Color(0.5, 0.5, 0.5, 1.0)
	
	confetti_particles.emitting = true
	ushastic.jump_ushastic()
	victory_player.play()

	await victory_player.finished
	await get_tree().create_timer(1.5).timeout
	
	await play_voice_1("hoorayRu.mp3")
	
	current_state = State.FREE_MODE
	await free_mode()

func free_mode():
	await play_voice_1("freeRu.mp3")
	piano.lock_keys(false)
	print("Свободный режим! Играем в свое удовольствие.")

# ============================================================
# ⭐ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
# ============================================================

# ⭐ ОБНОВЛЕННАЯ ФУНКЦИЯ: Прыгающий Ушастик
func _demonstrate_sequence(sequence: Array):
	# Показываем второго Ушастика
	jumping_ushastic.show()
	
	# Ставим его над первой клавишей
	var first_key = piano.white_keys.get_node(sequence[0])
	jumping_ushastic.global_position = first_key.global_position + Vector2(first_key.size.x / 2, -100)
	
	for key_name in sequence:
		var key_node = piano.white_keys.get_node(key_name)
		
		# ⭐ Вычисляем точку над клавишей (по центру)
		var target_pos = key_node.global_position + Vector2(key_node.size.x / 2, -100)
		
		# ⭐ Создаем анимацию прыжка (Tween)
		var tween = create_tween()
		tween.tween_property(jumping_ushastic, "global_position", target_pos, 0.2)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			
		# Ждем, пока Ушастик допрыгнет
		await tween.finished
		
		# Играем ноту
		await piano.play_note_visually(key_name)
		await get_tree().create_timer(DELAY_BETWEEN_NOTES).timeout
	
	# Прячем Ушастика после окончания мелодии
	jumping_ushastic.hide()

func _show_button_as_task():
	start_button.text = "Задание"
	start_button.show()
	
	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)
		
	start_button.pressed.connect(_on_task_button_pressed)

func play_voice(file_name: String):
	var path = "res://assets/sounds/lesson4/" + file_name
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

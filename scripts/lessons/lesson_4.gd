extends Control

# ============================================================
# ⭐ СОСТОЯНИЯ УРОКА (Конечный автомат)
# ============================================================
enum State {
	IDLE,           # Ничего не происходит
	SHOWING_UP,     # Ушастик показывает гамму вверх
	WAITING_UP,     # Ждем повторения от ребенка (вверх)
	SHOWING_DOWN,   # Ушастик показывает гамму вниз
	WAITING_DOWN,   # Ждем повторения от ребенка (вниз)
	TASK            # Ждем нажатия кнопки "Задание"
}

var current_state: State = State.IDLE

# ============================================================
# ⭐ КОНСТАНТЫ И ССЫЛКИ
# ============================================================
const SEQUENCE_UP = ["Key_C", "Key_D", "Key_E", "Key_F", "Key_G", "Key_A", "Key_B"]
const SEQUENCE_DOWN = ["Key_B", "Key_A", "Key_G", "Key_F", "Key_E", "Key_D", "Key_C"]
const DELAY_BETWEEN_NOTES = 0.15

@onready var piano: Control = $MarginContainer/VBoxContainer/PersonsContainer/Piano
@onready var start_button: Button = $MarginContainer/CustomButtom 
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic

# Текущий индекс ноты, которую должен нажать ребенок
var current_key_index: int = 0
# Массив, который сейчас активен (вверх или вниз)
var active_sequence: Array = []

# ============================================================
# ⭐ ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready():
	piano.hide()
	start_button.pressed.connect(_on_start_button_pressed)
	piano.key_played.connect(_on_piano_key_played)

func _on_start_button_pressed():
	start_button.hide()
	
	# 1. Подготовка сцены
	piano.lock_keys(true)
	await play_voice("greetingRu.mp3")
	
	var tween = create_tween()
	tween.tween_property(ushastic, "scale", Vector2(0.4, 0.4), 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	piano.show()
	
	# 2. Старт первого этапа
	await _start_phase_up()

# ============================================================
# ⭐ ЭТАПЫ УРОКА (Последовательность вызовов)
# ============================================================

func _start_phase_up():
	current_state = State.SHOWING_UP
	active_sequence = SEQUENCE_UP
	current_key_index = 0
	
	await play_voice("goToHighSoundsRu.mp3")
	await _demonstrate_sequence(active_sequence)
	await play_voice("repeatRu.mp3")
	
	# Передаем ход ребенку
	piano.lock_keys(false)
	current_state = State.WAITING_UP

func _start_phase_down():
	current_state = State.SHOWING_DOWN
	active_sequence = SEQUENCE_DOWN
	current_key_index = 0
	
	await play_voice("goToLowSoundsRu.mp3")
	await _demonstrate_sequence(active_sequence)
	await play_voice("repeatRu.mp3")
	
	# Передаем ход ребенку
	piano.lock_keys(false)
	current_state = State.WAITING_DOWN

func _start_phase_task():
	current_state = State.TASK
	print("Переход к Заданию!")
	
	
	# Показываем кнопку для следующего этапа
	_show_button_as_task()

# ============================================================
# ⭐ ОБРАБОТКА НАЖАТИЙ РЕБЕНКА
# ============================================================
func _on_piano_key_played(note_name):
	# Реагируем только если ждем ход ребенка
	if current_state != State.WAITING_UP and current_state != State.WAITING_DOWN:
		return
		
	var expected_note = active_sequence[current_key_index]
	
	if note_name == expected_note:
		# ✅ Верно!
		current_key_index += 1
		
		# Если дошел до конца последовательности
		if current_key_index >= active_sequence.size():
			piano.lock_keys(true) # Блокируем на время перехода
			
			if current_state == State.WAITING_UP:
				await _start_phase_down()
			elif current_state == State.WAITING_DOWN:
				await get_tree().create_timer(0.5).timeout
				await _start_phase_task()
	else:
		# ❌ Промахнулся — показываем подсказку
		piano.show_hint(expected_note)

# ============================================================
# ⭐ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
# ============================================================

# Проигрывает визуальную последовательность клавиш
func _demonstrate_sequence(sequence: Array):
	for key_name in sequence:
		await piano.play_note_visually(key_name)
		await get_tree().create_timer(DELAY_BETWEEN_NOTES).timeout

# Показывает кнопку и меняет её действие
func _show_button_as_task():
	start_button.text = "Задание"
	start_button.show()
	
	# Отвязываем старое действие
	if start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.disconnect(_on_start_button_pressed)
		
	# Привязываем новое
	start_button.pressed.connect(_on_task_button_pressed)

func play_voice(file_name: String):
	voice_player.stream = load("res://assets/sounds/lesson4/" + file_name)
	voice_player.play()
	await voice_player.finished

func _on_task_button_pressed():
	start_button.hide()
	# ⭐ Ушастик говорит задание и мы ждем, пока он договорит
	await play_voice("taskRu.mp3")

extends Control

# ============================================================
# МУЗЫКАЛЬНАЯ ШКАТУЛКА
# ------------------------------------------------------------
# Главный скрипт сцены. Вся тяжёлая логика вынесена в компоненты:
# - ButtonPressAnimator (анимация нажатия кнопок);
# - MusicNotesEmitter (вылетающие ноты вокруг шкатулки).
# ============================================================

const MAP_SCENE_PATH := "res://scenes/map.tscn"
const START_SOUND_PATH := "res://assets/sounds/finish/finishBox.mp3"
const SONG_SOUND_PATH := "res://assets/sounds/finish/musicSong.mp3"

const DANCE_ANGLE := 0.12
const DANCE_TIME := 0.45

@onready var custom_buttom: Button = $ColorRect/Table/MarginContainer/VBoxContainer/CustomButtom
@onready var music_box_button: TextureButton = $ColorRect/Table/MarginContainer/VBoxContainer/HBoxContainer/MusicBoxButton
@onready var home_button: Button = $ColorRect/Table/MarginContainer/VBoxContainer/HomeButton
@onready var audio_stream_player: AudioStreamPlayer = $AudioStreamPlayer

var _song_player: AudioStreamPlayer
var _dance_tween: Tween
var _is_performing: bool = false
var _notes_emitter: MusicNotesEmitter


func _ready() -> void:
	if custom_buttom == null:
		push_error("Узел CustomButtom не найден! Проверь путь в сцене.")
		return

	# Звук запуска (finishBox.mp3)
	if audio_stream_player and audio_stream_player.stream == null:
		if ResourceLoader.exists(START_SOUND_PATH):
			audio_stream_player.stream = load(START_SOUND_PATH)
		else:
			push_error("Звук не найден: " + START_SOUND_PATH)

	_init_song_player()
	_init_notes_emitter()

	# Текст и начальное состояние кнопки «Начать»
	set_button_text("Начать")
	custom_buttom.show()
	custom_buttom.modulate.a = 1.0
	custom_buttom.disabled = false
	custom_buttom.mouse_filter = Control.MOUSE_FILTER_STOP

	# Анимация нажатия для всех кнопок (шкатулка — с опорой снизу)
	ButtonPressAnimator.attach(custom_buttom)
	ButtonPressAnimator.attach(music_box_button, Vector2(0.88, 0.88), 0.08, 0.16, true)
	ButtonPressAnimator.attach(home_button)

	# Сигналы кнопок
	if not custom_buttom.pressed.is_connected(_on_start_button_pressed):
		custom_buttom.pressed.connect(_on_start_button_pressed)
	if music_box_button and not music_box_button.pressed.is_connected(_on_music_box_pressed):
		music_box_button.pressed.connect(_on_music_box_pressed)
	if home_button and not home_button.pressed.is_connected(_on_home_pressed):
		home_button.pressed.connect(_on_home_pressed)


func _init_song_player() -> void:
	_song_player = AudioStreamPlayer.new()
	_song_player.name = "SongPlayer"

	if ResourceLoader.exists(SONG_SOUND_PATH):
		var stream = load(SONG_SOUND_PATH)
		if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
			stream.loop = true
		_song_player.stream = stream
	else:
		push_error("Звук шкатулки не найден: " + SONG_SOUND_PATH)

	add_child(_song_player)


func _init_notes_emitter() -> void:
	# Если в сцене уже есть узел NotesEmitter — используем его,
	# иначе создаём динамически
	_notes_emitter = get_node_or_null("NotesEmitter") as MusicNotesEmitter
	if _notes_emitter == null:
		_notes_emitter = MusicNotesEmitter.new()
		_notes_emitter.name = "NotesEmitter"
		add_child(_notes_emitter)


# ============================================================
# ТАНЕЦ ШКАТУЛКИ
# ============================================================
func _start_dance() -> void:
	if music_box_button == null:
		return

	_stop_dance()
	music_box_button.rotation = 0.0

	_dance_tween = create_tween().set_loops(0)
	_dance_tween.tween_property(music_box_button, "rotation", DANCE_ANGLE, DANCE_TIME)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_dance_tween.tween_property(music_box_button, "rotation", -DANCE_ANGLE, DANCE_TIME * 2.0)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_dance_tween.tween_property(music_box_button, "rotation", 0.0, DANCE_TIME)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _stop_dance() -> void:
	if _dance_tween and _dance_tween.is_valid():
		_dance_tween.kill()
	_dance_tween = null
	if music_box_button:
		music_box_button.rotation = 0.0


# ============================================================
# ЗАПУСК / ОСТАНОВКА ПЕНИЯ
# ============================================================
func _start_performance() -> void:
	if _is_performing:
		return
	_is_performing = true

	if audio_stream_player and audio_stream_player.playing:
		audio_stream_player.stop()

	if _song_player and _song_player.stream:
		_song_player.play()

	_start_dance()
	if _notes_emitter:
		_notes_emitter.start(music_box_button)

	print("Шкатулка поёт, танцует и выпускает ноты")


func _stop_performance() -> void:
	_is_performing = false

	if _notes_emitter:
		_notes_emitter.stop()

	if _song_player and _song_player.playing:
		_song_player.stop()

	_stop_dance()
	print("Шкатулка остановилась")


# ============================================================
# ТЕКСТ КНОПКИ
# ============================================================
func set_button_text(new_text: String) -> void:
	if custom_buttom == null:
		return

	custom_buttom.text = new_text
	for child in custom_buttom.get_children():
		if child is Label:
			child.text = new_text


# ============================================================
# ДЕЙСТВИЯ КНОПОК
# ============================================================
func _on_start_button_pressed() -> void:
	if custom_buttom.disabled:
		return

	custom_buttom.disabled = true
	custom_buttom.modulate.a = 0.0
	custom_buttom.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if audio_stream_player and audio_stream_player.stream:
		audio_stream_player.play()
		await audio_stream_player.finished
		if not is_inside_tree():
			return

	_start_performance()


func _on_music_box_pressed() -> void:
	if music_box_button == null or music_box_button.disabled:
		return

	if _is_performing:
		_stop_performance()
	else:
		_start_performance()


func _on_home_pressed() -> void:
	if home_button == null:
		return

	_is_performing = false
	if _notes_emitter:
		_notes_emitter.stop()
		_notes_emitter.clear_notes()

	if audio_stream_player and audio_stream_player.playing:
		audio_stream_player.stop()
	if _song_player and _song_player.playing:
		_song_player.stop()
	_stop_dance()

	await get_tree().create_timer(0.12).timeout

	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_SCENE_PATH)
	else:
		push_error("Сцена карты не найдена: " + MAP_SCENE_PATH)


func _process(_delta: float) -> void:
	pass

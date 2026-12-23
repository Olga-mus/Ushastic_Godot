extends Control

# ============================================================
# МУЗЫКАЛЬНАЯ ШКАТУЛКА
# ------------------------------------------------------------
# Особенности скрипта:
# 1. Кнопки «Начать», «Шкатулка» и «Домой» имеют анимацию нажатия:
#    - при касании (button_down) кнопка плавно сжимается до 0.88;
#    - при отпускании (button_up) пружинисто возвращается к 1.0.
# 2. По нажатию кнопки «Начать» играет finishBox.mp3.
#    После его окончания шкатулка начинает петь musicSong.mp3
#    и пританцовывать (покачиваться).
# 3. По нажатию на кнопку шкатулки (MusicBoxButton) музыка и танец
#    переключаются: вкл/выкл.
# 4. Кнопка «Начать» после нажатия не скрывается через hide(), а становится
#    прозрачной (modulate.a = 0.0), чтобы сохранять место в VBoxContainer
#    и избегать скачков вёрстки.
# 5. Для мобильных устройств у кнопок выставлен режим
#    ACTION_MODE_BUTTON_PRESS (срабатывание в момент касания).
# ============================================================

# Путь к сцене карты для кнопки «Домой»
const MAP_SCENE_PATH := "res://scenes/map.tscn"

# Путь к звуку запуска шкатулки (используется, если звук не задан в инспекторе)
const START_SOUND_PATH := "res://assets/sounds/finish/finishBox.mp3"

# Путь к мелодии шкатулки (звучит после finishBox.mp3)
const SONG_SOUND_PATH := "res://assets/sounds/finish/musicSong.mp3"

# Параметры анимации нажатия кнопок
const PRESS_SCALE := Vector2(0.88, 0.88)   # до какого масштаба сжимается кнопка
const PRESS_DOWN_TIME := 0.08             # время сжатия (сек)
const PRESS_UP_TIME := 0.16               # время возврата (сек)

# Параметры «танца» шкатулки (покачивание по rotation)
const DANCE_ANGLE := 0.12                 # угол наклона в радианах (~7°)
const DANCE_TIME := 0.45                  # время одного полу-качания (сек)

# ------------------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# ------------------------------------------------------------
# ⚠️ В пути используется имя CustomButtom (с опечаткой).
# Если в сцене узел называется CustomButton — исправь путь.
@onready var custom_buttom: Button = $ColorRect/Table/MarginContainer/VBoxContainer/CustomButtom
@onready var music_box_button: TextureButton = $ColorRect/Table/MarginContainer/VBoxContainer/HBoxContainer/MusicBoxButton
@onready var home_button: Button = $ColorRect/Table/MarginContainer/VBoxContainer/HomeButton

# Аудиоплеер для звука finishBox.mp3 (узел добавлен в сцену)
@onready var audio_stream_player: AudioStreamPlayer = $AudioStreamPlayer

# Отдельный плеер для мелодии шкатулки musicSong.mp3
var _song_player: AudioStreamPlayer

# Твин «танца» шкатулки
var _dance_tween: Tween

# Флаг: сейчас шкатулка поёт и танцует
var _is_performing: bool = false

# Словарь активных твинов анимации нажатия:
# ключ — instance_id кнопки, значение — Tween.
var _press_tweens: Dictionary = {}


# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	if custom_buttom == null:
		push_error("Узел CustomButtom не найден! Проверь путь и имя узла в сцене.")
		return

	# Если в инспекторе у AudioStreamPlayer не задан поток, подгружаем finishBox.mp3
	if audio_stream_player and audio_stream_player.stream == null:
		if ResourceLoader.exists(START_SOUND_PATH):
			audio_stream_player.stream = load(START_SOUND_PATH)
		else:
			push_error("Звук не найден: " + START_SOUND_PATH)

	# Создаём отдельный плеер для мелодии шкатулки musicSong.mp3
	_init_song_player()

	# Ставим надпись «Начать» вместо TASK/пустого текста
	set_button_text("Начать")
	# Кнопка видима и полностью непрозрачна на старте
	custom_buttom.show()
	custom_buttom.modulate.a = 1.0
	custom_buttom.disabled = false

	# Настраиваем все три кнопки: анимация нажатия + поведение для мобильных
	_setup_pressable_button(custom_buttom)
	_setup_pressable_button(music_box_button)
	_setup_pressable_button(home_button)

	# Подключаем действие кнопки «Начать»
	if not custom_buttom.pressed.is_connected(_on_start_button_pressed):
		custom_buttom.pressed.connect(_on_start_button_pressed)

	# Подключаем действие кнопки шкатулки
	if music_box_button and not music_box_button.pressed.is_connected(_on_music_box_pressed):
		music_box_button.pressed.connect(_on_music_box_pressed)

	# Подключаем действие кнопки «Домой»
	if home_button and not home_button.pressed.is_connected(_on_home_pressed):
		home_button.pressed.connect(_on_home_pressed)


# Создаёт и настраивает плеер для musicSong.mp3
func _init_song_player() -> void:
	_song_player = AudioStreamPlayer.new()
	_song_player.name = "SongPlayer"

	if ResourceLoader.exists(SONG_SOUND_PATH):
		var stream = load(SONG_SOUND_PATH)
		# Если поток поддерживает зацикливание (AudioStreamMP3 / OGG) — включаем цикл
		if stream is AudioStreamMP3 or stream is AudioStreamOggVorbis:
			stream.loop = true
		_song_player.stream = stream
	else:
		push_error("Звук шкатулки не найден: " + SONG_SOUND_PATH)

	add_child(_song_player)


# ============================================================
# НАСТРОЙКА КНОПКИ С АНИМАЦИЕЙ НАЖАТИЯ
# ============================================================
func _setup_pressable_button(btn: BaseButton) -> void:
	if btn == null:
		return

	# Для мобильных: срабатывание в момент касания, а не отпускания
	btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS

	# Точка масштабирования:
	# - для шкатулки — нижний центр, чтобы она покачивалась/сжималась «от стола»;
	# - для остальных — центр кнопки.
	if btn == music_box_button:
		btn.pivot_offset = Vector2(btn.size.x * 0.5, btn.size.y)
		btn.resized.connect(func() -> void:
			btn.pivot_offset = Vector2(btn.size.x * 0.5, btn.size.y)
		)
	else:
		btn.pivot_offset = btn.size / 2.0
		btn.resized.connect(func() -> void:
			btn.pivot_offset = btn.size / 2.0
		)

	# Мгновенный отклик при касании: сжатие кнопки
	if not btn.button_down.is_connected(_on_button_press_down.bind(btn)):
		btn.button_down.connect(_on_button_press_down.bind(btn))

	# Пружинистый возврат при отпускании пальца/мыши
	if not btn.button_up.is_connected(_on_button_press_up.bind(btn)):
		btn.button_up.connect(_on_button_press_up.bind(btn))


# ============================================================
# АНИМАЦИЯ НАЖАТИЯ
# ============================================================
func _on_button_press_down(btn: BaseButton) -> void:
	if btn == null or btn.disabled:
		return
	_animate_button_scale(btn, PRESS_SCALE, PRESS_DOWN_TIME, Tween.TRANS_SINE, Tween.EASE_OUT)


func _on_button_press_up(btn: BaseButton) -> void:
	if btn == null:
		return
	_animate_button_scale(btn, Vector2.ONE, PRESS_UP_TIME, Tween.TRANS_BACK, Tween.EASE_OUT)


func _animate_button_scale(
	btn: Control,
	target_scale: Vector2,
	duration: float,
	trans: Tween.TransitionType,
	ease_type: Tween.EaseType
) -> void:
	var id: int = btn.get_instance_id()

	if _press_tweens.has(id) and _press_tweens[id] and _press_tweens[id].is_valid():
		_press_tweens[id].kill()

	var tween := create_tween()
	_press_tweens[id] = tween

	tween.tween_property(btn, "scale", target_scale, duration)\
		.set_trans(trans).set_ease(ease_type)

	tween.tween_callback(func() -> void:
		_press_tweens.erase(id)
	)


# ============================================================
# ТАНЕЦ ШКАТУЛКИ (ПОКАЧИВАНИЕ)
# ============================================================
func _start_dance() -> void:
	if music_box_button == null:
		return

	_stop_dance()
	music_box_button.rotation = 0.0

	_dance_tween = create_tween().set_loops(0)

	# Качание вправо -> влево -> в центр (и по кругу)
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
# ЗАПУСК / ОСТАНОВКА ПЕНИЯ И ТАНЦА
# ============================================================
func _start_performance() -> void:
	if _is_performing:
		return
	_is_performing = true

	# Если ещё доигрывает finishBox — останавливаем
	if audio_stream_player and audio_stream_player.playing:
		audio_stream_player.stop()

	# Включаем мелодию шкатулки
	if _song_player and _song_player.stream:
		_song_player.play()

	# Запускаем покачивание
	_start_dance()

	print("Шкатулка поёт и танцует")


func _stop_performance() -> void:
	_is_performing = false

	if _song_player and _song_player.playing:
		_song_player.stop()

	_stop_dance()

	print("Шкатулка остановилась")


# ============================================================
# УСТАНОВКА ТЕКСТА КНОПКИ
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
# Нажатие на кнопку «Начать»
func _on_start_button_pressed() -> void:
	if custom_buttom.disabled:
		return

	# Блокируем кнопку и делаем её прозрачной (без hide, чтобы не прыгала вёрстка)
	custom_buttom.disabled = true
	custom_buttom.modulate.a = 0.0
	custom_buttom.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Запускаем звук finishBox.mp3 и ждём его окончания
	if audio_stream_player and audio_stream_player.stream:
		audio_stream_player.play()
		await audio_stream_player.finished

		# Если сцена уже сменилась/удалена — выходим
		if not is_inside_tree():
			return

	# После finishBox.mp3 запускаем пение шкатулки и танец
	_start_performance()


# Нажатие на саму шкатулку / заводную ручку — переключение музыки и танца
func _on_music_box_pressed() -> void:
	if music_box_button == null or music_box_button.disabled:
		return

	if _is_performing:
		_stop_performance()
	else:
		_start_performance()


# Нажатие на кнопку «Домой»
func _on_home_pressed() -> void:
	if home_button == null:
		return

	# Останавливаем все звуки и танец, чтобы ничего не играло после смены сцены
	if audio_stream_player and audio_stream_player.playing:
		audio_stream_player.stop()
	if _song_player and _song_player.playing:
		_song_player.stop()
	_stop_dance()

	# Небольшая пауза, чтобы успела проиграться анимация нажатия
	await get_tree().create_timer(0.12).timeout

	if ResourceLoader.exists(MAP_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_SCENE_PATH)
	else:
		push_error("Сцена карты не найдена: " + MAP_SCENE_PATH)


# ============================================================
# ОБНОВЛЕНИЕ КАЖДЫЙ КАДР (если понадобится)
# ============================================================
func _process(_delta: float) -> void:
	pass

extends Button
class_name StumpButton

# ============================================================
# ПЕНЁК (StumpButton)
# ------------------------------------------------------------
# Особенности:
# - Звук стука и анимация сжатия запускаются сразу в момент касания
#   (сигнал button_down), а не в момент отпускания (pressed).
# - На мобильных устройствах button_down срабатывает надёжнее,
#   потому что не отменяется при малейшем смещении пальца.
# - Пульсация пенька (start_pulse / stop_pulse) исправлена:
#   ранее start_pulse() вызывал stop_pulse(), который сбрасывал
#   _is_pulsing в false, из-за чего пульсация гасла после первого стука.
# ============================================================

# Звук удара по пеньку (загружается заранее через preload)
const KNOCK_SOUND = preload("res://assets/sounds/lesson5/knock.mp3")

# Тайминги анимации сжатия пенька при ударе (сек)
const KNOCK_DOWN_TIME := 0.1
const KNOCK_UP_TIME := 0.2

# Тайминг и масштаб пульсации (мигания/дыхания) пенька
const PULSE_TIME := 0.6
const PULSE_SCALE := Vector2(1.08, 1.08)

# Масштабы: сжатие при ударе и нормальный размер
const KNOCK_SCALE := Vector2(1.2, 0.8)
const NORMAL_SCALE := Vector2(1.0, 1.0)

# Внутренний аудиоплеер для звука стука
var _knock_player: AudioStreamPlayer

# Твины для анимации удара и пульсации
var _knock_tween: Tween
var _pulse_tween: Tween

# Флаг: активна ли сейчас пульсация
var _is_pulsing: bool = false


func _ready() -> void:
	# Кнопка должна срабатывать по нажатию, а не по отпусканию
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS

	# Точка вращения/масштабирования — центр кнопки
	pivot_offset = size / 2.0

	# Создаём внутренний плеер для звука стука
	_knock_player = AudioStreamPlayer.new()
	_knock_player.stream = KNOCK_SOUND
	add_child(_knock_player)

	# ⭐ ВАЖНО ДЛЯ МОБИЛЬНЫХ:
	# Подключаемся к button_down (момент касания), а не к pressed.
	# button_down срабатывает стабильно на Android/iOS и не зависит
	# от того, сдвинул ли ребёнок палец при отпускании.
	if not button_down.is_connected(_on_pressed):
		button_down.connect(_on_pressed)

	# При изменении размера кнопки обновляем центр вращения
	resized.connect(func() -> void:
		pivot_offset = size / 2.0
	)

	# Прогреваем MP3, чтобы первый удар не запаздывал из-за декодирования
	_warm_up_knock_sound()


# Прогрев аудио: один раз проигрываем звук в тишине и останавливаем.
# Это заставляет AudioStreamPlayer декодировать MP3 заранее,
# чтобы первый реальный удар звучал без задержки.
func _warm_up_knock_sound() -> void:
	if _knock_player == null:
		return
	_knock_player.volume_db = -80.0
	_knock_player.play()
	await get_tree().create_timer(0.05).timeout
	_knock_player.stop()
	_knock_player.volume_db = 0.0


# Обработчик нажатия: проигрываем звук и анимацию сжатия
func _on_pressed() -> void:
	if disabled:
		return

	_play_knock_sound()
	play_knock_animation()


# Мгновенный запуск звука стука.
# play(0.0) перезапускает звук с начала, даже если он ещё играет.
func _play_knock_sound() -> void:
	if _knock_player:
		_knock_player.play(0.0)


# Анимация сжатия пенька при ударе.
# Если до удара была активна пульсация, после анимации она возобновляется.
func play_knock_animation() -> void:
	# Запоминаем, была ли активна пульсация до удара
	var was_pulsing := _is_pulsing

	# Останавливаем текущие твины, чтобы не было наложения
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	if _knock_tween and _knock_tween.is_valid():
		_knock_tween.kill()

	# Создаём твин сжатия: быстро сжаться, затем плавно вернуться
	_knock_tween = create_tween()
	_knock_tween.tween_property(self, "scale", KNOCK_SCALE, KNOCK_DOWN_TIME)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_knock_tween.tween_property(self, "scale", NORMAL_SCALE, KNOCK_UP_TIME)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# После завершения анимации возвращаем пульсацию, если она была
	_knock_tween.tween_callback(func() -> void:
		if was_pulsing and not disabled:
			start_pulse()
	)


# Запуск бесконечной пульсации пенька (приглашение стучать).
# ⭐ ИСПРАВЛЕНО: раньше здесь вызывался stop_pulse(), который
# сбрасывал _is_pulsing в false и убивал только что созданный твин.
# Теперь мы вручную останавливаем старый твин и сбрасываем масштаб.
func start_pulse() -> void:
	if disabled:
		return

	# Останавливаем предыдущий твин пульсации, если он был
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()

	# Включаем флаг пульсации и возвращаем нормальный масштаб
	_is_pulsing = true
	scale = NORMAL_SCALE

	# Создаём бесконечный цикл пульсации (туда-обратно)
	_pulse_tween = create_tween().set_loops(0)
	_pulse_tween.tween_property(self, "scale", PULSE_SCALE, PULSE_TIME)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(self, "scale", NORMAL_SCALE, PULSE_TIME)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# Остановка пульсации и возврат к нормальному масштабу
func stop_pulse() -> void:
	_is_pulsing = false
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	scale = NORMAL_SCALE


# Блокировка/разблокировка пенька.
# В заблокированном состоянии кнопка серая и не реагирует на нажатия.
func set_locked(locked: bool) -> void:
	disabled = locked
	modulate = Color(0.5, 0.5, 0.5, 1.0) if locked else Color(1, 1, 1, 1)
	if locked:
		stop_pulse()

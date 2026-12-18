extends Button
class_name StumpButton

# ============================================================
# ПЕНЁК (StumpButton)
# Звук и анимация срабатывают сразу в момент нажатия (не отпускания).
# ============================================================

const KNOCK_SOUND = preload("res://assets/sounds/lesson5/knock.mp3")

const KNOCK_DOWN_TIME := 0.1
const KNOCK_UP_TIME := 0.2
const PULSE_TIME := 0.6
const PULSE_SCALE := Vector2(1.08, 1.08)
const KNOCK_SCALE := Vector2(1.2, 0.8)
const NORMAL_SCALE := Vector2(1.0, 1.0)

var _knock_player: AudioStreamPlayer
var _knock_tween: Tween
var _pulse_tween: Tween
var _is_pulsing: bool = false


func _ready() -> void:
	# ⭐ Звук и сигнал pressed срабатывают в момент нажатия, а не отпускания
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS

	pivot_offset = size / 2.0

	# Внутренний плеер только для звука стука
	_knock_player = AudioStreamPlayer.new()
	_knock_player.stream = KNOCK_SOUND
	add_child(_knock_player)

	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)

	resized.connect(func() -> void:
		pivot_offset = size / 2.0
	)

	# ⭐ Прогреваем MP3, чтобы первый удар не запаздывал
	_warm_up_knock_sound()


# Прогрев аудио: один раз проигрываем звук в тишине и останавливаем
func _warm_up_knock_sound() -> void:
	if _knock_player == null:
		return
	_knock_player.volume_db = -80.0
	_knock_player.play()
	await get_tree().create_timer(0.05).timeout
	_knock_player.stop()
	_knock_player.volume_db = 0.0


func _on_pressed() -> void:
	if disabled:
		return

	_play_knock_sound()
	play_knock_animation()


# Мгновенный запуск звука (play() сам перезапускает с начала)
func _play_knock_sound() -> void:
	if _knock_player:
		_knock_player.play(0.0)


func play_knock_animation() -> void:
	var was_pulsing := _is_pulsing
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	if _knock_tween and _knock_tween.is_valid():
		_knock_tween.kill()

	_knock_tween = create_tween()
	_knock_tween.tween_property(self, "scale", KNOCK_SCALE, KNOCK_DOWN_TIME)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_knock_tween.tween_property(self, "scale", NORMAL_SCALE, KNOCK_UP_TIME)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_knock_tween.tween_callback(func() -> void:
		if was_pulsing and not disabled:
			start_pulse()
	)


func start_pulse() -> void:
	if disabled:
		return

	_is_pulsing = true
	stop_pulse()

	_pulse_tween = create_tween().set_loops(0)
	_pulse_tween.tween_property(self, "scale", PULSE_SCALE, PULSE_TIME)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(self, "scale", NORMAL_SCALE, PULSE_TIME)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func stop_pulse() -> void:
	_is_pulsing = false
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	scale = NORMAL_SCALE


func set_locked(locked: bool) -> void:
	disabled = locked
	modulate = Color(0.5, 0.5, 0.5, 1.0) if locked else Color(1, 1, 1, 1)
	if locked:
		stop_pulse()

extends Node2D

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var metronome: AudioStreamPlayer = $Metronome

# Персонажи на сиденье (ищем на любой глубине внутри SwingSet)
@onready var bee_tex: TextureRect = find_child("BeeTexture", true, false)
@onready var hedgehog_tex: TextureRect = find_child("HedgehogTexture", true, false)

var is_playing: bool = false
var _run_id: int = 0
var _cycle_id: int = 0
var _char_tween: Tween


func _ready() -> void:
	# На старте на качелях никого нет
	show_none()


# ============================================================
# ПЕРСОНАЖИ НА СИДЕНЬЕ: никто / ёжик / пчёлка
# ============================================================

# На качелях никого нет (оба скрыты)
func show_none() -> void:
	_kill_char_tween()
	if bee_tex:
		bee_tex.hide()
	if hedgehog_tex:
		hedgehog_tex.hide()


# На качелях только ёжик (пчёлка скрыта)
func show_hedgehog(animated: bool = true) -> void:
	await _show_only(hedgehog_tex, bee_tex, animated)


# На качелях только пчёлка (ёжик скрыт)
func show_bee(animated: bool = true) -> void:
	await _show_only(bee_tex, hedgehog_tex, animated)


func _kill_char_tween() -> void:
	if _char_tween and _char_tween.is_valid():
		_char_tween.kill()


func _show_only(show_node: TextureRect, hide_node: TextureRect, animated: bool) -> void:
	_kill_char_tween()

	# Сначала всегда прячем второго
	if hide_node:
		hide_node.hide()

	if not show_node:
		return

	show_node.show()

	if not animated:
		show_node.modulate.a = 1.0
		show_node.scale = Vector2.ONE
		return

	await get_tree().process_frame

	show_node.modulate.a = 0.0
	show_node.pivot_offset = show_node.size * 0.5
	show_node.scale = Vector2(0.85, 0.85)

	_char_tween = create_tween().set_parallel(true)
	_char_tween.tween_property(show_node, "modulate:a", 1.0, 0.25)
	_char_tween.tween_property(show_node, "scale", Vector2.ONE, 0.25)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await _char_tween.finished


# ============================================================
# СБРОС УГЛА КАЧЕЛЕЙ
# ============================================================
func reset_swing() -> void:
	var pivot := find_child("SwingPivot", true, false)
	if pivot:
		pivot.rotation = 0.0


# ============================================================
# АНИМАЦИЯ КАЧАНИЯ + МЕТРОНОМ
# ============================================================

# times — сколько раз повторить анимацию "swing"
# tick_marks — секунды от старта каждого повтора, когда щёлкает метроном
func swing_set(times: int = 1, tick_marks: Array = [1.0, 3.0]) -> void:
	if is_playing or times <= 0:
		return

	is_playing = true
	_run_id += 1
	var current_run := _run_id

	for i in range(times):
		anim.stop()
		anim.play("swing")

		_cycle_id += 1
		var current_cycle := _cycle_id

		_play_metronome_ticks(current_run, current_cycle, tick_marks)

		await anim.animation_finished

		if current_run != _run_id:
			return

	_cycle_id += 1
	is_playing = false


func _play_metronome_ticks(run_id: int, cycle_id: int, tick_marks: Array) -> void:
	var elapsed: float = 0.0

	for mark in tick_marks:
		var target_time: float = float(mark)
		var delay: float = target_time - elapsed

		if delay > 0.0:
			await get_tree().create_timer(delay).timeout

		if run_id != _run_id or cycle_id != _cycle_id:
			return

		elapsed = target_time
		metronome.play()

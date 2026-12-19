extends Node2D

# ============================================================
# СЦЕНА КАЧЕЛЕЙ (SwingSet)
# Отвечает за:
# - показ/скрытие ёжика и пчёлки на сиденье;
# - сброс угла качелей;
# - анимацию качания с повторами;
# - сигнал тиков swing_tick (для карточек и подсветки в уроке);
# - звук метронома только на заданных отметках (sound_marks);
# - кратковременную подсветку белого фона сиденья.
# ============================================================

# Сигнал тика: приходит на каждый момент из tick_marks
# cycle_idx — номер цикла (0..times-1), mark_time — секунда от старта цикла
signal swing_tick(cycle_idx: int, mark_time: float)
const TICK_SAFETY_MARGIN := 0.15

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var metronome: AudioStreamPlayer = $Metronome

@onready var bee_tex: TextureRect = find_child("BeeTexture", true, false)
@onready var hedgehog_tex: TextureRect = find_child("HedgehogTexture", true, false)

# Белый фон сиденья (Panel)
@onready var seat_panel: Panel = find_child("Panel", true, false) as Panel

# Цвета вспышки для каждого персонажа (фон по умолчанию — белый)
const FLASH_COLOR_HEDGEHOG := Color(1.0, 0.68, 0.25, 1.0) # яркий персиково-оранжевый
const FLASH_COLOR_BEE := Color(1.0, 0.86, 0.15, 1.0)      # яркий жёлтый

var is_playing: bool = false
var _run_id: int = 0
var _cycle_id: int = 0
var _char_tween: Tween
var _seat_tween: Tween


func _ready() -> void:
	show_none()


# ============================================================
# ПЕРСОНАЖИ НА СИДЕНЬЕ: никто / ёжик / пчёлка
# ============================================================

func show_none() -> void:
	_kill_char_tween()
	if bee_tex:
		bee_tex.hide()
	if hedgehog_tex:
		hedgehog_tex.hide()
	reset_seat_color()


func show_hedgehog(animated: bool = true) -> void:
	await _show_only(hedgehog_tex, bee_tex, animated)


func show_bee(animated: bool = true) -> void:
	await _show_only(bee_tex, hedgehog_tex, animated)


func _kill_char_tween() -> void:
	if _char_tween and _char_tween.is_valid():
		_char_tween.kill()


func _show_only(show_node: TextureRect, hide_node: TextureRect, animated: bool) -> void:
	_kill_char_tween()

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
# КРАТКОВРЕМЕННАЯ ПОДСВЕТКА ФОНА СИДЕНЬЯ НА ТИК
# ============================================================

# Мгновенно вспыхивает цветом персонажа и плавно возвращает белый фон
func flash_active_character(character: String) -> void:
	if not seat_panel:
		return

	if _seat_tween and _seat_tween.is_valid():
		_seat_tween.kill()

	var flash_color := Color.WHITE
	match character:
		"hedgehog":
			flash_color = FLASH_COLOR_HEDGEHOG
		"bee":
			flash_color = FLASH_COLOR_BEE

	# Вспышка: сразу красим фон, затем плавно возвращаем к белому
	seat_panel.self_modulate = flash_color

	_seat_tween = create_tween()
	_seat_tween.tween_property(seat_panel, "self_modulate", Color.WHITE, 0.35)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


# Белый фон по умолчанию (вызывается при скрытии персонажей)
func reset_seat_color() -> void:
	if not seat_panel:
		return

	if _seat_tween and _seat_tween.is_valid():
		_seat_tween.kill()

	seat_panel.self_modulate = Color.WHITE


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
# times — число циклов анимации "swing"
# tick_marks — секунды, когда летит сигнал swing_tick (для подсветки)
# sound_marks — секунды, когда должен звучать метроном (если пустой — на всех tick_marks)
func swing_set(times: int = 1, tick_marks: Array = [1.0, 3.0], sound_marks: Array = []) -> void:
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

		_play_metronome_ticks(current_run, current_cycle, i, tick_marks, sound_marks)

		await anim.animation_finished

		if current_run != _run_id:
			return

	_cycle_id += 1
	is_playing = false


func _play_metronome_ticks(
	run_id: int,
	cycle_id: int,
	cycle_idx: int,
	tick_marks: Array,
	sound_marks: Array = []
) -> void:
	# Реальное время старта цикла — чтобы задержки таймеров не накапливались
	var start_time: float = Time.get_ticks_msec() / 1000.0

	for mark in tick_marks:
		var target_time: float = float(mark)
		var now: float = Time.get_ticks_msec() / 1000.0
		var delay: float = target_time - (now - start_time)

		if delay > 0.0:
			await get_tree().create_timer(delay).timeout

		if run_id != _run_id or cycle_id != _cycle_id:
			return

		# Метроном играет либо на всех тиках (если sound_marks пуст),
		# либо только на отметках из sound_marks
		var play_metronome := sound_marks.is_empty()
		if not play_metronome:
			for sm in sound_marks:
				if is_equal_approx(float(sm), target_time):
					play_metronome = true
					break

		if play_metronome:
			metronome.play()

		print("🔔 tick: cycle=", cycle_idx, " mark=", target_time, " metro=", play_metronome)
		swing_tick.emit(cycle_idx, target_time)

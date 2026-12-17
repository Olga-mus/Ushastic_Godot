extends Node2D

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var metronome: AudioStreamPlayer = $Metronome

var is_playing: bool = false
var _run_id: int = 0
var _cycle_id: int = 0

# Проигрывает анимацию "swing" указанное число раз.
# tick_marks — моменты в секундах от старта КАЖДОГО повтора (по умолчанию 1 и 3 сек).
func swing_set(times: int = 1, tick_marks: Array = [1.0, 3.0]) -> void:
	if is_playing or times <= 0:
		return

	is_playing = true
	_run_id += 1
	var current_run := _run_id

	for i in range(times):
		anim.stop()
		anim.play("swing")

		# Новый номер цикла — старые таймеры предыдущего цикла перестанут играть
		_cycle_id += 1
		var current_cycle := _cycle_id

		# Запускаем метроном для этого повтора параллельно анимации
		_play_metronome_ticks(current_run, current_cycle, tick_marks)

		await anim.animation_finished

		# Если был запущен новый swing_set — прерываем старый цикл
		if current_run != _run_id:
			return

	# Отменяем возможные «хвосты» таймеров после окончания анимации
	_cycle_id += 1
	is_playing = false


# Проигрывает звук метронома в заданные моменты времени внутри одного повтора
func _play_metronome_ticks(run_id: int, cycle_id: int, tick_marks: Array) -> void:
	var elapsed: float = 0.0

	for mark in tick_marks:
		var target_time: float = float(mark)
		var delay: float = target_time - elapsed

		if delay > 0.0:
			await get_tree().create_timer(delay).timeout

		# Если запустили новый swing_set или начался следующий цикл — выходим
		if run_id != _run_id or cycle_id != _cycle_id:
			return

		elapsed = target_time
		metronome.play()
		

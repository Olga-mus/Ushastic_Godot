class_name MusicNotesEmitter
extends Control

# ============================================================
# ЭМИТТЕР МУЗЫКАЛЬНЫХ НОТ
# ------------------------------------------------------------
# Отдельный прозрачный слой, который:
# - растянут на весь экран (Full Rect);
# - не перехватывает мышь (MOUSE_FILTER_IGNORE);
# - пока активен, периодически выпускает нотки (♪ / ♫)
#   из указанного узла-источника (например, MusicBoxButton);
# - ноты поднимаются ВВЕРХ, покачиваются, вращаются и растворяются.
# ============================================================

const SPAWN_INTERVAL := 0.38
const LIFETIME_MIN := 1.2
const LIFETIME_MAX := 1.7
const RISE_SPEED_MIN := 85.0
const RISE_SPEED_MAX := 130.0
const SWAY_AMP_MIN := 14.0
const SWAY_AMP_MAX := 26.0
const SWAY_FREQ_MIN := 2.5
const SWAY_FREQ_MAX := 4.0

var _source: Control
var _running: bool = false


func _ready() -> void:
	# Слой не должен мешать нажатиям и должен быть поверх сцены
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 50


# Запускает выпуск нот из указанного узла
func start(source: Control) -> void:
	if source == null:
		return

	_source = source
	if _running:
		return

	_running = true
	_run_spawner()


# Останавливает появление новых нот (уже вылетевшие догорают сами)
func stop() -> void:
	_running = false


# Мгновенно удаляет все активные ноты (например, при выходе на карту)
func clear_notes() -> void:
	for child in get_children():
		child.queue_free()


func _run_spawner() -> void:
	while _running and is_inside_tree():
		_spawn_note()
		await get_tree().create_timer(SPAWN_INTERVAL).timeout


func _spawn_note() -> void:
	if _source == null or not is_instance_valid(_source):
		return

	# Точка в верхней части шкатулки с учётом её поворота во время танца
	var xform: Transform2D = _source.get_global_transform()
	var src_size: Vector2 = _source.size
	var global_pos: Vector2 = xform * Vector2(
		src_size.x * randf_range(0.35, 0.65),
		src_size.y * randf_range(0.15, 0.30)
	)

	# Перевод в локальные координаты слоя
	var local_pos: Vector2 = get_global_transform().affine_inverse() * global_pos

	var note := FlyingNote.new()
	note.setup(
		local_pos,
		randf_range(LIFETIME_MIN, LIFETIME_MAX),
		# ⭐ Положительная скорость: в _process() она вычитается из Y,
		# поэтому нота идёт ВВЕРХ (Y уменьшается)
		randf_range(RISE_SPEED_MIN, RISE_SPEED_MAX),
		randf_range(SWAY_AMP_MIN, SWAY_AMP_MAX),
		randf_range(SWAY_FREQ_MIN, SWAY_FREQ_MAX),
		randi() % 2
	)
	add_child(note)


# ============================================================
# ВНУТРЕННИЙ КЛАСС: ЛЕТЯЩАЯ НОТА
# ============================================================
class FlyingNote extends Control:
	var base_x: float = 0.0
	var start_y: float = 0.0
	var elapsed: float = 0.0
	var lifetime: float = 1.5
	var rise_speed: float = 95.0
	var sway_amp: float = 20.0
	var sway_freq: float = 3.2
	var sway_phase: float = 0.0
	var note_color: Color = Color(0.95, 0.76, 0.32, 1.0)
	var note_type: int = 0 # 0 — ♪, 1 — ♫

	func setup(
		spawn_pos: Vector2,
		p_lifetime: float,
		p_rise_speed: float,
		p_sway_amp: float,
		p_sway_freq: float,
		p_type: int
	) -> void:
		custom_minimum_size = Vector2(36, 36)
		size = Vector2(36, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

		base_x = spawn_pos.x
		start_y = spawn_pos.y
		lifetime = p_lifetime
		rise_speed = p_rise_speed
		sway_amp = p_sway_amp
		sway_freq = p_sway_freq
		sway_phase = randf() * TAU
		note_type = p_type

		var palette := [
			Color(0.96, 0.78, 0.34, 1.0),
			Color(0.90, 0.55, 0.42, 1.0),
			Color(0.75, 0.53, 0.34, 1.0),
		]
		note_color = palette[randi() % palette.size()]

		scale = Vector2(0.6, 0.6)
		pivot_offset = size / 2.0
		position = Vector2(base_x - size.x / 2.0, start_y - size.y / 2.0)

	func _process(delta: float) -> void:
		elapsed += delta
		var t: float = elapsed / maxf(lifetime, 0.01)

		if t >= 1.0:
			queue_free()
			return

		# Подъём ВВЕРХ: start_y уменьшается, так как rise_speed положительная
		var y: float = start_y - rise_speed * elapsed * (1.0 - 0.25 * t)
		# Горизонтальное покачивание
		var x: float = base_x + sin(elapsed * sway_freq + sway_phase) * sway_amp * (0.4 + 0.6 * t)

		position = Vector2(x - size.x / 2.0, y - size.y / 2.0)

		# Лёгкое вращение
		rotation = sin(elapsed * sway_freq * 0.7 + sway_phase) * 0.25

		# Масштаб: появление -> рост -> плавное уменьшение
		var s: float
		if t < 0.2:
			s = lerpf(0.4, 1.05, t / 0.2)
		else:
			s = lerpf(1.05, 0.75, (t - 0.2) / 0.8)
		scale = Vector2(s, s)

		# Прозрачность
		if t < 0.55:
			modulate.a = 1.0
		else:
			modulate.a = clampf(1.0 - (t - 0.55) / 0.45, 0.0, 1.0)

		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		if note_type == 0:
			_draw_single_note(c)
		else:
			_draw_double_note(c)

	func _draw_single_note(center: Vector2) -> void:
		var shadow_color := Color(0.25, 0.15, 0.1, 0.35)
		var main_color := note_color

		draw_set_transform(center + Vector2(-6, 9), 0.35, Vector2(1.15, 0.85))
		draw_circle(Vector2.ZERO, 9.0, shadow_color)
		draw_circle(Vector2.ZERO, 7.5, main_color)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var stem_bottom := center + Vector2(1, 8)
		var stem_top := center + Vector2(1, -14)
		draw_line(stem_bottom, stem_top, shadow_color, 4.5, true)
		draw_line(stem_bottom, stem_top, main_color, 2.8, true)

		var flag_points := PackedVector2Array([
			stem_top,
			stem_top + Vector2(10, 4),
			stem_top + Vector2(11, 11),
			stem_top + Vector2(7, 9),
		])
		draw_polyline(flag_points, main_color, 2.8, true)

	func _draw_double_note(center: Vector2) -> void:
		var shadow_color := Color(0.25, 0.15, 0.1, 0.35)
		var main_color := note_color

		for offset in [Vector2(-11, 9), Vector2(7, 7)]:
			draw_set_transform(center + offset, 0.35, Vector2(1.1, 0.82))
			draw_circle(Vector2.ZERO, 8.0, shadow_color)
			draw_circle(Vector2.ZERO, 6.8, main_color)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		var left_bottom := center + Vector2(-4, 8)
		var left_top := center + Vector2(-4, -14)
		var right_bottom := center + Vector2(14, 6)
		var right_top := center + Vector2(14, -16)

		draw_line(left_bottom, left_top, shadow_color, 4.2, true)
		draw_line(left_bottom, left_top, main_color, 2.6, true)
		draw_line(right_bottom, right_top, shadow_color, 4.2, true)
		draw_line(right_bottom, right_top, main_color, 2.6, true)

		draw_line(left_top, right_top, shadow_color, 5.0, true)
		draw_line(left_top, right_top, main_color, 3.2, true)

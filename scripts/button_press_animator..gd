class_name ButtonPressAnimator
extends RefCounted

# ============================================================
# АНИМАТОР НАЖАТИЯ КНОПОК
# ------------------------------------------------------------
# Утилита, которая вешает на любую BaseButton анимацию сжатия:
# - при button_down кнопка плавно сжимается;
# - при button_up пружинисто возвращается к 1.0;
# - для кнопок с опорой снизу (например, шкатулка) pivot_offset
#   ставится в нижний центр, иначе — в центр кнопки.
# ============================================================

const DEFAULT_PRESS_SCALE := Vector2(0.88, 0.88)
const DEFAULT_DOWN_TIME := 0.08
const DEFAULT_UP_TIME := 0.16

const META_TWEEN := "_press_anim_tween"
const META_ATTACHED := "_press_anim_attached"


# Подключает анимацию нажатия к кнопке
static func attach(
	btn: BaseButton,
	press_scale: Vector2 = DEFAULT_PRESS_SCALE,
	down_time: float = DEFAULT_DOWN_TIME,
	up_time: float = DEFAULT_UP_TIME,
	bottom_pivot: bool = false
) -> void:
	if btn == null:
		return

	# Защита от повторного attach (чтобы не дублировать подключения)
	if btn.has_meta(META_ATTACHED):
		return
	btn.set_meta(META_ATTACHED, true)

	# Для мобильных: срабатывание в момент касания, а не отпускания
	btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS

	# Функция обновления pivot_offset (центр или нижний центр)
	var update_pivot := func() -> void:
		if bottom_pivot:
			btn.pivot_offset = Vector2(btn.size.x * 0.5, btn.size.y)
		else:
			btn.pivot_offset = btn.size / 2.0

	update_pivot.call()
	btn.resized.connect(update_pivot)

	# Сжатие при касании
	var on_down := func() -> void:
		if btn.disabled:
			return
		_animate_scale(btn, press_scale, down_time, Tween.TRANS_SINE, Tween.EASE_OUT)

	# Пружинистый возврат при отпускании
	var on_up := func() -> void:
		_animate_scale(btn, Vector2.ONE, up_time, Tween.TRANS_BACK, Tween.EASE_OUT)

	if not btn.button_down.is_connected(on_down):
		btn.button_down.connect(on_down)
	if not btn.button_up.is_connected(on_up):
		btn.button_up.connect(on_up)


# Внутренняя анимация масштаба с безопасной проверкой метаданных
static func _animate_scale(
	btn: Control,
	target_scale: Vector2,
	duration: float,
	trans: Tween.TransitionType,
	ease_type: Tween.EaseType
) -> void:
	# ⭐ Проверяем наличие метаданных через has_meta(), чтобы не было C++ ошибки
	if btn.has_meta(META_TWEEN):
		var prev = btn.get_meta(META_TWEEN)
		if prev is Tween and prev.is_valid():
			prev.kill()

	var tween := btn.create_tween()
	btn.set_meta(META_TWEEN, tween)

	tween.tween_property(btn, "scale", target_scale, duration)\
		.set_trans(trans).set_ease(ease_type)

	tween.tween_callback(func() -> void:
		# Удаляем meta только если она всё ещё указывает на этот tween
		if btn.has_meta(META_TWEEN) and btn.get_meta(META_TWEEN) == tween:
			btn.remove_meta(META_TWEEN)
	)

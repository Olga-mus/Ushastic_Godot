extends Control

var finger_tween: Tween      # Текущий твин анимации пальца
var base_y: float            # Исходная Y-позиция пальца

func _ready() -> void:
	hide()                   # Палец изначально скрыт
	base_y = position.y      # Запоминаем стартовую позицию для возврата


# ⭐ ЁЖИК: 1 медленный удар раз в 2 секунды
# Полный цикл: 1.0 сек вниз (касание на 1.0 сек) + 1.0 сек вверх = 2.0 сек
func show_single_knock(hide_at_end: bool = true) -> void:
	show()
	position.y = base_y

	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()

	finger_tween = create_tween()

	# Удар вниз (1.0 сек)
	finger_tween.tween_property(self, "position:y", base_y + 40, 1.0)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# Возврат вверх (1.0 сек) — итого 2.0 сек
	finger_tween.tween_property(self, "position:y", base_y, 1.0)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if hide_at_end:
		finger_tween.tween_callback(hide)

	await finger_tween.finished


# ⭐ ПЧЁЛКА: 1 удар в секунду (за 2 секунды — 2 удара)
# Каждый удар: 0.5 сек вниз + 0.5 сек вверх = 1.0 сек
func show_bee_knock(hide_at_end: bool = true) -> void:
	show()
	position.y = base_y

	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()

	finger_tween = create_tween()

	# 2 цикла по 1 секунде = 2 удара за 2 секунды
	for i in range(2):
		# Удар вниз (0.5 сек)
		finger_tween.tween_property(self, "position:y", base_y + 40, 0.5)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		# Возврат вверх (0.5 сек)
		finger_tween.tween_property(self, "position:y", base_y, 0.5)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if hide_at_end:
		finger_tween.tween_callback(hide)

	await finger_tween.finished


# Совместимость, если старое имя вызывается из других мест
func show_double_knock(hide_at_end: bool = true) -> void:
	await show_bee_knock(hide_at_end)


# ⭐ Принудительно скрывает палец
func hide_hint() -> void:
	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()
	position.y = base_y
	hide()

extends Control

var finger_tween: Tween      # Текущий твин анимации пальца
var base_y: float            # Исходная Y-позиция пальца (запоминаем при старте)

func _ready() -> void:
	hide()                   # Палец изначально скрыт
	base_y = position.y      # Запоминаем стартовую позицию для возврата

# ⭐ Показывает палец с ОДНИМ медленным ударом (для ёжика)
# Параметр hide_at_end:
#   true  — спрятать палец по завершении анимации (по умолчанию, одиночный вызов)
#   false — оставить палец видимым (когда дальше идёт следующая карточка)
func show_single_knock(hide_at_end: bool = true):
	show()                   # Показываем палец
	position.y = base_y      # Возвращаем в исходную позицию

	# Если предыдущая анимация ещё идёт — убиваем её
	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()

	finger_tween = create_tween()
	# Удар вниз (0.4 сек, плавное ускорение)
	finger_tween.tween_property(self, "position:y", base_y + 40, 0.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	# Возврат вверх (0.4 сек, плавное замедление)
	finger_tween.tween_property(self, "position:y", base_y - 10, 0.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Прячем палец ТОЛЬКО если это последняя карточка в последовательности
	if hide_at_end:
		finger_tween.tween_callback(hide)

# ⭐ Показывает палец с ДВУМЯ быстрыми ударами (для пчёлки)
# Параметр hide_at_end работает так же, как в show_single_knock()
func show_double_knock(hide_at_end: bool = true):
	show()
	position.y = base_y

	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()

	finger_tween = create_tween()

	# --- Первый удар ---
	finger_tween.tween_property(self, "position:y", base_y + 40, 0.12)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	finger_tween.tween_property(self, "position:y", base_y - 10, 0.12)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Короткая пауза между ударами
	finger_tween.tween_interval(0.08)

	# --- Второй удар ---
	finger_tween.tween_property(self, "position:y", base_y + 40, 0.12)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	finger_tween.tween_property(self, "position:y", base_y - 10, 0.12)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Прячем палец ТОЛЬКО если это последняя карточка
	if hide_at_end:
		finger_tween.tween_callback(hide)

# ⭐ Принудительно скрывает палец (например, при сбросе/прерывании)
func hide_hint():
	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()   # Останавливаем анимацию
	position.y = base_y       # Возвращаем в исходную позицию
	hide()                    # Скрываем

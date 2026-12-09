extends Control

var finger_tween: Tween
var base_y: float

func _ready() -> void:
	hide() 
	base_y = position.y 

# ⭐ Показывает палец с ОДНИМ медленным ударом
func show_single_knock():
	show()
	position.y = base_y 
	
	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()
		
	finger_tween = create_tween()
	# ⭐ Увеличили время с 0.15 до 0.4, а глубину с 30 до 40
	finger_tween.tween_property(self, "position:y", base_y + 40, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	finger_tween.tween_property(self, "position:y", base_y - 10, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# В конце анимации сразу прячем палец
	finger_tween.tween_callback(hide) 

# ⭐ Показывает палец с ДВУМЯ медленными ударами
# ⭐ Показывает палец с ДВУМЯ быстрыми ударами (в темпе пчелки)
func show_double_knock():
	show()
	position.y = base_y 
	
	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()
		
	finger_tween = create_tween()
	
	# Первый удар (быстрый: 0.12 сек вниз, 0.12 сек вверх)
	finger_tween.tween_property(self, "position:y", base_y + 40, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	finger_tween.tween_property(self, "position:y", base_y - 10, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# ⭐ Пауза между ударами (очень короткая: 0.08 сек)
	finger_tween.tween_interval(0.08)
	
	# Второй удар (быстрый: 0.12 сек вниз, 0.12 сек вверх)
	finger_tween.tween_property(self, "position:y", base_y + 40, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	finger_tween.tween_property(self, "position:y", base_y - 10, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# В конце анимации сразу прячем палец
	finger_tween.tween_callback(hide)

# ⭐ Скрывает палец (если нужно прервать анимацию)
func hide_hint():
	if finger_tween and finger_tween.is_valid():
		finger_tween.kill()
	position.y = base_y
	hide()

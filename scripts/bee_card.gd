extends PanelContainer # Убедитесь, что тут правильный тип узла

@onready var bee_one = $MarginContainer/HBoxContainer/VBoxContainer
@onready var bee_two = $MarginContainer/HBoxContainer/VBoxContainer2

# ⭐ НОВАЯ ФУНКЦИЯ: Анимирует пчелок по очереди
func animate_bees(total_duration: float):
	var half_time = total_duration / 2.0 # Делим время звука пополам
	
	# --- ПЕРВАЯ ПЧЕЛКА ---
	bee_one.pivot_offset = bee_one.size / 2
	var tween1 = create_tween()
	# Быстро увеличиваем (за 20% от половины времени)
	tween1.tween_property(bee_one, "scale", Vector2(1.4, 1.4), half_time * 0.2)
	# Плавно возвращаем (за оставшиеся 80% времени)
	tween1.tween_property(bee_one, "scale", Vector2(1.0, 1.0), half_time * 0.8)
	
	# Ждем ровно половину времени звука
	await get_tree().create_timer(half_time).timeout
	
	# --- ВТОРАЯ ПЧЕЛКА ---
	bee_two.pivot_offset = bee_two.size / 2
	var tween2 = create_tween()
	tween2.tween_property(bee_two, "scale", Vector2(1.4, 1.4), half_time * 0.2)
	tween2.tween_property(bee_two, "scale", Vector2(1.0, 1.0), half_time * 0.8)

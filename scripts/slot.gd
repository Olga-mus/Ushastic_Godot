extends Panel

var current_card = null # Ссылка на карточку, которая лежит в слоте

# 1. МОЖНО ЛИ БРОСИТЬ?
func _can_drop_data(at_position, data) -> bool:
	# Добавим отладочный вывод, чтобы видеть, срабатывает ли функция
	print("Проверка на слот: ", data)
	return typeof(data) == TYPE_DICTIONARY and data.has("type")

# 2. ЧТО ДЕЛАТЬ, КОГДА БРОСИЛИ?
func _drop_data(_at_position, data):
	print("Карточка брошена в слот!")
	
	# Удаляем старую карточку, если она там была
	if current_card:
		current_card.queue_free()
		current_card = null
		
	# Берем карточку из данных
	current_card = data["card"]
	add_child(current_card)
	
	# ⭐ НОВАЯ ЛОГИКА: Пропорционально уменьшаем и центрируем
	var max_scale = 0.8 # Карточка займет 80% от размера слота
	
	# Узнаем, во сколько раз нужно уменьшить карточку, чтобы она влезла в слот
	var scale_x = (size.x * max_scale) / current_card.size.x
	var scale_y = (size.y * max_scale) / current_card.size.y
	var final_scale = min(scale_x, scale_y) # Берем меньшее значение для сохранения пропорций
	
	# Применяем масштаб
	current_card.scale = Vector2(final_scale, final_scale)
	
	# ⭐ Центрируем карточку с учетом нового масштаба
	current_card.position = (size - (current_card.size * final_scale)) / 2

extends PanelContainer

# ⭐ 1. ДОБАВЛЯЕМ ПЕРЕМЕННЫЕ ДЛЯ ПЕРЕТАСКИВАНИЯ
@export var card_type: String = "bee" # Тип карточки для проверки ответов

@onready var bee_one = $MarginContainer/HBoxContainer/VBoxContainer
@onready var bee_two = $MarginContainer/HBoxContainer/VBoxContainer2
@onready var bee: PanelContainer = $"."
var can_drag: bool = false # Флаг: можно ли сейчас тащить карточку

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


# ⭐ 3. НОВАЯ ФУНКЦИЯ: Логика перетаскивания (Drag & Drop)
func _get_drag_data(_at_position):
	# Если карточка заблокирована — ничего не тащим
	if not can_drag:
		return null
		
	# Создаем "призрак" карточки, который летит за мышкой/пальцем
	var preview = duplicate()
	preview.modulate.a = 0.5
	set_drag_preview(preview)
	
	# Создаем копию карточки, которую бросим в слот
	var new_card = duplicate()
	new_card.mouse_filter = Control.MOUSE_FILTER_IGNORE 
	
	# Передаем данные в слот
	return {
		"type": card_type,
		"card": new_card 
	}

func _ready() -> void:
	pass 

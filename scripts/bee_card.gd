extends PanelContainer

# ⭐ 1. ДОБАВЛЯЕМ ПЕРЕМЕННЫЕ ДЛЯ ПЕРЕТАСКИВАНИЯ
@export var card_type: String = "bee" # Тип карточки для проверки ответов
var can_drag: bool = false # Флаг: можно ли сейчас тащить карточку

#@onready var hedgehog: VBoxContainer = $MarginContainer/VBoxContainer
@onready var bee: PanelContainer = $"."

# ⭐ 2. НОВАЯ ФУНКЦИЯ: Плавная пульсация ТОЛЬКО ежика
func animate_hedgehog(total_duration: float):
	bee.pivot_offset = bee.size / 2
	
	var tween = create_tween()
	
	tween.tween_property(bee, "scale", Vector2(1.2, 1.2), total_duration * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		
	tween.tween_property(bee, "scale", Vector2(1.0, 1.0), total_duration * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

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

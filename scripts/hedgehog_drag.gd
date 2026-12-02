extends PanelContainer

@export var card_type: String = "hedgehog"
var can_drag: bool = false

func _get_drag_data(_at_position):
	# 1. Создаем "призрак" для визуала
	var preview = duplicate()
	preview.modulate.a = 0.5
	set_drag_preview(preview)
	
	# ⭐ 2. Создаем НОВУЮ копию карточки, которую бросим в слот
	var new_card = duplicate()
	new_card.mouse_filter = Control.MOUSE_FILTER_IGNORE # Чтобы она не мешала
	new_card.show() # На всякий случай
	
	# 3. Возвращаем данные с карточкой внутри
	return {
		"type": card_type,
		"card": new_card
	}

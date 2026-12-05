extends Control

@onready var white_keys = $WhiteKeys

# ⭐ Настройки цветов (можно менять по вкусу)
# ⭐ Мягкий коричневый (как какао) и мягкий желтый (как сливочное масло)
const COLOR_LOW = Color("#B07D5B")  
const COLOR_HIGH = Color("#F4D35E") 

func _ready():
	apply_gradient_to_keys()

func apply_gradient_to_keys():
	var total_keys = white_keys.get_child_count()
	
	for i in range(total_keys):
		var key = white_keys.get_child(i)
		
		# Вычисляем "вес" клавиши от 0.0 (левая) до 1.0 (правая)
		var weight = float(i) / float(total_keys - 1)
		
		# Смешиваем цвета
		var target_color = COLOR_LOW.lerp(COLOR_HIGH, weight)
		
		# Красим клавишу (так как картинка белая, modulate работает идеально)
		key.modulate = target_color

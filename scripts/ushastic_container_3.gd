extends Control

@onready var ushastik = $Ushastic
@onready var ushastic_container: Control = $"."

func _ready():
	# Ждем, пока интерфейс рассчитает размеры
	await get_tree().process_frame
	# Ставим Ушастика ровно в центр контейнера
	ushastik.position = Vector2(size.x / 2, size.y)

func ushastic_move_left():
		# Снимаем растяжение и прижимаем контейнер к левому краю
	var ushastic = ushastic_container.get_node("Ushastic")
	var persons_container = ushastic_container.get_parent() # Весь горизонтальный контейнер во всю ширину
	
		# Вычисляем точку у левого края: начало контейнера + 12% от его полной ширины
	var target_global_x = persons_container.global_position.x + (persons_container.size.x * 0.12)
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(ushastic, "global_position:x", target_global_x, 0.5)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(ushastic, "scale", Vector2(0.5, 0.5), 0.5)\
		.set_trans(Tween.TRANS_SINE)\
		.set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	
	

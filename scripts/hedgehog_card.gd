extends PanelContainer

@onready var hedgehog: VBoxContainer = $MarginContainer/VBoxContainer

# ⭐ НОВАЯ ФУНКЦИЯ: Плавная пульсация ТОЛЬКО ежика
func animate_hedgehog(total_duration: float):
	# Ставим точку роста в центр КАРТИНКИ ежика, а не всей карточки
	hedgehog.pivot_offset = hedgehog.size / 2
	
	var tween = create_tween()
	
	# Плавно увеличиваем ежика (за первую половину звука)
	tween.tween_property(hedgehog, "scale", Vector2(1.2, 1.2), total_duration * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		
	# Плавно возвращаем обратно (за вторую половину звука)
	tween.tween_property(hedgehog, "scale", Vector2(1.0, 1.0), total_duration * 0.5)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

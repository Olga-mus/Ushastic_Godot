extends PanelContainer

# ⭐ Переменные для перетаскивания (3 урок)
@export var card_type: String = "bee"
var can_drag: bool = false

# Две пчелы внутри карточки
@onready var bee_one = $MarginContainer/HBoxContainer/VBoxContainer
@onready var bee_two = $MarginContainer/HBoxContainer/VBoxContainer2
@onready var bee: PanelContainer = $"."

var _tween1: Tween
var _tween2: Tween


func _ready() -> void:
	pass


# ⭐ Анимация двух пчёл по очереди за total_duration секунд.
# Используется и в 3 уроке (длина звука taka), и в 7 уроке (2.0 сек).
func animate_bees(total_duration: float) -> void:
	if _tween1 and _tween1.is_valid():
		_tween1.kill()
	if _tween2 and _tween2.is_valid():
		_tween2.kill()

	var half_time: float = total_duration / 2.0

	# --- ПЕРВАЯ ПЧЕЛКА ---
	bee_one.pivot_offset = bee_one.size / 2.0
	_tween1 = create_tween()
	_tween1.tween_property(bee_one, "scale", Vector2(1.4, 1.4), half_time * 0.2)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween1.tween_property(bee_one, "scale", Vector2(1.0, 1.0), half_time * 0.8)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# Ждём ровно половину времени (при 2.0 сек — 1.0 сек)
	await _tween1.finished

	# Если за это время карточку сбросили/скрыли — выходим
	if not is_inside_tree() or not visible:
		return

	# --- ВТОРАЯ ПЧЕЛКА ---
	bee_two.pivot_offset = bee_two.size / 2.0
	_tween2 = create_tween()
	_tween2.tween_property(bee_two, "scale", Vector2(1.4, 1.4), half_time * 0.2)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween2.tween_property(bee_two, "scale", Vector2(1.0, 1.0), half_time * 0.8)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


# Сброс обеих пчёл в исходный размер (используется в 7 уроке)
func reset_bees() -> void:
	if _tween1 and _tween1.is_valid():
		_tween1.kill()
	if _tween2 and _tween2.is_valid():
		_tween2.kill()

	if bee_one:
		bee_one.scale = Vector2.ONE
	if bee_two:
		bee_two.scale = Vector2.ONE


# Drag & Drop (как в 3 уроке; в 7 уроке просто не включается can_drag)
func _get_drag_data(_at_position):
	if not can_drag:
		return null

	var preview = duplicate()
	preview.modulate.a = 0.5
	set_drag_preview(preview)

	var new_card = duplicate()
	new_card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	return {
		"type": card_type,
		"card": new_card
	}

extends PanelContainer

@export var card_type: String = "bee"

@onready var bee_one = $MarginContainer/HBoxContainer/VBoxContainer
@onready var bee_two = $MarginContainer/HBoxContainer/VBoxContainer2
@onready var bee: PanelContainer = $"."

var can_drag: bool = false
var _tween_one: Tween
var _tween_two: Tween


func _ready() -> void:
	pass


# ⭐ Пульсирует только одну пчёлку (0 — первая, 1 — вторая)
func animate_single_bee(bee_index: int, total_duration: float = 0.4) -> void:
	var target: Control = bee_one if bee_index == 0 else bee_two
	if not target:
		return

	var tween_ref: Tween = _tween_one if bee_index == 0 else _tween_two
	if tween_ref and tween_ref.is_valid():
		tween_ref.kill()

	target.pivot_offset = target.size / 2.0

	var tween := create_tween()
	if bee_index == 0:
		_tween_one = tween
	else:
		_tween_two = tween

	# Быстрое увеличение и плавный возврат
	tween.tween_property(target, "scale", Vector2(1.4, 1.4), total_duration * 0.35)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", Vector2(1.0, 1.0), total_duration * 0.65)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


# ⭐ Сброс обеих пчёлок в исходное состояние
func reset_visual() -> void:
	if _tween_one and _tween_one.is_valid():
		_tween_one.kill()
	if _tween_two and _tween_two.is_valid():
		_tween_two.kill()

	if bee_one:
		bee_one.scale = Vector2.ONE
	if bee_two:
		bee_two.scale = Vector2.ONE

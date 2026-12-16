extends Node2D

@onready var anim: AnimationPlayer = $AnimationPlayer
var is_playing: bool = false
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Проигрывает анимацию "swing" указанное количество раз
func swing_set(times: int = 1) -> void:
	if is_playing or times <= 0:
		return

	is_playing = true

	for i in range(times):
		anim.stop()
		anim.play("swing")
		await anim.animation_finished

	is_playing = false

extends TextureButton

signal key_pressed(note_name)
signal play_sound_requested(sound_stream)

@export var note_sound: AudioStream 
var is_locked: bool = false # ⭐ Новый флаг

func _ready():
	pivot_offset = size / 2.0
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)

func _on_button_down():
	pivot_offset = size / 2.0
	
	# ⭐ Если клавиша заблокирована — просто делаем "брык" и выходим
	if is_locked:
		var tween_locked = create_tween()
		tween_locked.tween_property(self, "position:x", position.x + 5, 0.05)
		tween_locked.tween_property(self, "position:x", position.x, 0.05)
		return # Не отправляем сигнал нажатия!
		
	# Если разблокирована — играем как обычно
	emit_signal("key_pressed", str(name))
	emit_signal("play_sound_requested", note_sound)
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.95, 0.95), 0.05)\
		.set_trans(Tween.TRANS_SINE)

func _on_button_up():
	# ⭐ Убираем проверку is_locked! Клавиша должна вернуться в размер в любом случае.
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# ⭐ На всякий случай сбрасываем позицию по X (если она дернулась при блокировке)
	position.x = round(position.x)

extends TextureButton

# ⭐ Сигналы: сообщаем главному скрипту, что клавишу нажали
signal key_pressed(note_name)
signal play_sound_requested(sound_stream) # ⭐ Новый сигнал для звука

@export var note_sound: AudioStream 

func _ready():
	pivot_offset = size / 2.0
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)

func _on_button_down():
	pivot_offset = size / 2.0
	
	# ⭐ Отправляем сигналы наверх (в главный скрипт)
	emit_signal("key_pressed", str(name))
	emit_signal("play_sound_requested", note_sound)
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.95, 0.95), 0.05)\
		.set_trans(Tween.TRANS_SINE)

func _on_button_up():
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

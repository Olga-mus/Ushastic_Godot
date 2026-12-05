extends TextureButton

# ⭐ В инспекторе для каждой клавиши укажите её звук!
@export var note_sound: AudioStream 

var audio_player: AudioStreamPlayer

func _ready():
	# Создаем плеер для каждой клавиши отдельно (чтобы можно было играть аккорды)
	audio_player = AudioStreamPlayer.new()
	audio_player.stream = note_sound
	add_child(audio_player)
	
	# Для анимации нажатия
	pivot_offset = size / 2.0
	
	# Подключаем кнопку
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)

func _on_button_down():
	# ⭐ Обновляем точку сжатия ПЕРЕД каждым нажатием, чтобы избежать сдвигов
	pivot_offset = size / 2.0
	
	if audio_player.stream:
		audio_player.play()
	
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.95, 0.95), 0.05)\
		.set_trans(Tween.TRANS_SINE)

func _on_button_up():
	# Возвращаем клавишу обратно
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

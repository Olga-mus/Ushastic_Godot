extends PanelContainer
@onready var clap_player: AnimationPlayer = $ClapPlayer

func play_clap_da():
	# Запускаем анимацию 
	clap_player.stop()
	play_clap_da_times(1)
	await clap_player.animation_finished

# Универсальная функция для повтора анимации нужное количество раз
func play_clap_da_times(count: int):
	for i in range(count):
		clap_player.play("clap_da")
		await clap_player.animation_finished
		
func play_clap_taka():
	# Запускаем анимацию 
	clap_player.stop()
	await play_clap_taka_times(2)

# Универсальная функция для повтора анимации нужное количество раз
func play_clap_taka_times(count: int):
	for i in range(count):
		clap_player.play("clap_taka")
		await clap_player.animation_finished
		
	
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

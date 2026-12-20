extends Node
class_name LessonProgress

# ============================================================
# ОБЩИЙ КОМПОНЕНТ ПРОГРЕССА УРОКА
# Морковки, реакция на верный/неверный ответ, победа, конфетти.
# Урок сам создаёт его в _ready() и вызывает setup(self).
# ============================================================

signal victory_finished # когда отгремели конфетти, фанфары и hoorayRu

const MAX_CARROWS := 3

const BODY_EMPTY_COLOR := Color(1.0, 0.6, 0.0, 0.3)
const TAIL_EMPTY_COLOR := Color(0.2, 0.8, 0.2, 0.3)
const BODY_FILLED_COLOR := Color(1.0, 0.6, 0.0, 1.0)
const TAIL_FILLED_COLOR := Color(0.2, 0.8, 0.2, 1.0)

var carrots: Array[Node] = []
var ushastic: Node2D
var voice_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var victory_player: AudioStreamPlayer
var confetti_particles: Node

var default_sfx_stream: AudioStream
var carrots_collected: int = 0
var is_victory_triggered: bool = false


# Вызывается из _ready() урока
func setup(lesson_root: Node) -> void:
	# Морковки ищем по именам Carrot1..Carrot3 на любой глубине
	carrots.clear()
	for i in range(1, 4):
		var carrot := lesson_root.find_child("Carrot%d" % i, true, false)
		if carrot:
			carrots.append(carrot)

	ushastic = lesson_root.find_child("Ushastic", true, false) as Node2D
	voice_player = lesson_root.find_child("VoicePlayer", true, false) as AudioStreamPlayer
	sfx_player = lesson_root.find_child("SfxPlayer", true, false) as AudioStreamPlayer
	victory_player = lesson_root.find_child("Victory", true, false) as AudioStreamPlayer
	confetti_particles = lesson_root.find_child("ConfettiParticles", true, false)

	if sfx_player:
		default_sfx_stream = sfx_player.stream

	reset()


# Сброс прогресса (при старте урока или повторном запуске)
func reset() -> void:
	carrots_collected = 0
	is_victory_triggered = false

	for carrot in carrots:
		if carrot:
			carrot.get_node("body").modulate = BODY_EMPTY_COLOR
			carrot.get_node("tail").modulate = TAIL_EMPTY_COLOR

	if confetti_particles:
		confetti_particles.emitting = false


# Реакция на верный ответ:
# Ушастик прыгает, звучит successRu.mp3, закрашивается морковка.
func on_correct_answer() -> void:
	if ushastic and ushastic.has_method("jump_ushastic"):
		ushastic.jump_ushastic()

	await _play_common_voice("successRu.mp3")
	color_next_carrot()


# Реакция на неверный ответ:
# Ушастик грустит, звучит failRu.mp3.
# Специфику (повторить звук/задание) урок делает сам после await.
func on_wrong_answer() -> void:
	if ushastic and ushastic.has_method("play_fail"):
		ushastic.play_fail()

	await _play_common_voice("failRu.mp3")


func color_next_carrot() -> void:
	if carrots_collected >= carrots.size():
		return

	var carrot := carrots[carrots_collected]
	carrot.get_node("body").modulate = BODY_FILLED_COLOR
	carrot.get_node("tail").modulate = TAIL_FILLED_COLOR
	animate_carrot_pop(carrot)

	carrots_collected += 1
	print("Закрашено морковок: ", carrots_collected)


func animate_carrot_pop(carrot_node: Control) -> void:
	if sfx_player and default_sfx_stream:
		sfx_player.stream = default_sfx_stream
		sfx_player.play()

	carrot_node.pivot_offset = carrot_node.size / 2.0
	var tween := create_tween()
	tween.tween_property(carrot_node, "scale", Vector2(1.2, 1.2), 0.15)\
		.set_trans(Tween.TRANS_SINE)
	tween.tween_property(carrot_node, "scale", Vector2(1.0, 1.0), 0.25)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_all_carrots_collected() -> bool:
	return carrots_collected >= min(carrots.size(), MAX_CARROWS)


# Праздник: конфетти + фанфары + hoorayRu.mp3
func trigger_victory() -> void:
	if is_victory_triggered:
		return
	is_victory_triggered = true

	if confetti_particles:
		confetti_particles.emitting = true

	if ushastic and ushastic.has_method("jump_ushastic"):
		ushastic.jump_ushastic()

	if victory_player:
		victory_player.play()
		await victory_player.finished

	await get_tree().create_timer(1.5).timeout
	await _play_common_voice("hoorayRu.mp3")
	await _play_common_voice("freeRu.mp3")


	victory_finished.emit()


# Общая реплика из папки lesson1
func _play_common_voice(file_name: String) -> void:
	if not voice_player:
		return

	var path := "res://assets/sounds/lesson1/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished

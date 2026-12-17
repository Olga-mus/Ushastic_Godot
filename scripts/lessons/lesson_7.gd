extends Control

@onready var start_button: Button = $MarginContainer/CustomButtom
@onready var ushastic: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/UshasticContainer/Ushastic
@onready var swing_set: Node2D = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/SwingSet
@onready var stump_button: Button = $MarginContainer/VBoxContainer/PersonsContainer/StumpButton
@onready var voice_player: AudioStreamPlayer = $VoicePlayer
@onready var cards_container_v_box: VBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox
@onready var cards_container_h_box: HBoxContainer = $MarginContainer/VBoxContainer/PersonsContainer/CardsContainerVBox/CardsContainerHBox
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer

@onready var hedgehog_cards: Array[Control] = [
	cards_container_h_box.get_node("Hedgehog_Card_Container"),
	cards_container_h_box.get_node("Hedgehog_Card_Container2"),
	cards_container_h_box.get_node("Hedgehog_Card_Container3"),
	cards_container_h_box.get_node("Hedgehog_Card_Container4"),
]

var _card_tweens: Dictionary = {}
var pulse_enabled: bool = false

func _ready() -> void:
	cards_container_v_box.hide()
	swing_set.hide()
	stump_button.hide()

	swing_set.show_none()
	hide_all_cards()

	# Подключаемся к сигналу через connect со строковым именем —
	# это работает, даже если переменная типизирована как Node2D
	if not swing_set.is_connected("swing_tick", _on_swing_tick):
		swing_set.connect("swing_tick", _on_swing_tick)

	if not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)


func _on_start_button_pressed() -> void:
	print("--- Нажата кнопка Начать (урок 7) ---")
	start_button.hide()

	await play_ushastik_voice("greetingRu.mp3")

	show_elements_smoothly()

	swing_set.show_none()
	swing_set.reset_swing()

	await play_ushastik_voice("watchSwingRu.mp3")
	await swing_set.swing_set(2)

	await play_ushastik_voice("hedgehogSwingRu.mp3")

	await swing_set.show_hedgehog()
	show_cards_group("hedgehog")

	# Сначала просто качаем качели 2 цикла — без мигания карточек
	pulse_enabled = false
	await swing_set.swing_set(2)

	# Затем ещё 2 цикла — с миганием: 4 тика = 4 карточки ёжиков
	pulse_enabled = true
	await swing_set.swing_set(2)
	pulse_enabled = false


func _on_swing_tick(cycle_idx: int, mark_time: float) -> void:
	print("➡ _on_swing_tick: cycle_idx=", cycle_idx, " mark=", mark_time)

	if not pulse_enabled:
		return

	# 1.0 сек -> первый тик в цикле (0), 3.0 сек -> второй (1)
	var sub_idx := 0 if is_equal_approx(mark_time, 1.0) else 1

	# Общий номер карточки: 0, 1, 2, 3
	var card_idx := cycle_idx * 2 + sub_idx

	if card_idx < 0 or card_idx >= hedgehog_cards.size():
		return

	var card := hedgehog_cards[card_idx]
	print("   пульсирует карточка #", card_idx + 1, ": ", card.name)

	if card and card.visible:
		play_da_sound()
		pulse_card(card)


func pulse_card(card: Control) -> void:
	var id := card.get_instance_id()
	if _card_tweens.has(id) and _card_tweens[id] and _card_tweens[id].is_valid():
		_card_tweens[id].kill()

	card.pivot_offset = card.size * 0.5
	card.z_index = 1

	# Делаем карточку чуть больше и ярче
	card.scale = Vector2(1.2, 1.2)
	card.modulate = Color(1.25, 1.25, 1.25, 1.0)

	var tween := create_tween()
	_card_tweens[id] = tween

	tween.set_parallel(true)
	tween.tween_property(card, "scale", Vector2(1.0, 1.0), 0.35)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.35)

	tween.chain().tween_callback(func() -> void:
		card.z_index = 0
	)


func show_elements_smoothly() -> void:
	ushastic.show()
	swing_set.show()
	stump_button.show()
	cards_container_v_box.show()

	cards_container_h_box.modulate.a = 0.0
	ushastic.modulate.a = 0.0
	swing_set.modulate.a = 0.0
	stump_button.modulate.a = 0.0

	ushastic.scale = Vector2(0.5, 0.5)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(ushastic, "modulate:a", 1.0, 0.4)
	tween.tween_property(swing_set, "modulate:a", 1.0, 0.4)
	tween.tween_property(stump_button, "modulate:a", 1.0, 0.4)


func hide_all_cards() -> void:
	cards_container_h_box.modulate.a = 0.0
	for child in cards_container_h_box.get_children():
		child.hide()


func show_cards_group(group: String) -> void:
	cards_container_h_box.modulate.a = 1.0

	for child in cards_container_h_box.get_children():
		var n := child.name.to_lower()
		if group == "hedgehog":
			child.visible = n.begins_with("hedgehog")
		elif group == "bee":
			child.visible = n.begins_with("bee")

		# Сбрасываем возможные остатки пульсации
		if child is Control:
			child.scale = Vector2.ONE
			child.modulate = Color.WHITE
			child.z_index = 0


func play_ushastik_voice(file_name: String) -> void:
	var path: String = "res://assets/sounds/lesson7/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished


func play_ushastik_voice_1(file_name: String) -> void:
	var path: String = "res://assets/sounds/lesson1/" + file_name
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	voice_player.stream = load(path)
	voice_player.play()
	await voice_player.finished
	
func play_da_sound() -> void:
	var path: String = "res://assets/sounds/lesson3/da.mp3"
	if not ResourceLoader.exists(path):
		print("⚠️ Звук не найден: ", path)
		return

	sfx_player.stream = load(path)
	sfx_player.play()

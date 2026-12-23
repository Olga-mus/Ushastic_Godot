extends Control

@onready var map_rect: TextureRect = $ColorRect/AspectRatioContainer/TextureRect
@onready var box_button: TextureButton = $ColorRect/AspectRatioContainer/TextureRect/BoxButton

const LESSON_SCENE_PATH := "res://scenes/lessons/lesson_%d.tscn"
# Укажите точный путь к сцене главного меню
const HOME_SCENE_PATH := "res://scenes/title.tscn"
# Путь к сцене музыкальной шкатулки (проверь точное расположение файла)
const MUSIC_BOX_SCENE_PATH := "res://scenes/music_box.tscn"

func _ready() -> void:
	await get_tree().process_frame

	for child in map_rect.get_children():
		if child is BaseButton:
			_setup_button_animation(child)

			if child.name.begins_with("ButtonHole"):
				var lesson_num := child.name.trim_prefix("ButtonHole").to_int()
				if lesson_num >= 1 and lesson_num <= 7:
					child.pressed.connect(_on_hole_pressed.bind(lesson_num))
			elif child.name == "HomeButton":
				child.pressed.connect(_on_home_pressed)
			elif child.name == "BoxButton":
				child.pressed.connect(_on_box_pressed)

	# Если BoxButton вдруг не является прямым ребёнком map_rect,
	# подстрахуемся и подключим через @onready-ссылку:
	if box_button and not box_button.pressed.is_connected(_on_box_pressed):
		box_button.pressed.connect(_on_box_pressed)

func _on_hole_pressed(lesson_num: int) -> void:
	await get_tree().create_timer(0.15).timeout
	_change_scene(LESSON_SCENE_PATH % lesson_num)

func _on_home_pressed() -> void:
	await get_tree().create_timer(0.15).timeout
	_change_scene(HOME_SCENE_PATH)

func _on_box_pressed() -> void:
	await get_tree().create_timer(0.15).timeout
	_change_scene(MUSIC_BOX_SCENE_PATH)

func _change_scene(scene_path: String) -> void:
	if ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)
	else:
		push_error("Сцена не найдена: " + scene_path)

func _setup_button_animation(btn: BaseButton) -> void:
	btn.pivot_offset = btn.size / 2.0
	btn.resized.connect(func(): btn.pivot_offset = btn.size / 2.0)

	btn.button_down.connect(func():
		var tween = create_tween().set_parallel(true)
		tween.tween_property(btn, "scale", Vector2(0.88, 0.88), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(btn, "modulate", Color(0.85, 0.85, 0.85), 0.08)
	)

	btn.button_up.connect(func():
		var tween = create_tween().set_parallel(true)
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(btn, "modulate", Color(1.0, 1.0, 1.0), 0.15)
	)

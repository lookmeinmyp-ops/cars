extends Control

const GAME := "res://core/game.tscn"
var button := Button.new()
var bar := ProgressBar.new()
var loading := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var title := Label.new()
	title.text = "FRAGMENT"
	title.add_theme_font_size_override("font_size", 96)
	title.position = Vector2(80, 80)
	add_child(title)
	button.text = "PLAY"
	button.add_theme_font_size_override("font_size", 48)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -360
	button.offset_top = -180
	button.offset_right = -60
	button.offset_bottom = -60
	button.pressed.connect(_play)
	add_child(button)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -40
	bar.visible = false
	add_child(bar)

func _play() -> void:
	if ResourceLoader.load_threaded_request(GAME) != OK:
		button.text = "ОШИБКА"
		return
	button.disabled = true
	bar.visible = true
	loading = true

func _process(_delta: float) -> void:
	if not loading:
		return
	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(GAME, progress)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		bar.value = progress[0] * 100.0
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		loading = false
		get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(GAME))
	else:
		loading = false
		button.text = "ОШИБКА"
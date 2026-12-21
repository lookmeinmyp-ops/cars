extends Control

var car: RigidBody3D
var score := 0.0
var angle := 0.0
var fingers := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _rects() -> Dictionary:
	var w := size.x
	var h := size.y
	return {
		"<": Rect2(40, h - 200, 160, 160),
		">": Rect2(230, h - 200, 160, 160),
		"ТОРМОЗ": Rect2(w - 390, h - 200, 160, 160),
		"ГАЗ": Rect2(w - 200, h - 260, 160, 220),
		"РУЧНИК": Rect2(w - 200, h - 420, 160, 130),
		"СБРОС": Rect2(w - 180, 30, 140, 70),
	}

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index] = event.position
			if _rects()["СБРОС"].has_point(event.position):
				car.reset()
				score = 0.0
		else:
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		fingers[event.index] = event.position

func _held(key: String) -> bool:
	var rect: Rect2 = _rects()[key]
	for p in fingers.values():
		if rect.has_point(p):
			return true
	return false

func _physics_process(delta: float) -> void:
	car.throttle = 1.0 if _held("ГАЗ") else 0.0
	car.brake = 1.0 if _held("ТОРМОЗ") else 0.0
	car.handbrake = _held("РУЧНИК")
	car.steer_input = float(_held("<")) - float(_held(">"))
	var v := car.linear_velocity.slide(Vector3.UP)
	var f := (-car.global_transform.basis.z).slide(Vector3.UP)
	angle = 0.0
	if v.length() > 8.0 and car.grounded > 1:
		angle = rad_to_deg(f.angle_to(v))
		if angle > 12.0 and angle < 100.0:
			score += angle * v.length() * delta * 0.1
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var rects := _rects()
	for key in rects:
		var r: Rect2 = rects[key]
		draw_rect(r, Color(1, 1, 1, 0.35 if _held(key) else 0.15))
		draw_string(font, r.position + Vector2(0, r.size.y / 2 + 10), key, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28)
	var gear_text := "R" if car.reversing else str(car.gear + 1)
	draw_string(font, Vector2(40, 60), "%d км/ч   %s   %d об/мин" % [int(car.linear_velocity.length() * 3.6), gear_text, int(car.rpm)], HORIZONTAL_ALIGNMENT_LEFT, -1, 36)
	draw_string(font, Vector2(40, 110), "Дрифт: %d   Угол: %d°" % [int(score), int(angle)], HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
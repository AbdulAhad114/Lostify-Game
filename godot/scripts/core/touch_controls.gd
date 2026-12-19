class_name TouchControls
extends Control
## Left half of the screen: floating joystick. Right half: drag to look.
## Keyboard: WASD / arrows steer. Mouse drags act as touches.

signal look(dx: float, dy: float)

const RADIUS := 64.0

var enabled := true
var stick := Vector2.ZERO
var _stick_id := -1
var _origin := Vector2.ZERO
var _look_id := -1
var _look_last := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func reset() -> void:
	_stick_id = -1
	_look_id = -1
	stick = Vector2.ZERO
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	var half := get_viewport_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if e.position.x < half and _stick_id == -1:
				_stick_id = e.index
				_origin = e.position
				stick = Vector2.ZERO
			elif e.position.x >= half and _look_id == -1:
				_look_id = e.index
				_look_last = e.position
		else:
			if e.index == _stick_id:
				_stick_id = -1
				stick = Vector2.ZERO
			if e.index == _look_id:
				_look_id = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _stick_id:
			stick = ((d.position - _origin) / RADIUS).limit_length(1.0)
			queue_redraw()
		elif d.index == _look_id:
			var delta := d.position - _look_last
			_look_last = d.position
			look.emit(delta.x, delta.y)


## Steering wish in world space, relative to the camera.
func move_dir(cam: Camera3D) -> Vector3:
	if not enabled:
		return Vector3.ZERO
	var v := stick
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1
	v = v.limit_length(1.0)
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var right := Vector3(-fwd.z, 0, fwd.x)
	return fwd * -v.y + right * v.x


func _draw() -> void:
	if _stick_id == -1:
		return
	draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.08))
	draw_arc(_origin, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.3), 2.0, true)
	draw_circle(_origin + stick * RADIUS, 26.0, Color(1, 1, 1, 0.38))

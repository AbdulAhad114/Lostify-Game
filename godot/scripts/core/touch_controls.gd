class_name TouchControls
extends Control
## Steering, three ways (the player picks in the pause menu):
##   "stick"    left half of the screen: a floating joystick
##   "buttons"  two big round buttons bottom left: left and right (both:
##              straight on)
##   "tilt"     tip the phone left and right to steer (the accelerometer);
##              the boat keeps going ahead
## Right half of the screen: drag to look, in every mode. Keyboard: WASD /
## arrows steer. Mouse drags act as touches. A boost button bottom right
## when the boat has one (the RC boat).

signal look(dx: float, dy: float)

const RADIUS := 64.0

var enabled := true
var mode := "stick"
var boost_on := false            # show the boost button
var boost_charge := 1.0          # 0..1, drawn round the button
var boost_pressed := false
var _btn_ids := {}               # touch index -> "left" / "right" / "boost"
var _tilt_zero := 0.0
var stick := Vector2.ZERO
var _stick_id := -1
var _origin := Vector2.ZERO
var _look_id := -1
var _look_last := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func reset() -> void:
	_btn_ids.clear()
	boost_pressed = false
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
		var btn := _button_at(e.position)
		if e.pressed and btn != "":
			_btn_ids[e.index] = btn
			if btn == "boost":
				boost_pressed = true
			queue_redraw()
			return
		if not e.pressed and _btn_ids.has(e.index):
			if _btn_ids[e.index] == "boost":
				boost_pressed = false
			_btn_ids.erase(e.index)
			queue_redraw()
			return
		if e.pressed:
			if e.position.x < half and _stick_id == -1 and mode == "stick":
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
		if _btn_ids.has(d.index):
			return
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
	if mode == "buttons":
		var l := _btn_ids.values().has("left")
		var r := _btn_ids.values().has("right")
		if l and r:
			v = Vector2(0, -1)
		elif l:
			v = Vector2(-0.9, -0.45)
		elif r:
			v = Vector2(0.9, -0.45)
	elif mode == "tilt":
		v = Vector2(clampf((tilt_raw() - _tilt_zero) / 3.5, -1.0, 1.0), -0.55)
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


## Sideways tilt, from the accelerometer (landscape: the phone's y axis).
func tilt_raw() -> float:
	var a := Input.get_accelerometer()
	var o := DisplayServer.screen_get_orientation()
	if o == DisplayServer.SCREEN_REVERSE_LANDSCAPE:
		return -a.y
	return a.y


## Hold the phone as it is now: that's straight ahead.
func calibrate() -> void:
	_tilt_zero = tilt_raw()


func set_mode(m: String) -> void:
	mode = m
	reset()
	calibrate()


func _button_rects() -> Dictionary:
	var sz := get_viewport_rect().size
	var r := minf(sz.y * 0.11, 70.0)
	var out := {}
	if mode == "buttons":
		out["left"] = Vector3(40.0 + r, sz.y - 40.0 - r, r)
		out["right"] = Vector3(40.0 + r * 3.4, sz.y - 40.0 - r, r)
	if boost_on:
		out["boost"] = Vector3(sz.x - 40.0 - r, sz.y - 110.0 - r, r * 0.9)
	return out


func _button_at(p: Vector2) -> String:
	var rects := _button_rects()
	for k: String in rects:
		var c: Vector3 = rects[k]
		if p.distance_to(Vector2(c.x, c.y)) < c.z * 1.15:
			return k
	return ""


func _process(_dt: float) -> void:
	if mode == "buttons" or boost_on:
		queue_redraw()


func _draw() -> void:
	var rects := _button_rects()
	var held := _btn_ids.values()
	for k: String in rects:
		var c: Vector3 = rects[k]
		var ctr := Vector2(c.x, c.y)
		var on := held.has(k)
		draw_circle(ctr, c.z, Color(1, 1, 1, 0.22 if on else 0.1))
		draw_arc(ctr, c.z, 0, TAU, 48, Color(1, 1, 1, 0.45), 2.0, true)
		var a := c.z * 0.38
		match k:
			"left":
				draw_colored_polygon(PackedVector2Array([ctr + Vector2(-a, 0), ctr + Vector2(a * 0.6, -a), ctr + Vector2(a * 0.6, a)]), Color(1, 1, 1, 0.8))
			"right":
				draw_colored_polygon(PackedVector2Array([ctr + Vector2(a, 0), ctr + Vector2(-a * 0.6, -a), ctr + Vector2(-a * 0.6, a)]), Color(1, 1, 1, 0.8))
			"boost":
				draw_arc(ctr, c.z - 5.0, -PI * 0.5, -PI * 0.5 + TAU * boost_charge, 48, Color(1.0, 0.75, 0.2, 0.9), 5.0, true)
				for i in 2:
					var o := Vector2(0, (i - 0.5) * a * 0.9)
					draw_polyline(PackedVector2Array([ctr + o + Vector2(-a * 0.5, -a * 0.45), ctr + o + Vector2(0, 0), ctr + o + Vector2(a * 0.5, -a * 0.45)]), Color(1, 1, 1, 0.85), 4.0, true)
	if _stick_id == -1:
		return
	draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.08))
	draw_arc(_origin, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.3), 2.0, true)
	draw_circle(_origin + stick * RADIUS, 26.0, Color(1, 1, 1, 0.38))

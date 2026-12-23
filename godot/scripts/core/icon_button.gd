class_name IconButton
extends Button
## A button that draws its own picture: music, sound (struck through when
## off), and the control cards (joystick, arrow buttons, a tilting phone).

var kind := "music"
var on := true:
	set(v):
		on = v
		queue_redraw()
var selected := false:
	set(v):
		selected = v
		queue_redraw()


func _draw() -> void:
	var sz := size
	var c := sz * Vector2(0.5, 0.42 if text != "" else 0.5)
	var u := minf(sz.x, sz.y) * (0.22 if text != "" else 0.26)
	var col := Color(1, 1, 1, 0.92 if on else 0.4)
	if selected:
		draw_rect(Rect2(Vector2(3, 3), sz - Vector2(6, 6)), Color(1.0, 0.8, 0.3, 0.9), false, 3.0)
	match kind:
		"music":
			draw_line(c + Vector2(-u * 0.4, u * 0.8), c + Vector2(-u * 0.4, -u * 0.8), col, 3.0)
			draw_line(c + Vector2(u * 0.7, u * 0.55), c + Vector2(u * 0.7, -u), col, 3.0)
			draw_line(c + Vector2(-u * 0.4, -u * 0.8), c + Vector2(u * 0.7, -u), col, 5.0)
			draw_circle(c + Vector2(-u * 0.65, u * 0.85), u * 0.3, col)
			draw_circle(c + Vector2(u * 0.45, u * 0.6), u * 0.3, col)
		"sound":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-u, -u * 0.35), c + Vector2(-u * 0.45, -u * 0.35), c + Vector2(u * 0.15, -u * 0.9),
				c + Vector2(u * 0.15, u * 0.9), c + Vector2(-u * 0.45, u * 0.35), c + Vector2(-u, u * 0.35)]), col)
			if on:
				draw_arc(c + Vector2(u * 0.2, 0), u * 0.5, -0.8, 0.8, 12, col, 2.5, true)
				draw_arc(c + Vector2(u * 0.2, 0), u * 0.85, -0.8, 0.8, 12, col, 2.5, true)
		"stick":
			draw_arc(c, u, 0, TAU, 32, col, 2.5, true)
			draw_circle(c + Vector2(u * 0.3, -u * 0.25), u * 0.45, col)
		"buttons":
			for sx: float in [-1.0, 1.0]:
				var b := c + Vector2(sx * u * 0.95, 0)
				draw_arc(b, u * 0.7, 0, TAU, 24, col, 2.5, true)
				var a := u * 0.32
				draw_colored_polygon(PackedVector2Array([b + Vector2(sx * a, 0), b + Vector2(-sx * a * 0.6, -a), b + Vector2(-sx * a * 0.6, a)]), col)
		"tilt":
			var r := Transform2D(-0.35, c)
			var w := u * 1.5
			var h := u * 0.85
			var pts := PackedVector2Array([r * Vector2(-w, -h), r * Vector2(w, -h), r * Vector2(w, h), r * Vector2(-w, h), r * Vector2(-w, -h)])
			draw_polyline(pts, col, 2.5, true)
			draw_arc(c, u * 1.9, PI * 1.15, PI * 1.45, 12, col, 2.0, true)
			draw_arc(c, u * 1.9, PI * 0.15, PI * 0.45, 12, col, 2.0, true)
	if not on and (kind == "music" or kind == "sound"):
		draw_line(c + Vector2(-u * 1.1, u * 1.1), c + Vector2(u * 1.1, -u * 1.1), Color(1.0, 0.4, 0.35, 0.95), 4.0)

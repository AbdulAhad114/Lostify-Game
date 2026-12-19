class_name Colliders
extends RefCounted
## Flat (x, z) obstacles in the water: stones, cans, twigs, bars.
## Circles and capsules are enough for everything a paper boat bumps into.


class Shape:
	var a := Vector2.ZERO
	var b := Vector2.ZERO        # == a for circles
	var r := 0.01
	var hard := 1.0              # how much a bump hurts (twig 0.6, brick 1.0)
	var owner: Object = null     # floating debris that owns this shape
	var tag := ""


var shapes: Array[Shape] = []


func circle(c: Vector2, r: float, hard := 1.0, tag := "") -> Shape:
	return capsule(c, c, r, hard, tag)


func capsule(a: Vector2, b: Vector2, r: float, hard := 1.0, tag := "") -> Shape:
	var s := Shape.new()
	s.a = a
	s.b = b
	s.r = r
	s.hard = hard
	s.tag = tag
	shapes.append(s)
	return s


static func closest_on_segment(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 1e-10:
		return a
	return a + ab * clampf((p - a).dot(ab) / len2, 0.0, 1.0)


## Pushes a disc of radius `r` out of every shape. Returns the hit with the
## deepest overlap (or null) and writes the corrected position into `out`.
func resolve(p: Vector2, r: float, out: Array, skip: Object = null) -> Shape:
	var hit: Shape = null
	var deepest := 0.0
	var q := p
	for s in shapes:
		if s.owner != null and s.owner == skip:
			continue
		var reach := s.r + r
		if absf(q.y - (s.a.y + s.b.y) * 0.5) > absf(s.a.y - s.b.y) * 0.5 + reach:
			continue
		var c := closest_on_segment(q, s.a, s.b)
		var off := q - c
		var dist := off.length()
		if dist < reach:
			var n := off / dist if dist > 1e-6 else Vector2.RIGHT
			q = c + n * reach
			if reach - dist > deepest:
				deepest = reach - dist
				hit = s
	out.clear()
	out.append(q)
	return hit

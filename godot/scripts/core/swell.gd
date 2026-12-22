class_name Swell
extends RefCounted
## Ocean swell shared by the water shader and the boat: two long-crested waves
## (the main swell and a smaller cross swell), deep-water speed, so the paper
## boat rides exactly the waves the player sees. amp = 0 turns it off
## (Chapter 1's canals and gutters).

static var amp := 0.0            # metres, crest to mean level
static var length := 2.0         # metres between crests
static var dir := Vector2(0, -1) # direction the waves travel (x, z)
static var t := 0.0
const G := 9.81


static func reset() -> void:
	amp = 0.0
	t = 0.0
	Mats.set_water_param("swell", Vector4(0, 2, 0, -1))


## Height above the still water and its slope: Vector3(h, dh/dx, dh/dz).
static func at(x: float, z: float, at_amp := -1.0) -> Vector3:
	var a := amp if at_amp < 0.0 else at_amp
	if a <= 0.0:
		return Vector3.ZERO
	var out := Vector3.ZERO
	for i in 2:
		var d := dir if i == 0 else dir.rotated(0.6)
		var L := length if i == 0 else length * 0.63
		var ai := a if i == 0 else a * 0.4
		var k := TAU / L
		var c := sqrt(G / k)
		var ph := k * (d.x * x + d.y * z) - k * c * t
		out.x += ai * sin(ph)
		out.y += ai * k * cos(ph) * d.x
		out.z += ai * k * cos(ph) * d.y
	return out


static func step(dt: float) -> void:
	t += dt
	Mats.set_water_param("swell", Vector4(amp, length, dir.x, dir.y))
	Mats.set_water_param("swell_t", t)

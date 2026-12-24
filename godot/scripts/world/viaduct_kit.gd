class_name ViaductKit
extends RefCounted
## A Victorian brick railway viaduct with shops let into its arches: the
## kind that runs through the back streets of every English port town.
## Built in the same local frame as Buildings.row: x = into the viaduct,
## y = up, z = along the street; the facade is the x = 0 plane facing -x.

const BAY := 5.0
const PIER := 0.45          # half the pier width at each side of a bay
const SPRING := 2.9         # where the arch starts to curve
const DECK := 6.2
const PARAPET := 1.05
const SET_BACK := 0.55      # shopfronts sit this far inside the arch

static var sign_count := 8


static func define_materials(b: WorldBuilder) -> void:
	b.define("viaduct", Mats.pbr("brick", 1.1, {"wetness": 0.6, "streaks": 1.0, "tint": Color(0.82, 0.74, 0.7)}))
	b.define("signs", Mats.textured("res://assets/gen/shop_signs.png", 0.5))
	b.define("blades", Mats.textured("res://assets/gen/blade_signs.png", 0.5, false, true))
	b.define("steel", Mats.std(Color(0.22, 0.24, 0.24), 0.45, 0.7))


## bays: Array of Dictionary {sign: int (-1 none), shut: bool, lit: bool, blade: int (-1 none)}
static func build(b: WorldBuilder, origin: Vector3, along: Vector3, into: Vector3, bays: Array, parent: Node3D) -> void:
	var basis := Basis(into.normalized(), Vector3.UP, along.normalized())
	b.xf = Transform3D(basis, origin)
	var z := 0.0
	var i := 0
	for bay: Dictionary in bays:
		_bay(b, z, bay, parent, i)
		z += BAY
		i += 1
	var total := z
	# string course at deck level, parapet with coping, and a cornice line
	b.k("stone").box(Vector3(-0.12, DECK - 0.3, 0), Vector3(0.0, DECK, total), Color(0.85, 0.83, 0.78))
	b.k("viaduct").face([Vector3(0, DECK, 0), Vector3(0, DECK, total), Vector3(0, DECK + PARAPET, total), Vector3(0, DECK + PARAPET, 0)], Vector3.LEFT)
	b.k("stone").box(Vector3(-0.08, DECK + PARAPET, 0), Vector3(0.45, DECK + PARAPET + 0.12, total), Color(0.85, 0.83, 0.78))
	# overhead line masts on the deck, every other bay
	z = BAY
	while z < total:
		var k := b.k("steel")
		k.box(Vector3(0.7, DECK, z - 0.1), Vector3(0.9, DECK + 5.2, z + 0.1))
		k.cylinder(Vector3(0.8, DECK + 4.6, z), Vector3(4.5, DECK + 4.6, z), 0.04, 6)
		k.cylinder(Vector3(0.8, DECK + 3.6, z), Vector3(4.5, DECK + 4.3, z), 0.03, 6)
		z += BAY * 2.0
	for wy: float in [DECK + 4.35, DECK + 4.0]:
		b.k("steel").cylinder(Vector3(3.6, wy, 0), Vector3(3.6, wy, total), 0.012, 4)
	b.xf = Transform3D.IDENTITY


static func _bay(b: WorldBuilder, z0: float, bay: Dictionary, parent: Node3D, idx: int) -> void:
	var a := z0 + PIER
	var e := z0 + BAY - PIER
	var r := (e - a) * 0.5
	var zc := (a + e) * 0.5
	var crown := SPRING + r
	var w := b.k("viaduct")
	var tone := Color(1, 1, 1)
	# piers
	w.face([Vector3(0, 0, z0), Vector3(0, 0, a), Vector3(0, DECK, a), Vector3(0, DECK, z0)], Vector3.LEFT, tone)
	w.face([Vector3(0, 0, e), Vector3(0, 0, z0 + BAY), Vector3(0, DECK, z0 + BAY), Vector3(0, DECK, e)], Vector3.LEFT, tone)
	# above the crown
	w.face([Vector3(0, crown, a), Vector3(0, crown, e), Vector3(0, DECK, e), Vector3(0, DECK, a)], Vector3.LEFT, tone)
	# spandrels and the arch soffit
	var n := 14
	var prev := Vector3(0, SPRING, a)
	for k in range(1, n + 1):
		var t := PI * (1.0 - float(k) / n)
		var p := Vector3(0, SPRING + sin(t) * r, zc + cos(t) * r)
		w.face([prev, p, Vector3(0, crown, p.z), Vector3(0, crown, prev.z)], Vector3.LEFT, tone)
		var mid := Vector3(0, (prev.y + p.y) * 0.5 - SPRING, (prev.z + p.z) * 0.5 - zc)
		w.face([prev, p, p + Vector3(SET_BACK + 0.4, 0, 0), prev + Vector3(SET_BACK + 0.4, 0, 0)], Vector3(0, -mid.y, -mid.z), tone)
		prev = p
	# jambs
	w.face([Vector3(0, 0, a), Vector3(SET_BACK + 0.4, 0, a), Vector3(SET_BACK + 0.4, SPRING, a), Vector3(0, SPRING, a)], Vector3.BACK, tone)
	w.face([Vector3(0, 0, e), Vector3(SET_BACK + 0.4, 0, e), Vector3(SET_BACK + 0.4, SPRING, e), Vector3(0, SPRING, e)], Vector3.FORWARD, tone)
	# stone imposts and keystone
	var st := b.k("stone")
	st.box(Vector3(-0.06, SPRING - 0.18, a - 0.12), Vector3(0.05, SPRING, a + 0.04), Color(0.85, 0.83, 0.78))
	st.box(Vector3(-0.06, SPRING - 0.18, e - 0.04), Vector3(0.05, SPRING, e + 0.12), Color(0.85, 0.83, 0.78))
	st.face([Vector3(-0.05, crown - 0.1, zc - 0.14), Vector3(-0.05, crown - 0.1, zc + 0.14), Vector3(-0.05, crown + 0.42, zc + 0.2), Vector3(-0.05, crown + 0.42, zc - 0.2)], Vector3.LEFT, Color(0.85, 0.83, 0.78))
	# the shop inside the arch
	var x := SET_BACK
	var sign_i: int = bay.get("sign", -1)
	var shut: bool = bay.get("shut", false)
	# fascia board across the arch at the springing line
	if sign_i >= 0:
		var v0 := float(sign_i) / sign_count
		var v1 := float(sign_i + 1) / sign_count
		b.k("signs").face([Vector3(x - 0.06, SPRING - 0.5, a), Vector3(x - 0.06, SPRING - 0.5, e), Vector3(x - 0.06, SPRING, e), Vector3(x - 0.06, SPRING, a)], Vector3.LEFT, Color.WHITE,
			[Vector2(1, v1), Vector2(0, v1), Vector2(0, v0), Vector2(1, v0)])
	var p := b.k("paint")
	var frame := Color(0.12, 0.14, 0.13) if idx % 2 == 0 else Color(0.28, 0.12, 0.1)
	# fanlight boarding in the tympanum
	var prev2 := Vector3(x, SPRING, a)
	for k in range(1, n + 1):
		var t := PI * (1.0 - float(k) / n)
		var q := Vector3(x, SPRING + sin(t) * r, zc + cos(t) * r)
		b.k("glass").face([prev2, q, Vector3(x, SPRING, q.z), Vector3(x, SPRING, prev2.z)], Vector3.LEFT)
		prev2 = q
	var uv := [Vector2(0.02, 0.48), Vector2(0.48, 0.48), Vector2(0.48, 0.02), Vector2(0.02, 0.02)]
	if shut:
		# roller shutter, pulled down
		b.k("tin").face([Vector3(x, 0, a), Vector3(x, 0, e), Vector3(x, SPRING - 0.5, e), Vector3(x, SPRING - 0.5, a)], Vector3.LEFT, Color(0.75, 0.76, 0.78))
		p.box(Vector3(x - 0.12, SPRING - 0.62, a), Vector3(x, SPRING - 0.5, e), Color(0.4, 0.42, 0.42))
		b.k("interior").face([Vector3(x + 1.2, SPRING, a), Vector3(x + 1.2, SPRING, e), Vector3(x + 1.2, crown, e), Vector3(x + 1.2, crown, a)], Vector3.LEFT, Color(0.35, 0.35, 0.35), [Vector2(0.52, 0.98), Vector2(0.98, 0.98), Vector2(0.98, 0.52), Vector2(0.52, 0.52)])
	else:
		# stall riser, big window, door at one side
		p.box(Vector3(x - 0.05, 0, a), Vector3(x, 0.5, e), frame)
		p.box(Vector3(x - 0.06, 0.5, a), Vector3(x, 0.56, e - 1.0), frame)
		var dz := e - 1.0
		p.box(Vector3(x - 0.05, 0, dz - 0.06), Vector3(x, SPRING - 0.5, dz), frame)
		p.box(Vector3(x - 0.05, 0, a), Vector3(x, SPRING - 0.5, a + 0.08), frame)
		p.box(Vector3(x - 0.05, 0, e - 0.08), Vector3(x, SPRING - 0.5, e), frame)
		p.box(Vector3(x - 0.04, SPRING - 0.58, a), Vector3(x, SPRING - 0.5, e), frame)
		b.k("glass").face([Vector3(x - 0.02, 0.56, a + 0.08), Vector3(x - 0.02, 0.56, dz - 0.06), Vector3(x - 0.02, SPRING - 0.58, dz - 0.06), Vector3(x - 0.02, SPRING - 0.58, a + 0.08)], Vector3.LEFT)
		var lit: bool = bay.get("lit", true)
		var col := Color.WHITE if lit else Color(0.25, 0.25, 0.25)
		b.k("interior").face([Vector3(x + 1.6, 0, a), Vector3(x + 1.6, 0, e), Vector3(x + 1.6, crown, e), Vector3(x + 1.6, crown, a)], Vector3.LEFT, col, uv)
		b.k("stone").face([Vector3(x, 0.002, a), Vector3(x + 1.6, 0.002, a), Vector3(x + 1.6, 0.002, e), Vector3(x, 0.002, e)], Vector3.UP, Color(0.35, 0.3, 0.26))
		# door, glazed in its top half
		p.box(Vector3(x + 0.02, 0, dz), Vector3(x + 0.06, 1.1, e - 0.08), frame)
		b.k("glass").face([Vector3(x + 0.0, 1.1, dz), Vector3(x + 0.0, 1.1, e - 0.08), Vector3(x + 0.0, SPRING - 0.58, e - 0.08), Vector3(x + 0.0, SPRING - 0.58, dz)], Vector3.LEFT)
		if lit and bay.get("light", false):
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.78, 0.5)
			l.light_energy = 1.2
			l.omni_range = 4.5
			l.position = b.xf * Vector3(x + 0.6, 1.8, zc)
			l.add_to_group("lamp_light")
			parent.add_child(l)
	# projecting blade sign on the pier
	var blade: int = bay.get("blade", -1)
	if blade >= 0:
		var bz := z0 + 0.02
		var u0 := blade * 0.25
		var u1 := u0 + 0.25
		b.k("steel").box(Vector3(-0.75, 4.15, bz - 0.02), Vector3(0, 4.2, bz + 0.02))
		var bk := b.k("blades")
		# one face per side so the lettering reads the right way round from both
		var f := bz + 0.004
		bk.face([Vector3(-0.72, 2.6, f), Vector3(-0.12, 2.6, f), Vector3(-0.12, 4.1, f), Vector3(-0.72, 4.1, f)], Vector3.BACK, Color.WHITE, [Vector2(u1, 1), Vector2(u0, 1), Vector2(u0, 0), Vector2(u1, 0)])
		f = bz - 0.004
		bk.face([Vector3(-0.72, 2.6, f), Vector3(-0.12, 2.6, f), Vector3(-0.12, 4.1, f), Vector3(-0.72, 4.1, f)], Vector3.FORWARD, Color.WHITE, [Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)])

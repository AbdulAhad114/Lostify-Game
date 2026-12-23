class_name Buildings
extends RefCounted
## Terraced houses of a small harbour town: brick or painted render,
## recessed sash windows (some lit, some dark), sills, panelled doors with
## steps, downpipes, eaves gutters, tiled roofs and chimneys.
## A row is built in a local frame: x = into the building, y = up,
## z = along the street. `origin` is the facade line at pavement level.

const WALL_H := 5.6
const REVEAL := 0.42

static var door_colors := [Color(0.12, 0.2, 0.32), Color(0.5, 0.12, 0.1), Color(0.15, 0.3, 0.22), Color(0.85, 0.82, 0.74), Color(0.2, 0.2, 0.22), Color(0.55, 0.42, 0.18)]
static var render_tints := [Color(0.95, 0.93, 0.86), Color(0.82, 0.88, 0.9), Color(0.92, 0.86, 0.78), Color(0.8, 0.86, 0.8), Color(1, 1, 1)]


static var _interior: StandardMaterial3D
static var _lamp_lens: StandardMaterial3D


## Lit windows and lamp glass burn brighter once it's dark.
static func set_night(on: bool) -> void:
	if _interior:
		_interior.emission_energy_multiplier = 3.2 if on else 1.6
	if _lamp_lens:
		_lamp_lens.emission_energy_multiplier = 9.0 if on else 4.0


static func define_materials(b: WorldBuilder) -> void:
	b.define("brick", Mats.pbr("brick", 1.2, {"wetness": 0.55, "streaks": 1.0}))
	b.define("brick2", Mats.pbr("brick2", 1.4, {"wetness": 0.55, "streaks": 1.0}))
	b.define("plaster", Mats.pbr("plaster", 1.6, {"wetness": 0.5, "streaks": 1.0}))
	b.define("stone", Mats.pbr("concrete", 1.0, {"wetness": 0.6, "tint": Color(0.85, 0.83, 0.78)}))
	b.define("roof", Mats.pbr("roof", 1.5, {"wetness": 0.8}))
	b.define("paint", Mats.std(Color.WHITE, 0.38, 0.0, true))
	b.define("metal_paint", Mats.std(Color(0.16, 0.17, 0.17), 0.35, 0.4))
	b.define("brass", Mats.std(Color(0.7, 0.55, 0.25), 0.3, 0.9))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.06, 0.08, 0.1, 0.5)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	glass.metallic_specular = 0.9
	b.define("glass", glass, false)
	var interior := StandardMaterial3D.new()
	interior.albedo_color = Color(0.0, 0.0, 0.0)
	interior.emission_enabled = true
	interior.emission_texture = load("res://assets/gen/windows.png")
	interior.emission_energy_multiplier = 1.6
	interior.roughness = 1.0
	b.define("interior", interior, false)
	_interior = interior


## houses: Array of Dictionary {w, style, tint, door, lit:[g, u1, u2], open, door_left}
static func row(b: WorldBuilder, origin: Vector3, along: Vector3, into: Vector3, houses: Array, rng: RandomNumberGenerator, parent: Node3D) -> void:
	var basis := Basis(into.normalized(), Vector3.UP, along.normalized())
	var z := 0.0
	for h: Dictionary in houses:
		var w: float = h.get("w", 5.0)
		var jog := rng.randf_range(-0.03, 0.03)
		b.xf = Transform3D(basis, origin + basis * Vector3(jog, 0, 0))
		_house(b, z, z + w, h, rng, parent)
		z += w
	b.xf = Transform3D.IDENTITY


static func _house(b: WorldBuilder, z0: float, z1: float, h: Dictionary, rng: RandomNumberGenerator, parent: Node3D) -> void:
	var style: String = h.get("style", "brick")
	var tint: Color = h.get("tint", Color.WHITE)
	var door_left: bool = h.get("door_left", rng.randf() < 0.5)
	var lit: Array = h.get("lit", [rng.randf() < 0.5, rng.randf() < 0.35, rng.randf() < 0.25])
	var w := z1 - z0
	var dz := z0 + 0.55 if door_left else z1 - 1.5
	var door := Rect2(dz, 0.0, 0.95, 2.15)
	var gw := Rect2(z1 - 1.9 if door_left else z0 + 0.6, 0.85, 1.3, 1.35)
	var u1 := Rect2(z0 + w * 0.25 - 0.55, 3.0, 1.1, 1.45)
	var u2 := Rect2(z0 + w * 0.75 - 0.55, 3.0, 1.1, 1.45)
	var shop: int = h.get("shop", -1)
	var front := Rect2(z0 + 0.35, 0.0, w - 0.7, 2.55)
	var holes := [door, gw, u1, u2]
	if shop >= 0:
		holes = [front, u1, u2]
	b.k(style).wall_with_holes(z0, z1, 0.0, WALL_H, holes, REVEAL, tint)
	# side walls so a jog between houses never shows a gap
	# gable ends up to the roof line, and a back wall, so the house is
	# closed from every side (seen from behind or above nothing hangs in air)
	var ridge := WALL_H + 2.6
	var eave := WALL_H - 0.02 + 0.3 / 3.9 * 2.62
	b.k(style).face([Vector3(0, 0, z0), Vector3(3.6, 0, z0), Vector3(3.6, ridge, z0), Vector3(0, eave, z0)], Vector3.FORWARD, tint)
	b.k(style).face([Vector3(0, 0, z1), Vector3(3.6, 0, z1), Vector3(3.6, ridge, z1), Vector3(0, eave, z1)], Vector3.BACK, tint)
	b.k(style).face([Vector3(3.6, 0, z0), Vector3(3.6, 0, z1), Vector3(3.6, ridge, z1), Vector3(3.6, ridge, z0)], Vector3.RIGHT, tint)
	if shop >= 0:
		_shopfront(b, front, shop, h.get("shutter", false), parent)
		door = Rect2(front.position.x, 0, 0, 0)
	# plinth
	for seg: Vector2 in ([Vector2(z0, front.position.x), Vector2(front.end.x, z1)] if shop >= 0 else [Vector2(z0, door.position.x), Vector2(door.end.x, z1)]):
		if seg.y - seg.x > 0.01:
			b.k("stone").box(Vector3(-0.03, 0, seg.x), Vector3(0, 0.35, seg.y), Color(0.8, 0.8, 0.8))
	# windows
	var lit_variants := [0, 1, 3]
	for i in 3:
		if shop >= 0 and i == 0:
			continue
		var r: Rect2 = [gw, u1, u2][i]
		var on: bool = lit[i]
		var variant: int = lit_variants[rng.randi_range(0, 2)] if on else 2
		_window(b, r, variant)
	# door
	var door_col: Color = h.get("door", door_colors[rng.randi_range(0, door_colors.size() - 1)])
	if shop >= 0:
		pass
	elif h.get("open", false):
		_open_door(b, door, door_col, parent)
	else:
		_door(b, door, door_col)
	# steps
	if shop < 0: b.k("stone").box(Vector3(-0.34, 0, door.position.x - 0.12), Vector3(0, 0.14, door.end.x + 0.12), Color(0.85, 0.85, 0.85))
	# eaves, gutter, roof, chimney, downpipe
	b.k("paint").box(Vector3(-0.12, WALL_H - 0.18, z0), Vector3(0.0, WALL_H, z1), Color(0.9, 0.9, 0.88))
	b.k("metal_paint").box(Vector3(-0.24, WALL_H - 0.1, z0), Vector3(-0.12, WALL_H, z1))
	b.k("roof").face([Vector3(-0.3, WALL_H - 0.02, z0), Vector3(-0.3, WALL_H - 0.02, z1), Vector3(3.6, WALL_H + 2.6, z1), Vector3(3.6, WALL_H + 2.6, z0)], Vector3(-0.55, 0.8, 0))
	if rng.randf() < 0.7:
		var cz := z1 - 0.35
		b.k("brick").box(Vector3(2.2, WALL_H + 0.8, cz - 0.3), Vector3(2.9, WALL_H + 3.4, cz + 0.3))
		b.k("stone").box(Vector3(2.15, WALL_H + 3.4, cz - 0.35), Vector3(2.95, WALL_H + 3.5, cz + 0.35))
	b.k("metal_paint").cylinder(Vector3(-0.08, 0.0, z1 - 0.1), Vector3(-0.08, WALL_H - 0.05, z1 - 0.1), 0.038, 8)
	b.k("metal_paint").box(Vector3(-0.2, WALL_H - 0.12, z1 - 0.14), Vector3(-0.04, WALL_H - 0.02, z1 - 0.06))


static func _window(b: WorldBuilder, r: Rect2, variant: int) -> void:
	var a := r.position
	var e := r.end
	var fx := 0.1
	var t := 0.055
	var white := Color(0.92, 0.92, 0.9)
	# sill and lintel
	b.k("stone").box(Vector3(-0.06, a.y - 0.07, a.x - 0.06), Vector3(fx, a.y, e.x + 0.06), Color(0.85, 0.85, 0.83))
	b.k("stone").box(Vector3(-0.01, e.y, a.x - 0.08), Vector3(0.0, e.y + 0.18, e.x + 0.08), Color(0.8, 0.8, 0.78))
	# frame
	var p := b.k("paint")
	p.box(Vector3(fx, a.y, a.x), Vector3(fx + t, e.y, a.x + t), white)
	p.box(Vector3(fx, a.y, e.x - t), Vector3(fx + t, e.y, e.x), white)
	p.box(Vector3(fx, a.y, a.x), Vector3(fx + t, a.y + t, e.x), white)
	p.box(Vector3(fx, e.y - t, a.x), Vector3(fx + t, e.y, e.x), white)
	var mid := (a.y + e.y) * 0.5
	p.box(Vector3(fx - 0.01, mid - 0.03, a.x), Vector3(fx + t, mid + 0.03, e.x), white)
	var mz := (a.x + e.x) * 0.5
	p.box(Vector3(fx + 0.01, a.y, mz - 0.015), Vector3(fx + t - 0.01, e.y, mz + 0.015), white)
	# glass and the room behind it
	b.k("glass").face([Vector3(fx + 0.03, a.y, a.x), Vector3(fx + 0.03, a.y, e.x), Vector3(fx + 0.03, e.y, e.x), Vector3(fx + 0.03, e.y, a.x)], Vector3.LEFT)
	var u0 := (variant % 2) * 0.5
	var v0 := (variant / 2) * 0.5
	var uvs := [Vector2(u0, v0 + 0.5), Vector2(u0 + 0.5, v0 + 0.5), Vector2(u0 + 0.5, v0), Vector2(u0, v0)]
	b.k("interior").face([Vector3(REVEAL, a.y, a.x), Vector3(REVEAL, a.y, e.x), Vector3(REVEAL, e.y, e.x), Vector3(REVEAL, e.y, a.x)], Vector3.LEFT, Color.WHITE, uvs)


static func _door_leaf(k: MeshKit, w: float, h: float, col: Color) -> void:
	# door leaf in its own frame: hinge at z = 0, spans z 0..w, x 0..0.05
	k.box(Vector3(0, 0, 0), Vector3(0.05, h, w), col)
	var c2 := col.darkened(0.12)
	for py: Vector2 in [Vector2(0.15, 0.95), Vector2(1.1, 1.95)]:
		for pz: Vector2 in [Vector2(0.1, w * 0.5 - 0.05), Vector2(w * 0.5 + 0.05, w - 0.1)]:
			k.box(Vector3(-0.012, py.x, pz.x), Vector3(0.0, py.y, pz.y), c2)


static func _door(b: WorldBuilder, r: Rect2, col: Color) -> void:
	var base := b.xf
	b.xf = base * Transform3D(Basis.IDENTITY, Vector3(0.12, 0, r.position.x))
	_door_leaf(b.k("paint"), r.size.x, r.size.y, col)
	b.k("brass").box(Vector3(-0.04, 1.0, r.size.x - 0.12), Vector3(-0.012, 1.06, r.size.x - 0.08))
	b.k("brass").box(Vector3(-0.02, 1.2, r.size.x * 0.5 - 0.14), Vector3(-0.012, 1.25, r.size.x * 0.5 + 0.14))
	b.xf = base


static func _open_door(b: WorldBuilder, r: Rect2, col: Color, parent: Node3D) -> void:
	var base := b.xf
	b.xf = base * Transform3D(Basis(Vector3.UP, deg_to_rad(62)), Vector3(0.12, 0, r.position.x))
	_door_leaf(b.k("paint"), r.size.x, r.size.y, col)
	b.xf = base
	# hallway: warm light spilling out onto the wet pavement
	var hall := b.k("interior")
	var uv := [Vector2(0.02, 0.48), Vector2(0.48, 0.48), Vector2(0.48, 0.02), Vector2(0.02, 0.02)]
	hall.face([Vector3(1.8, 0, r.position.x), Vector3(1.8, 0, r.end.x), Vector3(1.8, r.end.y, r.end.x), Vector3(1.8, r.end.y, r.position.x)], Vector3.LEFT, Color.WHITE, uv)
	var dark := b.k("stone")
	dark.face([Vector3(REVEAL, 0, r.position.x), Vector3(1.8, 0, r.position.x), Vector3(1.8, r.end.y, r.position.x), Vector3(REVEAL, r.end.y, r.position.x)], Vector3.BACK, Color(0.3, 0.25, 0.2))
	dark.face([Vector3(REVEAL, 0, r.end.x), Vector3(1.8, 0, r.end.x), Vector3(1.8, r.end.y, r.end.x), Vector3(REVEAL, r.end.y, r.end.x)], Vector3.FORWARD, Color(0.3, 0.25, 0.2))
	dark.face([Vector3(0, 0.001, r.position.x), Vector3(1.8, 0.001, r.position.x), Vector3(1.8, 0.001, r.end.x), Vector3(0, 0.001, r.end.x)], Vector3.UP, Color(0.45, 0.35, 0.25))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.42)
	light.light_energy = 1.6
	light.omni_range = 3.5
	light.position = b.xf * Vector3(0.9, 1.6, (r.position.x + r.end.x) * 0.5)
	light.add_to_group("lamp_light")
	light.set_meta("night_k", 1.6)
	parent.add_child(light)


## Ground-floor shop: fascia board, stall riser, big window, glazed door,
## and sometimes a roller shutter half down for the evening.
static func _shopfront(b: WorldBuilder, r: Rect2, sign_i: int, shutter: bool, parent: Node3D) -> void:
	var a := r.position.x
	var e := r.end.x
	var top := r.end.y
	var frame := Color(0.1, 0.18, 0.16)
	var p := b.k("paint")
	var x := 0.12
	# fascia with its sign, and a cornice over it
	var v0 := float(sign_i) / 8.0
	var v1 := float(sign_i + 1) / 8.0
	p.box(Vector3(-0.16, top, a - 0.15), Vector3(0.0, top + 0.55, e + 0.15), frame)
	b.k("signs").face([Vector3(-0.165, top + 0.05, a - 0.05), Vector3(-0.165, top + 0.05, e + 0.05), Vector3(-0.165, top + 0.5, e + 0.05), Vector3(-0.165, top + 0.5, a - 0.05)], Vector3.LEFT, Color.WHITE,
		[Vector2(1, v1), Vector2(0, v1), Vector2(0, v0), Vector2(1, v0)])
	p.box(Vector3(-0.22, top + 0.55, a - 0.2), Vector3(0.0, top + 0.63, e + 0.2), frame)
	# stall riser, mullions, door
	p.box(Vector3(x - 0.05, 0, a), Vector3(x, 0.45, e - 1.0), frame)
	for zz: float in [a, a + (e - a - 1.0) * 0.5, e - 1.06, e - 0.06]:
		p.box(Vector3(x - 0.05, 0, zz), Vector3(x, top, zz + 0.06), frame)
	p.box(Vector3(x - 0.05, top - 0.08, a), Vector3(x, top, e), frame)
	p.box(Vector3(x + 0.02, 0, e - 1.0), Vector3(x + 0.06, 1.0, e - 0.06), frame)
	b.k("glass").face([Vector3(x - 0.02, 0.45, a), Vector3(x - 0.02, 0.45, e - 1.0), Vector3(x - 0.02, top - 0.08, e - 1.0), Vector3(x - 0.02, top - 0.08, a)], Vector3.LEFT)
	var uv := [Vector2(0.02, 0.48), Vector2(0.48, 0.48), Vector2(0.48, 0.02), Vector2(0.02, 0.02)]
	b.k("interior").face([Vector3(REVEAL + 1.0, 0, a), Vector3(REVEAL + 1.0, 0, e), Vector3(REVEAL + 1.0, top, e), Vector3(REVEAL + 1.0, top, a)], Vector3.LEFT, Color.WHITE, uv)
	b.k("stone").face([Vector3(x, 0.002, a), Vector3(REVEAL + 1.0, 0.002, a), Vector3(REVEAL + 1.0, 0.002, e), Vector3(x, 0.002, e)], Vector3.UP, Color(0.4, 0.35, 0.3))
	if shutter:
		b.k("tin").face([Vector3(x - 0.08, 1.2, a), Vector3(x - 0.08, 1.2, e), Vector3(x - 0.08, top - 0.08, e), Vector3(x - 0.08, top - 0.08, a)], Vector3.LEFT, Color(0.78, 0.79, 0.8))
		p.box(Vector3(x - 0.14, 1.12, a), Vector3(x - 0.06, 1.2, e), Color(0.35, 0.36, 0.36))


## Street lamp on a post, warm sodium-ish light.
static func lamp_post(b: WorldBuilder, base: Vector3, arm_dir: Vector3, parent: Node3D, height := 4.2) -> void:
	b.xf = Transform3D.IDENTITY
	var top := base + Vector3(0, height, 0)
	b.k("metal_paint").cylinder(base, top, 0.055, 10)
	b.k("metal_paint").cylinder(base, base + Vector3(0, 0.5, 0), 0.085, 10)
	var head := top + arm_dir * 0.45
	b.k("metal_paint").cylinder(top - Vector3(0, 0.1, 0), head, 0.025, 6)
	b.k("metal_paint").box(head + Vector3(-0.14, -0.04, -0.14), head + Vector3(0.14, 0.02, 0.14))
	var lens := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 0.12, 0.22)
	lens.mesh = bm
	if _lamp_lens == null:
		_lamp_lens = StandardMaterial3D.new()
		_lamp_lens.albedo_color = Color(1, 0.85, 0.6)
		_lamp_lens.emission_enabled = true
		_lamp_lens.emission = Color(1.0, 0.75, 0.45)
		_lamp_lens.emission_energy_multiplier = 4.0
	lens.material_override = _lamp_lens
	lens.position = head + Vector3(0, -0.1, 0)
	parent.add_child(lens)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.76, 0.5)
	light.light_energy = 2.2
	light.omni_range = 7.5
	light.omni_attenuation = 1.4
	light.position = head + Vector3(0, -0.25, 0)
	light.add_to_group("lamp_light")
	light.set_meta("shadow_ok", true)
	light.set_meta("night_k", 2.6)
	parent.add_child(light)

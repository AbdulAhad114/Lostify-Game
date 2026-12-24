class_name PersonKit
extends RefCounted
## The people of Paper Sea: realistic bodies built by tools/gen_people.py from
## MakeHuman's CC0 assets, dressed with procedural fabric, skin, hair and eye
## materials, and posed by turning bones. Rest rotations are identity, so a
## pose is a set of local Euler angles (degrees) per bone. Characters face +z
## in their own space; turn them with the node's rotation.

const LOOKS := {
	"nell": {"skin": Color(0.80, 0.64, 0.56), "hair": Color(0.72, 0.7, 0.68), "eyes": Color(0.35, 0.45, 0.55),
		"Hat": [Color(0.42, 0.12, 0.1), 0], "Coat": [Color(0.17, 0.21, 0.17), 4], "CoatSkirt": [Color(0.17, 0.21, 0.17), 4],
		"Trousers": [Color(0.12, 0.12, 0.13), 2], "Boots": [Color(0.05, 0.05, 0.05), 3]},
	"rower": {"skin": Color(0.76, 0.56, 0.45), "hair": Color(0.28, 0.18, 0.1), "eyes": Color(0.3, 0.38, 0.25),
		"Hat": [Color(0.55, 0.1, 0.08), 0], "Jumper": [Color(0.1, 0.13, 0.22), 0],
		"Trousers": [Color(0.85, 0.6, 0.05), 1], "Boots": [Color(0.06, 0.06, 0.06), 3]},
	"skipper": {"skin": Color(0.80, 0.58, 0.48), "hair": Color(0.62, 0.6, 0.58), "eyes": Color(0.3, 0.42, 0.52),
		"Hat": [Color(0.12, 0.14, 0.2), 0], "Jacket": [Color(0.9, 0.62, 0.05), 1],
		"Trousers": [Color(0.15, 0.16, 0.2), 2], "Boots": [Color(0.06, 0.06, 0.06), 3]},
	"papa": {"skin": Color(0.78, 0.58, 0.47), "hair": Color(0.12, 0.08, 0.05), "eyes": Color(0.32, 0.42, 0.5),
		"Jumper": [Color(0.12, 0.16, 0.26), 0], "Trousers": [Color(0.18, 0.17, 0.15), 2], "Boots": [Color(0.06, 0.06, 0.06), 3]},
	"mira": {"skin": Color(0.82, 0.64, 0.54), "hair": Color(0.14, 0.09, 0.06), "eyes": Color(0.36, 0.26, 0.16),
		"Jacket": [Color(0.96, 0.74, 0.08), 1], "Trousers": [Color(0.14, 0.2, 0.36), 2], "Boots": [Color(0.72, 0.08, 0.06), 3]},
	"deckhand": {"skin": Color(0.62, 0.45, 0.34), "hair": Color(0.08, 0.06, 0.05), "eyes": Color(0.2, 0.13, 0.08),
		"Jacket": [Color(0.12, 0.3, 0.2), 1], "Trousers": [Color(0.9, 0.38, 0.06), 1], "Boots": [Color(0.12, 0.12, 0.12), 3]},
}

## Poses: local Euler degrees per bone, worked out against the skeleton
## (x pitches forward and back, z swings sideways); "grip" curls the fingers
## of both hands by that many degrees, "grip_R"/"grip_L" one hand.
const SEAT := {"upperleg01_L": Vector3(-88, 0, -4), "upperleg01_R": Vector3(-88, 0, 4),
	"lowerleg01_L": Vector3(88, 0, 0), "lowerleg01_R": Vector3(88, 0, 0)}
const POSES := {
	"stand": {"upperarm01_L": Vector3(0, 0, -32), "upperarm01_R": Vector3(0, 0, 32),
		"lowerarm01_L": Vector3(40, 0, 0), "lowerarm01_R": Vector3(40, 0, 0), "grip": 25.0},
	"lantern": {"upperarm01_L": Vector3(0, 0, -32), "lowerarm01_L": Vector3(40, 0, 0),
		"upperarm01_R": Vector3(-25, 0, 20), "lowerarm01_R": Vector3(25, 0, 0),
		"head": Vector3(10, -14, 0), "grip_R": 80.0, "grip_L": 25.0},
	"sit": {"upperarm01_L": Vector3(-45, 0, -35), "upperarm01_R": Vector3(-45, 0, 35),
		"lowerarm01_L": Vector3(60, 0, 0), "lowerarm01_R": Vector3(60, 0, 0), "grip": 35.0, "seat": true},
	"row_catch": {"spine05": Vector3(25, 0, 0), "head": Vector3(-15, 0, 0),
		"upperarm01_L": Vector3(-55, 0, -60), "upperarm01_R": Vector3(-55, 0, 60),
		"lowerarm01_L": Vector3(-60, 0, 0), "lowerarm01_R": Vector3(-60, 0, 0), "grip": 80.0, "seat": true},
	"row_finish": {"spine05": Vector3(-15, 0, 0), "head": Vector3(10, 0, 0),
		"upperarm01_L": Vector3(0, 0, -45), "upperarm01_R": Vector3(0, 0, 45),
		"lowerarm01_L": Vector3(-35, 0, 0), "lowerarm01_R": Vector3(-35, 0, 0), "grip": 80.0, "seat": true},
	"helm": {"upperarm01_L": Vector3(-35, 0, -40), "upperarm01_R": Vector3(-35, 0, 40),
		"lowerarm01_L": Vector3(5, 0, 0), "lowerarm01_R": Vector3(5, 0, 0), "grip": 75.0, "seat": true, "head": Vector3(-4, 0, 0)},
	"wave": {"upperarm01_L": Vector3(0, 0, -32), "lowerarm01_L": Vector3(40, 0, 0),
		"upperarm01_R": Vector3(-20, 0, 150), "lowerarm01_R": Vector3(-40, 0, 0), "head": Vector3(-8, 0, 0), "grip_L": 25.0},
	"kneel": {"spine05": Vector3(35, 0, 0), "head": Vector3(-25, 0, 0),
		"upperleg01_L": Vector3(-95, 0, -6), "lowerleg01_L": Vector3(95, 0, 0),
		"upperleg01_R": Vector3(-10, 0, 6), "lowerleg01_R": Vector3(110, 0, 0),
		"upperarm01_L": Vector3(-50, 0, -25), "upperarm01_R": Vector3(-50, 0, 25),
		"lowerarm01_L": Vector3(-10, 0, 0), "lowerarm01_R": Vector3(-10, 0, 0), "grip": 20.0},
	"work": {"spine05": Vector3(30, 0, 0), "head": Vector3(-20, 0, 0),
		"upperarm01_L": Vector3(-30, 0, -40), "upperarm01_R": Vector3(-30, 0, 40),
		"lowerarm01_L": Vector3(-5, 0, 0), "lowerarm01_R": Vector3(-5, 0, 0), "grip": 70.0},
}
## the axis each hand's fingers curl about (rest pose, from gen_people.py)
const CURL_L := Vector3(-0.575, -0.7, -0.424)
const CURL_R := Vector3(-0.575, 0.7, 0.424)
## how far the hips sit above the feet's ground when seated
const SEAT_DROP := 0.43
## hip height above the character origin when seated
const HIP_Y := 0.9


static var _scenes := {}
static var _mats := {}


static func make(who: String) -> Node3D:
	if not _scenes.has(who):
		_scenes[who] = load("res://assets/people/%s.glb" % who)
	var ps: PackedScene = _scenes[who]
	var root: Node3D = ps.instantiate()
	root.name = who.capitalize()
	var look: Dictionary = LOOKS.get(who, {})
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _material(who, String(mi.name), look)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mi.name in ["Coat", "CoatSkirt", "Jumper", "Jacket", "Trousers"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pose(root, "stand")
	return root


static func skeleton(person: Node3D) -> Skeleton3D:
	return person.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


## Apply a named pose (and optional overrides) to the skeleton.
static func pose(person: Node3D, name_: String, extra := {}) -> void:
	var p: Dictionary = POSES.get(name_, {}).duplicate()
	for k: String in extra:
		p[k] = extra[k]
	_apply(person, p)


## Blend between two poses (0 = a, 1 = b): rowing strokes, breathing.
static func blend(person: Node3D, a: String, b: String, t: float) -> void:
	var pa: Dictionary = POSES.get(a, {})
	var pb: Dictionary = POSES.get(b, {})
	var p := {}
	for k: String in pa:
		p[k] = pa[k]
	for k: String in pb:
		var va: Variant = p.get(k, Vector3.ZERO if pb[k] is Vector3 else (0.0 if pb[k] is float else pb[k]))
		if pb[k] is Vector3:
			p[k] = (va as Vector3).lerp(pb[k], t)
		elif pb[k] is float:
			p[k] = lerpf(float(va), float(pb[k]), t)
		else:
			p[k] = pb[k]
	for k: String in pa:
		if not pb.has(k) and pa[k] is Vector3:
			p[k] = (pa[k] as Vector3).lerp(Vector3.ZERO, t)
	_apply(person, p)


static func _apply(person: Node3D, p: Dictionary) -> void:
	var sk := skeleton(person)
	sk.reset_bone_poses()
	if p.get("seat", false):
		for k: String in SEAT:
			if not p.has(k):
				p[k] = SEAT[k]
	for bn: String in p:
		var v: Variant = p[bn]
		if not v is Vector3:
			continue
		var i := sk.find_bone(bn)
		if i >= 0:
			sk.set_bone_pose_rotation(i, Quaternion.from_euler((v as Vector3) * (PI / 180.0)))
	for sd: String in ["L", "R"]:
		var g := float(p.get("grip_" + sd, p.get("grip", 0.0)))
		var i := sk.find_bone("finger3-1_" + sd)
		if i >= 0 and g != 0.0:
			sk.set_bone_pose_rotation(i, Quaternion((CURL_L if sd == "L" else CURL_R).normalized(), deg_to_rad(g)))
		var th := sk.find_bone("finger1-1_" + sd)
		if th >= 0 and g != 0.0:
			sk.set_bone_pose_rotation(th, Quaternion((CURL_L if sd == "L" else CURL_R).normalized(), deg_to_rad(g * 0.4)))


## A node that follows a bone, for things held in the hand.
static func attach(person: Node3D, bone: String, child: Node3D, offset := Vector3.ZERO) -> void:
	var sk := skeleton(person)
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	sk.add_child(ba)
	ba.add_child(child)
	child.position = offset


static func _material(who: String, part: String, look: Dictionary) -> Material:
	var key := who + "/" + part
	if _mats.has(key):
		return _mats[key]
	var m: Material
	if part == "Skin":
		var s := StandardMaterial3D.new()
		s.vertex_color_use_as_albedo = true
		s.vertex_color_is_srgb = true
		s.albedo_color = Color.WHITE
		# skin: matt with a soft sheen, light glowing red through the thin
		# parts (ears, nose), fine pores; a touch of warmth over the base
		s.albedo_color = Color(0.97, 0.92, 0.87)
		s.roughness = 0.62
		s.metallic_specular = 0.3
		s.rim_enabled = true
		s.rim = 0.18
		s.rim_tint = 0.7
		s.backlight_enabled = true
		s.backlight = Color(0.6, 0.2, 0.12)
		s.normal_enabled = true
		s.normal_texture = _pores()
		s.normal_scale = 0.22
		s.uv1_triplanar = true
		s.uv1_scale = Vector3(60, 60, 60)
		m = s
	elif part.begins_with("Eye"):
		var e := ShaderMaterial.new()
		e.shader = load("res://shaders/eye.gdshader")
		e.set_shader_parameter("iris_col", look.get("eyes", Color(0.35, 0.4, 0.45)))
		m = e
	elif part.begins_with("Lashes"):
		var l := StandardMaterial3D.new()
		# lashes the colour of the hair, thin and soft-edged rather than a
		# painted line: see-through where the shell is thickest
		var hc: Color = look.get("hair", Color(0.2, 0.14, 0.1))
		l.albedo_color = Color(hc.r * 0.6, hc.g * 0.6, hc.b * 0.6, 0.55)
		l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		l.roughness = 0.8
		m = l
	elif part == "Hair" or part == "Beard":
		var h := ShaderMaterial.new()
		h.shader = load("res://shaders/hair.gdshader")
		h.set_shader_parameter("col", look.get("hair", Color(0.3, 0.2, 0.1)))
		h.set_shader_parameter("strands", 1400.0 if part == "Beard" else 900.0)
		m = h
	else:
		var spec: Array = look.get(part, [Color(0.3, 0.3, 0.3), 2])
		var c := ShaderMaterial.new()
		c.shader = load("res://shaders/cloth.gdshader")
		c.set_shader_parameter("col", spec[0])
		c.set_shader_parameter("kind", spec[1])
		m = c
	_mats[key] = m
	return m


static func _pores() -> Texture2D:
	if _mats.has("_pores"):
		return _mats["_pores"]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.08
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 2.0
	t.noise = n
	_mats["_pores"] = t
	return t

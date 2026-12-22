class_name Scans
extends RefCounted
## Photo-scanned CC0 props from Poly Haven (tools/fetch_models.py slims them
## for phones and writes assets/props/<id>.glb). Real-world scale, metres.

static var _scenes := {}


static func make(id: String, scale := 1.0, shadows := true) -> Node3D:
	if not _scenes.has(id):
		_scenes[id] = load("res://assets/props/%s.glb" % id)
	var ps: PackedScene = _scenes[id]
	if ps == null:
		var stub := Node3D.new()
		stub.name = id
		return stub
	var n: Node3D = ps.instantiate()
	n.name = id
	n.scale = Vector3.ONE * scale
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## The model's bounds in its own space (unscaled).
static func bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Place a scan in the world: on `at`, turned `yaw`, scaled, optionally
## sunk `sink` of its height below `at` (rocks bedded into the sea floor).
static func place(parent: Node3D, id: String, at: Vector3, yaw := 0.0, scale := 1.0, sink := 0.0) -> Node3D:
	var n := make(id, scale)
	parent.add_child(n)
	var b := bounds(n)
	n.position = at - Vector3(0, b.position.y * scale + b.size.y * scale * sink, 0)
	n.rotation.y = yaw
	return n

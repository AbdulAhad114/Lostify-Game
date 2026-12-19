class_name WorldBuilder
extends RefCounted
## Collects static geometry per (material, zone) and turns each pair into one
## MeshInstance3D. Few draw calls, and zones still let the camera cull what
## it can't see.

var mats := {}        # key -> Material
var kits := {}        # "key@zone" -> MeshKit
var zone := "a"
var xf := Transform3D.IDENTITY   # local frame for the next k() calls
var no_shadow := {}   # keys that shouldn't cast shadows


func define(key: String, mat: Material, casts_shadow := true) -> void:
	mats[key] = mat
	if not casts_shadow:
		no_shadow[key] = true


func k(key: String) -> MeshKit:
	var id := key + "@" + zone
	if not kits.has(id):
		kits[id] = MeshKit.new()
	var kit: MeshKit = kits[id]
	kit.xf = xf
	return kit


func flush(parent: Node3D) -> int:
	var n := 0
	for id: String in kits:
		var kit: MeshKit = kits[id]
		if kit.count == 0:
			continue
		var key := id.split("@")[0]
		var mi := MeshInstance3D.new()
		mi.name = id.replace("@", "_")
		mi.mesh = kit.build()
		mi.material_override = mats.get(key)
		if no_shadow.has(key):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
		n += 1
	kits.clear()
	return n

class_name RainFX
extends Node3D
## Rain around the camera: falling streaks and splashes on the water.
## Stops under cover. `density` 0..1 scales both.

var rain: GPUParticles3D
var splashes: GPUParticles3D
var density := 1.0:
	set(v):
		density = v
		_apply()
var max_drops := 1500
var _covered := false


func _ready() -> void:
	rain = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.0, 0.02, 1.3)
	pm.direction = Vector3(0.05, -1, 0.03)
	pm.spread = 3.0
	pm.initial_velocity_min = 6.5
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	rain.process_material = pm
	rain.lifetime = 0.26
	rain.position = Vector3(0, 1.75, 0)
	rain.draw_pass_1 = _streak_mesh()
	rain.local_coords = false
	rain.visibility_aabb = AABB(Vector3(-2, -3, -2), Vector3(4, 4, 4))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	splashes = GPUParticles3D.new()
	var spm := ParticleProcessMaterial.new()
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	spm.emission_box_extents = Vector3(0.7, 0.0, 0.9)
	spm.direction = Vector3.UP
	spm.spread = 35.0
	spm.initial_velocity_min = 0.35
	spm.initial_velocity_max = 0.8
	spm.gravity = Vector3(0, -9.8, 0)
	spm.scale_min = 0.4
	spm.scale_max = 1.0
	splashes.process_material = spm
	splashes.lifetime = 0.16
	splashes.draw_pass_1 = Props.drop_mesh(0.0028)
	splashes.local_coords = false
	splashes.visibility_aabb = AABB(Vector3(-1, -0.2, -1), Vector3(2, 0.5, 2))
	splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splashes)
	_apply()


func _streak_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.0005
	var l := 0.04
	for rot: float in [0.0, PI * 0.5]:
		var ax := Vector3(cos(rot), 0, sin(rot)) * w
		var quad := [[-ax + Vector3(0, -l, 0), Vector2(0, 1)], [ax + Vector3(0, -l, 0), Vector2(1, 1)], [ax, Vector2(1, 0)], [-ax, Vector2(0, 0)]]
		for idx: int in [0, 2, 1, 0, 3, 2]:
			st.set_uv(quad[idx][1])
			st.add_vertex(quad[idx][0])
	var mesh := st.commit()
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.albedo_color = Color(0.8, 0.84, 0.88, 0.22)
	sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	sm.distance_fade_min_distance = 0.12
	sm.distance_fade_max_distance = 0.45
	mesh.surface_set_material(0, sm)
	return mesh


func set_covered(c: bool) -> void:
	if c == _covered:
		return
	_covered = c
	_apply()


func _apply() -> void:
	if rain == null:
		return
	var on := density > 0.01 and not _covered
	rain.emitting = on
	splashes.emitting = on
	var n := maxi(int(max_drops * density), 1)
	if rain.amount != n:
		rain.amount = n
		splashes.amount = maxi(int(n * 0.45), 1)


## Follow the camera; splashes sit on the water level below it.
func track(cam_pos: Vector3, look_dir: Vector3, water_y: float) -> void:
	var fwd := Vector3(look_dir.x, 0, look_dir.z).normalized() * 0.6
	global_position = Vector3(cam_pos.x, 0.0, cam_pos.z) + fwd
	rain.global_position.y = cam_pos.y + 1.6
	splashes.global_position.y = water_y + 0.002

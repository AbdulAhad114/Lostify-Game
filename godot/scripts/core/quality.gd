class_name Quality
extends RefCounted
## Three presets. Medium is the phone default: 80% render scale upscaled
## with FSR, two shadow cascades out to 16 m, depth of field on, lighter rain.

const LOW := 0
const MEDIUM := 1
const HIGH := 2


static func default_level() -> int:
	return MEDIUM if OS.has_feature("mobile") else HIGH


static func apply(level: int, vp: Viewport, env: Environment, cam: ChaseCamera, rain: RainFX, sun: DirectionalLight3D) -> void:
	match level:
		LOW:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.6
			vp.msaa_3d = Viewport.MSAA_DISABLED
			# one short orthographic cascade: shadows near the boat only
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 4.0
			cam.dof_enabled = false
			env.glow_enabled = false
			rain.max_drops = 500
		MEDIUM:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.scaling_3d_scale = 0.8
			vp.fsr_sharpness = 0.4
			vp.msaa_3d = Viewport.MSAA_DISABLED
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_split_1 = 0.12
			sun.directional_shadow_max_distance = 16.0
			cam.dof_enabled = true
			env.glow_enabled = true
			rain.max_drops = 1000
		HIGH:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			sun.directional_shadow_split_1 = 0.04
			sun.directional_shadow_split_2 = 0.12
			sun.directional_shadow_split_3 = 0.35
			sun.directional_shadow_max_distance = 30.0
			cam.dof_enabled = true
			env.glow_enabled = true
			rain.max_drops = 1500
	RenderingServer.directional_shadow_atlas_set_size(1024 if level == LOW else 2048, true)
	rain.density = rain.density

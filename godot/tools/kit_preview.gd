extends SceneTree
## Renders the landscape kits on their own, for review:
##   xvfb-run godot --path godot --resolution 1280x720 -s tools/kit_preview.gd -- --out=DIR [--set=mountain|desert|ice|forest]

var out := "/tmp/kit"
var which := "mountain"
var noise := FastNoiseLite.new()
var course := WaterCourse.new()


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--set="):
			which = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	_build.call_deferred()


func _build() -> void:
	var root := Node3D.new()
	get_root().add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var psm := PanoramaSkyMaterial.new()
	psm.panorama = load("res://assets/hdri/%s.hdr" % which)
	env.sky.sky_material = psm
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true
	env.fog_density = 0.004
	env.fog_light_color = Color(0.75, 0.8, 0.88)
	env.fog_aerial_perspective = 0.6
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	root.add_child(sun)
	noise.seed = 4
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	course.add("a", Vector2(0, 0), Vector2(0, -40), 6.0, 3.0, 0.8, 0.4)
	course.add("b", Vector2(0, -40), Vector2(10, -80), 3.0, 0.5, 1.6, 0.4)
	var idxs := [0, 1]
	var arid := 1.0 if which == "desert" else 0.0
	var spec := {
		"height": func(x: float, z: float) -> float:
			var nc := TerrainKit.near_course(course, idxs, x, z)
			var ridge := absf(noise.get_noise_2d(x, z))
			var land: float = nc.y + 1.0 + nc.x * 0.4 + pow(maxf(nc.x - 6.0, 0.0) * 0.06, 1.6) * 25.0 * (0.5 + ridge)
			return TerrainKit.carve(land, nc.y, nc.x, 0.25, 0.7),
		"paint": func(x: float, z: float, h: float, slope: float) -> Color:
			var nc := TerrainKit.near_course(course, idxs, x, z)
			var wet := 1.0 - smoothstep(0.0, 0.5, nc.x)
			return Color(arid, 1.0 if which != "desert" else 0.0, wet, 1.0 if which == "forest" else 0.0),
		"spacing": func(cx: float, cz: float, half: float) -> float:
			var nc := TerrainKit.near_course(course, idxs, cx, cz)
			var dd: float = nc.x - half * 1.42
			return 0.25 if dd < 6.0 else (1.0 if dd < 25.0 else 4.0),
	}
	var t0 := Time.get_ticks_msec()
	var layers := {"grass": "grass_rock", "rock": "rock", "snow": "snow", "sand": "sand", "floor": "forest_floor"}
	var mat := TerrainKit.material(layers, {"snow_line": 30.0 if which == "mountain" else 2.0})
	TerrainKit.build(root, Rect2(-160, -200, 320, 260), spec, mat, 16.0, 4)
	print("terrain %d ms" % (Time.get_ticks_msec() - t0))
	# water
	var wm := Mats.water(0.0, Vector2(0, -0.3), Color(0.1, 0.14, 0.12))
	for r in course.reaches:
		ChannelKit.water(root, r, -r.hw(0.0) - 0.3, r.hw(0.0) + 0.3, wm)
	# trees
	var rng := RandomNumberGenerator.new()
	var xf: Array = []
	var palms: Array = []
	for i in 900:
		var x := rng.randf_range(-120, 120)
		var z := rng.randf_range(-190, 40)
		var nc := TerrainKit.near_course(course, idxs, x, z)
		if nc.x < 1.0:
			continue
		var h: float = spec.height.call(x, z)
		if h > 28.0:
			continue
		var sc := rng.randf_range(7.0, 14.0)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.15), sc)), Vector3(x, h - 0.1, z))
		if which == "desert":
			if nc.x < 12.0:
				palms.append(t)
		else:
			xf.append(t)
	t0 = Time.get_ticks_msec()
	if not xf.is_empty():
		TreeKit.forest(root, TreeKit.conifer_mesh(1, which == "ice"), TreeKit.conifer_mesh(1, which == "ice", true), xf)
	if not palms.is_empty():
		TreeKit.forest(root, TreeKit.palm_mesh(2), null, palms)
	print("trees %d ms (%d)" % [Time.get_ticks_msec() - t0, xf.size() + palms.size()])
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 60
	var shots := [
		[Vector3(0.6, 6.5, 2.0), Vector3(0, 5.0, -10.0), "low"],
		[Vector3(-3.0, 9.0, -20.0), Vector3(2.0, 3.5, -45.0), "stream"],
		[Vector3(30.0, 30.0, 30.0), Vector3(0, 5, -60), "wide"],
		[Vector3(8.0, 3.5, -30.0), Vector3(-6.0, 8.0, -36.0), "trees"],
	]
	for s: Array in shots:
		cam.look_at_from_position(s[0], s[1])
		for i in 8:
			await process_frame
		get_root().get_texture().get_image().save_jpg("%s/kit_%s_%s.jpg" % [out, which, s[2]], 0.85)
	quit()

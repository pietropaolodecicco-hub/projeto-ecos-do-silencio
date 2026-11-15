extends SceneTree

func _init() -> void:
	var s := Node3D.new()
	root.add_child(s)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0, 0)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	s.add_child(we)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	box.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.1, 0.1)
	box.material_override = m
	s.add_child(box)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3)
	s.add_child(cam)
	for i in 30:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("/tmp/opencode/ambient_test.png")
	print("SAVED")
	quit(0)

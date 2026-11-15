extends SceneTree

func _init() -> void:
	var ps: PackedScene = load("res://assets/models/hub.glb")
	var inst := ps.instantiate()
	root.add_child(inst)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var n := str(mi.name)
		if n.contains("screensurf") or n.contains("scr") or n.contains("ring"):
			var mat := mi.mesh.surface_get_material(0) as BaseMaterial3D
			if mat:
				print("%s | %s | albedo=%s emit=%s energy=%.2f" % [n, mat.resource_name, str(mat.albedo_color), str(mat.emission), mat.emission_energy_multiplier])
	quit(0)

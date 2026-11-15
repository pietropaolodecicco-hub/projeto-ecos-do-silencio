extends Node
## Autoload "MissionDB" — carrega dados de missões e locais (JSON) separados da lógica.

var missions := {}   # id -> Dictionary
var sites := {}      # id -> Dictionary


func _ready() -> void:
	_load_missions()
	_load_sites()


func _load_missions() -> void:
	var dir := DirAccess.open("res://data/missions")
	if dir == null:
		push_error("Pasta de missões não encontrada")
		return
	for fname in dir.get_files():
		if not fname.ends_with(".json") or fname == "sites.json":
			continue
		var txt := FileAccess.get_file_as_string("res://data/missions/" + fname)
		var data = JSON.parse_string(txt)
		if typeof(data) == TYPE_DICTIONARY and data.has("id"):
			missions[data["id"]] = data
		else:
			push_warning("JSON inválido: " + fname)


func _load_sites() -> void:
	var txt := FileAccess.get_file_as_string("res://data/missions/sites.json")
	var data = JSON.parse_string(txt)
	if typeof(data) == TYPE_ARRAY:
		for s in data:
			if typeof(s) == TYPE_DICTIONARY and s.has("id"):
				# só aceita sites cuja cena já existe (build progressivo)
				var scene_path: String = s.get("scene", "")
				if scene_path != "" and FileAccess.file_exists(scene_path):
					sites[s["id"]] = s


func mission(id: String) -> Dictionary:
	return missions.get(id, {})


func site(id: String) -> Dictionary:
	return sites.get(id, {})


func sites_for(world: String) -> Array:
	var out := []
	for s in sites.values():
		if s.get("world", "") == world:
			out.append(s)
	out.sort_custom(func(a, b): return a.get("name", "") < b.get("name", ""))
	return out


func all_sites() -> Array:
	return sites.values()

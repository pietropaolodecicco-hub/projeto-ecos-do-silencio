# Museum Scene Controller — Controla a transição entre cenas
# Esta cena é independente dos mundos 3D quebrados

extends Node

# Callback para trocar a cena ativa no viewport principal
var trocar_cena_callback = null

func _ready() -> void:
	# Carregar e instanciar a cena do museu 2D
	var museum_scene = load("res://scenes/museum/museum_main.tscn")
	var museum_instance = museum_scene.instantiate()

	# Adicionar ao viewport principal imediatamente (Godot 4 aceita se a cena já está carregada)
	get_tree().root.add_child(museum_instance)

	print("Museu Espacial Digital iniciado")
	print("Interface 2D - sem dependencia de mundos 3D")
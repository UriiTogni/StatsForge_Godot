# Archivo: res://addons/statsforge_engine/plugin.gd
@tool
extends EditorPlugin

func _enter_tree() -> void:
	# Solo registra el nodo limpio, nada de interfaces visuales
	add_custom_type(
		"StatsForgeEngine", 
		"Node", 
		load("res://addons/statsforge_engine/core/api.gd"), 
		null
	)

func _exit_tree() -> void:
	remove_custom_type("StatsForgeEngine")
